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
#   - Is there anything that can be done to fix Win32::Sound::Volume?
#   - Drives doesn't return volume names on Cyber-00, but does on P4L
#   - Drives returns empty strings for null serial numbers; should
#     return empty integers
#   - Implement getFiles (see notes under that sub)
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

$ENV{HTTP_proxy} = "http://localhost:5049/";  # SOAPscope proxy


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

use File::Listing;
use Net::FTP;
use Win32::OLE;
use Win32::Process;
use Win32::Process::Info;
use Win32::Sound;
use Win32API::File 0.08 qw( :ALL );
use Win32API::Registry 0.21 qw( :ALL );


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
# volume: Set volume level.  Regardless of whether or not a new volume
#         level is specified, the left/right volume levels will be
#         returned.
sub volume {
     my $newVolume;
     
     if (scalar(@_) > 2) {
          $newVolume = @{pop->method}{qw(newVolume)};
          }
    
     if (defined $newVolume) {
          $newVolume =   0 if $newVolume <   0;
          $newVolume = 255 if $newVolume > 255;
          
          defined Win32::Sound::Volume($newVolume) || die "Can't set volume to $newVolume";
     }
    
     defined Win32::Sound::Volume() || die "Can't get volume: $!";
    
     my ($left, $right) = Win32::Sound::Volume();
     # Found a book that says the above line doesn't work properly, and so
     # instead you should do it this way:
     #my ($left, $right) = unpack("S2",Win32::Sound::Volume());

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

     if (not defined $directory) {
          $directory = ".";
     }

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
    my $rootPath;
    my ($volName, $volNameBufSize, $serialNum, $maxNameLen, $fsFlags, $fsType, $fsTypeBufSize);
    my ($driveType, $type);
    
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
	
	$driveType = Win32API::File::GetDriveType($rootPath);
	if    ($driveType == DRIVE_UNKNOWN)     {$type = "Unknown";}
	elsif ($driveType == DRIVE_NO_ROOT_DIR) {$type = "No Root";}
	elsif ($driveType == DRIVE_REMOVABLE)   {$type = "Removable";}
	elsif ($driveType == DRIVE_FIXED)       {$type = "Fixed";}
	elsif ($driveType == DRIVE_REMOTE)      {$type = "Remote";}
	elsif ($driveType == DRIVE_CDROM)       {$type = "CDROM";}
	elsif ($driveType == DRIVE_RAMDISK)     {$type = "RAM Disk";}
	
	push @names,         $volName;
	push @serialNumbers, $serialNum;
	push @fsTypes,       $fsType;
	push @driveTypes,    $type;
    }
    
    return SOAP::Data -> name('root'         => \@roots),
	   SOAP::Data -> name('name'         => \@names),
	   SOAP::Data -> name('serialNumber' => \@serialNumbers),
	   SOAP::Data -> name('fsType'       => \@fsTypes),
	   SOAP::Data -> name('driveType'    => \@driveTypes);
}
#######################################################################

#######################################################################
# putFiles: FTP files from a server to the machine the agent resides
#           resides on.  This function will recursively send all
#           directories and files contained in "srcPath", creating
#           new directories under "tgtPath" as needed.
sub putFiles {
    (scalar(@_) > 2)  || die "No parameters specified";
    my ($login, $password, $server, $srcPath, $tgtPath) =
	@{pop->method}{qw(login password server srcPath tgtPath)};
    defined $login    || die "No FTP server login specified";
    defined $password || die "No FTP server password specified";
    defined $server   || die "No FTP server specified";
    defined $srcPath  || die "No source path on the server specified";
    defined $tgtPath  || die "No target path on the agent's machine specified";

    my  $ftp = Net::FTP->new("$server");
    $ftp->login("$login","$password");
    $ftp->binary;
    my $content = Utilities::ftpFetch($ftp, $srcPath, $tgtPath, "");
    $ftp->quit();

    return SOAP::Data -> name('resultText' => $content);
}
#######################################################################

#######################################################################
# getFiles: FTP files from machine running agent to a server
# Issues:
#   - putFiles is certain to be used to recursively transfer contents
#     of whole directories.  But is that really the behavior we want
#     from getFiles?  Seems like sometimes we will want to just get
#     specific individual files, sometimes a whole directory; not
#     clear if it matters if we recurse or not.
#   - Can we pass Net::FTP a wildcard to force multiple file transfers,
#     thus allowing the user to easily choose which behavior they
#     want, without having to do a lot of coding?
# *** If srcPath is a file, just get that single file; if it's a
#     directory, get the whole directory, and recurse.
sub getFiles {
    die "CsaAgent getFiles call not yet implemented";

    (scalar(@_) > 2)  || die "No parameters specified";
    my ($login, $password, $server, $srcPath, $tgtPath) =
	@{pop->method}{qw(login password server srcPath tgtPath)};
    defined $login    || die "No FTP server login specified";
    defined $password || die "No FTP server password specified";
    defined $server   || die "No FTP server specified";
    defined $srcPath  || die "No source path on the agent's machine specified";
    defined $tgtPath  || die "No target path on the server specified";

    my  $ftp = Net::FTP->new("$server");
    $ftp->login("$login","$password");
    $ftp->binary;
    if (-f $srcPath) {}
    my $content = Utilities::ftpFetch($ftp, $srcPath, $tgtPath, "");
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
# Utility subroutine to recursively fetch source to
# target using ftp session
sub ftpFetch {
     my ($ftp, $srcPath, $tgtPath, $content) = @_;

     for (parse_dir($ftp->dir($srcPath))) {
          my ($name, $type, $size, $mtime, $mode) = @$_;

          if ($type eq 'd') {
               mkdir ("$tgtPath/$name");
               $content .= "source dir: $srcPath/$name ".
                           "new target dir: $tgtPath/$name\n";
               $content = ftpFetch($ftp, "$srcPath/$name",
                                   "$tgtPath/$name", $content);
          }
          elsif ($type eq 'f') {
               $content .= "Source file: $srcPath/$name --> ".
                           "New target file: $tgtPath/$name\n";
               $ftp->get("$srcPath/$name", "$tgtPath/$name");
          }
     }

    return $content;
}
#######################################################################
