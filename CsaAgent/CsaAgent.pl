#!/usr/local/ActivePerl-5.8/bin/perl -w
# $Header$

# This is the code for the full CsaAgent, implemented as a stand-alone
# daemon for testing purposes.
# FJT 11 Jan 2004, based on earlier HTTP-based csaClient by GJB

# General principles:  All arguments to functions must be named; since
# they are interpreted based on their names, their order in the invoking
# SOAP message is irrelevent.  Any values returned by functions will
# similarly be named.  If an argument is optional, it may be
# present in calling SOAP message, missing completely, or present but
# with a null value.  If a function is unable to perform as expected,
# it will return a SOAP fault with a descriptive error message.

# Development notes:
#   - Why doesn't the stand-alone .exe work on a machine other than
#     the development one?  Missing dependencies?  There are probably
#     more "use" statements in the code now than are really needed, so
#     clean up after finding .exe problem
#   - tgtPath must already exist for putFiles and getFiles; we should
#     create it if it doesn't.
#   - Drives returns empty strings for null serial numbers; should
#     return empty integers
#   - Test shutdown
#   - Add TLS (or other) authentication
#   - Function "play" looks in a hard-coded directory; could it look
#     in a subdirectory of the directory containing the running
#     CsaAgent instead?

use strict;
use SOAP::Lite;
use SOAP::Transport::HTTP;
#use Win32::Service;

our $VERSION = '2.0a1';

#$ENV{HTTP_proxy} = "http://localhost:5049/";  # SOAPscope proxy


# Create a SOAP daemon; in the actual application, we'll set
# up as a Windows service, instead

my $daemon = SOAP::Transport::HTTP::Daemon
  -> new (LocalPort => 8012)
  -> dispatch_to('CsaAgent')
  -> options({compress_threshold => 5000})
  -> handle;

#######################################################################
#######################################################################
#######################################################################

# Package that contains all the SOAP RPC calls that the CsaAgent implements

package CsaAgent;

use SOAP::Lite;
use base qw(SOAP::Server::Parameters);

use File::Listing;                       # putFiles
use Net::FTP;                            # putFiles & getFiles
use Win32::OLE;                          # say
use Win32::Process;                      # launch
use Win32::Process::Info;                # ps
use Win32::Sound;                        # play
use Win32::API;                          # volume & idle
use Win32API::File 0.08 qw( :ALL );      # drives
use Win32API::Registry 0.21 qw( :ALL );  # shutdown


#######################################################################
# version: Returns the version number of CsaAgent
sub version {
    return SOAP::Data->name('csaVersion' => "CsaAgent version $VERSION");
}
#######################################################################

#######################################################################
# ps: Returns information about currently running processes in three
#     arrays: "procId" contains process IDs, "path" contains the full
#     path to the executable for each process, and "userTime" contains
#     the numbers of seconds of user mode time used by each process.
#     Entries in each array with the same index correspond to the
#     same process entity.
sub ps {
     my (@procId, @userTime, @path);

     my $pi = Win32::Process::Info->new();
     my @info = $pi->GetProcInfo();

     my $index = 0;
     foreach my $proc (@info) {
          if (defined $proc->{ExecutablePath}) {
               push @procId,   $proc->{Handle};
               push @path,     $proc->{ExecutablePath};
               push @userTime, $proc->{UserModeTime};
          }
     }

     return SOAP::Data -> name('procId'   => \@procId),
	    SOAP::Data -> name('path'     => \@path),
            SOAP::Data -> name('userTime' => \@userTime);
}
#######################################################################

#######################################################################
# kill: Send kill signal to all processes in the "pidList" array
#       argument.
sub kill {
     my $failed = 0;

     (scalar(@_) > 2) || die "No processes specified to kill";
     my @pidList = @{pop->method->{'pidList'}};
     scalar(@pidList) || die "No processes specified to kill";
     
     foreach my $proc (@pidList) {
          my $dead = kill(9, $proc);
          if (not $dead) {
               $failed = 1;
          }
     }

     if ($failed) {die "Some specified processes could not be killed";}
     return;
}
#######################################################################

#######################################################################
# idle: returns time since last user input event
sub idle {
    die "idle not yet implemented";
}
#######################################################################

#######################################################################
# volume: Set volume level.  Regardless of whether or not a new volume
#         level is specified, the left/right volume levels will be
#         returned. Volume levels are in the range 0..255.  (Uses
#         Win32::API method because Win32::Sound is broken).
sub volume {
    Win32::API::Type->typedef('MMRESULT', 'DWORD');
    Win32::API::Type->typedef('HWAVEOUT', 'DWORD');
    
    Win32::API->Import("winmm",
            "MMRESULT waveOutGetVolume (HWAVEOUT deviceId, LPDWORD volume)")
        || die "Failed to import waveOutGetVolume";
    
    my $newVolume;
    
    if (scalar(@_) > 2) {
        $newVolume = @{pop->method}{qw(newVolume)};
        }
    
    if (defined $newVolume) {
        $newVolume =   0 if $newVolume <   0;
        $newVolume = 255 if $newVolume > 255;

        $newVolume <<= 8;
        my $leftRightVol = ($newVolume << 16) | $newVolume;

        Win32::API->Import("winmm",
                "MMRESULT waveOutSetVolume (HWAVEOUT deviceId, DWORD volume)")
            || die "Failed to import waveOutSetVolume";
        
        waveOutSetVolume(0, $leftRightVol) && die "Can't set volume";
    }

    my $readLeftRightVol = 0xdeadbeef;        # reserve a 4-byte buffer
    waveOutGetVolume(0, $readLeftRightVol) && die "Unable to read volume";
    my $left  =  $readLeftRightVol           >> 24;
    my $right = ($readLeftRightVol & 0xffff) >>  8;

    return SOAP::Data -> type('int') -> name('left' => $left),
	   SOAP::Data -> type('int') -> name('right' => $right);
}
#######################################################################

#######################################################################
# play: Play a sound, if one is specified.  Regardless of whether or
#       not a sound is given, a list of available sounds will be
#       returned.
sub play {
     my $soundFile;
     
     if (scalar(@_) > 2) {
          $soundFile = @{pop->method}{qw(soundFile)};
          }

     if (defined $soundFile) {
          my $soundPath = "C:/Program Files/CSA/Sounds/".$soundFile;

          -f $soundPath || die "Soundfile $soundFile not found";
          
          defined Win32::Sound::Play($soundPath, SND_ASYNC) || die "Can't play $soundFile";
     }

     my @soundList;
     opendir(SOUNDS, "C:/Program Files/CSA/Sounds");
     my @sounds = grep (/\.wav/, readdir(SOUNDS));
     foreach my $sound (@sounds) {
          push @soundList, $sound;
     }
     return SOAP::Data -> name('soundList' => \@soundList);
}
#######################################################################

#######################################################################
# say: Speak a message in the "message" argument using Microsoft's
#      Text-to-Speech API.
sub say {
     (scalar(@_) > 2) || die "No message specified";   
     my ($message) = @{pop->method}{qw(message)};
     defined $message || die "No message specified";

     my $voice = Win32::OLE->new('SAPI.SpVoice');
     $voice->Speak($message);
     
     return;
}
#######################################################################

#######################################################################
# cmd: Execute a command and return the results.
sub cmd {
     my ($command, $directory);
     
     if (scalar(@_) > 2) {
               ($command, $directory) = @{pop->method}{qw(command directory)};
          }

     defined $command || die "No command specified";
     if (not defined $directory) {
          $directory = ".";
     }

     my $output = qx/pushd $directory && $command/;
    
     return SOAP::Data -> type('string') -> name('resultText' => $output);
}
#######################################################################

#######################################################################
# launch: Launch an application.
sub launch {
    my ($application, $arguments, $directory);
    
    if (scalar(@_) > 2) {
        ($application, $arguments, $directory) =
            @{pop->method}{qw(application arguments directory)};
    }

    defined $application || die "No executable path specified";

    (defined $directory) || ($directory = ".");

    Win32::Process::Create(my $ProcessObj,
                           $application,
                           $arguments,
                           0,
                           NORMAL_PRIORITY_CLASS,
                           $directory) ||
        die "Launch failed for $application: ".
            Win32::FormatMessage(Win32::GetLastError());
    
    return;
}
#######################################################################

#######################################################################
# shutdown: Shutdown or reboot the machine. "action" is 0 for shutdown,
#           and 1 for reboot.
sub shutdown {
    (scalar(@_) > 2) || die "No action specified";   
    my ($action, $delay, $force, $message) =
	@{pop->method}{qw(action delay force message)};
    defined $action || die "No action specified";
    
    Win32API::Registry::AllowPriv("SeShutdownPrivilege", 1) ||
	die "Unable to set SeShutdownPrivilege";

    my $localMachine = "";
    defined $delay   || ($delay   = 0);
    defined $force   || ($force   = 1);
    defined $message || ($message = "");

    Win32::InitiateSystemShutdown($localMachine,
				  $message,
				  $delay,
				  $force,
				  $action) ||
          die "Shutdown failed: $^E";

    return;
}
#######################################################################

#######################################################################
# drives: Return information about all current drives in five arrays:
#         "root" contains the letter assigned to each drive
#         (e.g. "C:\"), "name" contains their names, "serialNumber" has
#         their serial numbers, "fsType" contains the file systems
#         each is using (e.g. "NTFS"), and "driveType" contains the
#         type of media the drive is on ("Fixed", "CDROM", etc.).
#         Entries in each array with the same index correspond to the
#         same process entity.
sub drives {
    my (@roots, @names, @serialNumbers, @fsTypes, @driveTypes);
    my ($volName, $volNameBufSize, $serialNum, $maxNameLen, $fsFlags, $fsType, $fsTypeBufSize);
    my %driveDesc = (Win32API::File::DRIVE_UNKNOWN     => "Unknown",
                     Win32API::File::DRIVE_NO_ROOT_DIR => "No Root",
                     Win32API::File::DRIVE_REMOVABLE   => "Removable",
                     Win32API::File::DRIVE_FIXED       => "Fixed",
                     Win32API::File::DRIVE_REMOTE      => "Remote",
                     Win32API::File::DRIVE_CDROM       => "CDROM",
                     Win32API::File::DRIVE_RAMDISK     => "RAM Disk");

    @roots = Win32API::File::getLogicalDrives();

    foreach my $rootPath (@roots) {
	if (not Win32API::File::GetVolumeInformation(
                    $rootPath,
                    $volName, $volNameBufSize,
                    $serialNum,
                    $maxNameLen,
                    $fsFlags,
                    $fsType, $fsTypeBufSize)) {
	    $volName   = "";
	    $serialNum = "";
	    $fsType    = "";
	}

        my $driveType = $driveDesc{Win32API::File::GetDriveType($rootPath)};

	push @names,         $volName;
	push @serialNumbers, $serialNum;
	push @fsTypes,       $fsType;
	push @driveTypes,    $driveType;
    }

    return SOAP::Data -> name('root'         => \@roots),
	   SOAP::Data -> name('name'         => \@names),
	   SOAP::Data -> name('serialNumber' => \@serialNumbers),
	   SOAP::Data -> name('fsType'       => \@fsTypes),
	   SOAP::Data -> name('driveType'    => \@driveTypes);
}
#######################################################################

#######################################################################
# putFiles: FTP files from a remote server to the machine the agent
#           resides on.  This function will recursively send all
#           directories and files contained in "srcPath", creating
#           new directories under "tgtPath" as needed.  Note that
#           both paths must be specified using "/" as a delimiter,
#           and that, for putFiles, "srcPath" must be a directory.
sub putFiles {
    (scalar(@_) > 2)  || die "No parameters specified";
    my ($login, $password, $server, $srcPath, $tgtPath) =
	@{pop->method}{qw(login password server srcPath tgtPath)};
    defined $login    || die "No FTP server login specified";
    defined $password || die "No FTP server password specified";
    defined $server   || die "No FTP server specified";
    defined $srcPath  || die "No source path on the server specified";
    defined $tgtPath  || die "No target path on the agent's machine specified";

    my $ftp = Net::FTP->new("$server")
        || die "Couldn't connect to $server: ", $@;
    $ftp->login($login,$password)
        || die "Can't login to FTP server: ", $ftp->message;
    $ftp->binary;
    my $content = Utilities::ftpPut($ftp, $srcPath, $tgtPath, "");
    $ftp->quit;

    return SOAP::Data -> name('resultText' => $content);
}
#######################################################################

#######################################################################
# getFiles: FTP files from the machine the agent resides on to a remote
#           server.  If "srcPath" is a directory, this function will
#           recursively send all directories and files contained in
#           "srcPath", creating new directories under "tgtPath" as
#           needed.  For getFiles, if "srcPath" is an individual
#           file, then only that file will be transferred.  Note that
#           both paths must be specified using "/" as a delimiter
sub getFiles {
    my $content;
    
    (scalar(@_) > 2)  || die "No parameters specified";
    my ($login, $password, $server, $srcPath, $tgtPath) =
	@{pop->method}{qw(login password server srcPath tgtPath)};
    defined $login    || die "No FTP server login specified";
    defined $password || die "No FTP server password specified";
    defined $server   || die "No FTP server specified";
    defined $srcPath  || die "No source path on the agent's machine specified";
    defined $tgtPath  || die "No target path on the server specified";

    my $ftp = Net::FTP->new("$server")
        || die "Couldn't connect to $server: ", $@;;
    $ftp->login($login,$password)
        || die "Can't login to FTP server: ", $ftp->message;
    $ftp->binary;
    
    if (-d $srcPath) {
        $content = Utilities::ftpGet($ftp, $srcPath, $tgtPath, "");
    }
    elsif (-f $srcPath) {
        $srcPath =~ /(.:)*(.*\/)*(.+)/; my $name = $3;
        $ftp->put($srcPath, "$tgtPath/$name")
            || die "FTP failed: ", $ftp->message;
        $content .= "Source file: $srcPath --> ".
                    "new target file: $tgtPath/$name\n";
    }
    else {die "$srcPath is neither file nor directory";}
    
    $ftp->quit();

    return SOAP::Data->name('resultText' => $content);
}
#######################################################################
#######################################################################
#######################################################################

# Private Utility functions used by CsaAgent

package Utilities;

use File::Listing;
use Net::FTP;

#######################################################################
# Utility subroutine to recursively receive remote source into local
# target using an established ftp session
sub ftpPut {
    my ($ftp, $srcPath, $tgtPath, $content) = @_;

    for (parse_dir($ftp->dir($srcPath))) {
        my ($name, $type, $size, $mtime, $mode) = @$_;

        if ($type eq 'd') {
            mkdir ("$tgtPath/$name") || die "Couldn't mkdir $tgtPath/$name";
            $content .= "Source directory: $srcPath/$name, ".
                        "new target directory: $tgtPath/$name\n";
            $content = ftpFetch($ftp, "$srcPath/$name",
                                "$tgtPath/$name", $content);
        }
        elsif ($type eq 'f') {
            $ftp->get("$srcPath/$name", "$tgtPath/$name")
                || die "FTP failed: ", $ftp->message;
            $content .= "Source file: $srcPath/$name --> ".
                        "new target file: $tgtPath/$name\n";
        }
    }

    return $content;
}
#######################################################################

#######################################################################
# Utility subroutine to recursively send local source to remote
# target using an established ftp session
sub ftpGet {
    my ($ftp, $srcPath, $tgtPath, $content) = @_;

    opendir(my $handle, $srcPath) || die "Can't opendir $srcPath";
    
    while (defined (my $name = readdir($handle))) {
        next if $name =~ /^\.\.?$/;
        if (-d "$srcPath/$name") {
            $ftp->mkdir("$tgtPath/$name")
                || die "FTP couldn't mkdir $tgtPath/$name: ", $ftp->message;
            $content .= "Source directory: $srcPath/$name, ".
                        "new target directory: $tgtPath/$name\n";
            $content .= ftpGet($ftp, "$srcPath/$name", "$tgtPath/$name", $content);
        }
        elsif (-f "$srcPath/$name") {
            $ftp->put("$srcPath/$name", "$tgtPath/$name")
                || die "FTP failed: ", $ftp->message;
            $content .= "Source file: $srcPath/$name --> ".
                        "new target file: $tgtPath/$name\n";
        }
    }
    
    closedir($handle);
    
    return $content;
}
#######################################################################
