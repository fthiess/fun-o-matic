#!/usr/local/ActivePerl-5.8/bin/perl -w
# $Header$

# This is the code for the full CsaAgent, implemented as a stand-alone
# daemon for testing purposes.
# FJT 11 Jan 2004, based on earlier HTTP-based csaClient by GJB

# Development notes:
#   - Test calls completely omitting optional parameters (not just leaving
#     them blank); seems like we might need a different way of loading
#     call parameters, because omitted ones cause an error in the current system.
#   - Improve comments for each call, including call and return parameters
#     for each procedure
#   - Why doesn't the stand-alone .exe work on a machine other than
#     the development one?  Missing dependencies?
#   - Is there anything that can be done to fix Win32::Sound::Volume?
#   - Put subs in an order than looks aesthetic
#   - Add call to return mounted drives and drive information
#   - Implement getFiles (see notes under that sub)
#   - Decide whether or not to merge reboot and shutdown, and to make
#     extra parameters accessible as optional arguments
#   - Check out performance results of turning on wire compression,
#     particularly on ps responses

use strict;
use SOAP::Transport::HTTP;
#use Fcntl qw(:seek);
#use Win32::Service;

our $VERSION = '2.0a1';

$ENV{HTTP_proxy} = "http://localhost:5049/";  # SOAPscope proxy


# Create a SOAP daemon; in the actual application, we'll set
# up as a Windows service, instead

my $daemon = SOAP::Transport::HTTP::Daemon
  -> new (LocalPort => 8012)
  -> dispatch_to('CsaAgent')
  -> handle;

#######################################################################
#######################################################################
#######################################################################

# Package that contains all the SOAP RPC calls that the CsaAgent implements

package CsaAgent;

use base qw(SOAP::Server::Parameters);

use File::Listing;
use Net::FTP;
use Win32::OLE;
use Win32::Process;
use Win32::Process::Info;
use Win32::Sound;
use Win32API::Registry 0.21 qw( :ALL );


#######################################################################
# ps: Returns information about currently running processes
#     in three arrays
sub ps {
     my (@procId, @userTime, @path);

     my $pi = Win32::Process::Info->new();
     my @info = $pi->GetProcInfo();

     my $index = 0;
     foreach my $proc (@info) {
          if (defined $proc->{ExecutablePath}) {
               #$procId[$index] = $proc->{Handle};
               #$path[$index] = $proc->{ExecutablePath};
               #$userTime[$index] = $proc->{UserModeTime};
               #$index++;
               push @procId,   $proc->{Handle};
               push @path,     $proc->{ExecutablePath};
               push @userTime, $proc->{UserModeTime};
          }
     }

     return SOAP::Data->name('procId' => \@procId),
	    SOAP::Data->name('path' => \@path),
            SOAP::Data->name('userTime' => \@userTime);
}

# Alternate implementation of ps that returns two hashes
# serialized as maps.
sub ps2 {
     my %procId;
     my %userTime;

     my $pi = Win32::Process::Info->new();
     my @info = $pi->GetProcInfo();

     foreach my $proc (@info) {
          if (defined $proc->{ExecutablePath}) {
               $procId{$proc->{ExecutablePath}} = $proc->{Handle};
               $userTime{$proc->{ExecutablePath}} = $proc->{UserModeTime};
          }
     }

     return SOAP::Data->name('procId')   -> type(map => \%procId),
	    SOAP::Data->name('userTime') -> type(map => \%userTime);
}


#######################################################################
# kill: Send kill signal to all processes in input parameter list.
#       Returns 1 if all kill messages were successful, otherwise 0.
sub kill {
     my $failed = 0;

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
# volume: If called with one parameter, sets the volume to the level
#         specified.  Regardless of whether a new volume level is
#         specified or not, returns two values giving the current
#         left and right volume settings, or -1 if the operation failed.
sub volume {
     my $newVolume = @{pop->method}{qw(newVolume)};
    
     if (defined $newVolume) {
          $newVolume = 0 if $newVolume < 0;
          $newVolume = 255 if $newVolume > 255;
          
          defined Win32::Sound::Volume($newVolume) || die "Can't set volume to $newVolume";
     }
    
     if (not defined Win32::Sound::Volume()) {
          die "Can't get volume: $!";
     }
    
     my ($left, $right) = Win32::Sound::Volume();
# Found a book that says the above line doesn't work properly, and so
# instead you should do it this way:
#   my ($left, $right) = unpack("S2",Win32::Sound::Volume());

     return SOAP::Data->type('int') -> name('left' => $left),
	    SOAP::Data->type('int') -> name('right' => $right);
}


#######################################################################
# play: If called with a single parameter, will play a sound contained in
#       a file by that name in the csa\sounds directory.  If called with
#       no parameter, will return an array containing the names of the
#       sounds available to be played (which are, the names of the files
#       in the csa\sounds directory).
sub play {
     my $soundFile = @{pop->method}{qw(soundFile)};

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
     return SOAP::Data->name('soundList' => \@soundList);
}


#######################################################################
# version: returns the version number of CsaAgent
sub version {
    return SOAP::Data->name('csaVersion' => "CsaAgent version $VERSION");
}
#######################################################################

#######################################################################
# cmd: execute a command and return the results
sub cmd {
     my ($command, $directory) = @{pop->method}{qw(command directory)};

     defined $command || die "No command specified";
     if (not defined $directory) {
          $directory = ".";
     }

     my $output = qx/pushd $directory && $command/;
    
     return SOAP::Data->type('string')->name('resultText' => $output);
}
#######################################################################

#######################################################################
# say: Speak a message using Microsoft's Text-to-Speech API
sub say {
     my ($message) = @{pop->method}{qw(message)};
    
     defined $message || die "No message specified";

     my $voice = Win32::OLE->new('SAPI.SpVoice');
     $voice->Speak($message);
     
     return;
}
#######################################################################

#######################################################################
# launch: Launch an application
sub launch {
     my ($application, $arguments, $directory) =
          @{pop->method}{qw(application arguments directory)};
     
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
# reboot: reboot the machine
sub reboot {
     Win32API::Registry::AllowPriv("SeShutdownPrivilege", 1) ||
          die "Unable to set SeShutdownPrivilege";

     my $localMachine = "";
     my $delay = 0;
     my $force = 1;
     my $message = "";
     my $reboot = 0;
                
     Win32::InitiateSystemShutdown($localMachine,
                                   $message,
                                   $delay,
                                   $force,
                                   $reboot) ||
          die "System reboot failed: $^E";
     
     return;
}
#######################################################################

#######################################################################
# shutdown: shutdown the machine
sub shutdown {
     Win32API::Registry::AllowPriv("SeShutdownPrivilege", 1) ||
          die "Unable to set SeShutdownPrivilege";

     my $localMachine = "";
     my $delay = 0;
     my $force = 1;
     my $message = "";
     my $reboot = 0;
                
     Win32::InitiateSystemShutdown($localMachine,
                                   $message,
                                   $delay,
                                   $force,
                                   $reboot) ||
          die "System reboot failed: $^E";
     
     return;
}
#######################################################################

#######################################################################
# putFiles: FTP files from a server to the machine the agent resides on
sub putFiles {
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

     return SOAP::Data->name('resultText' => $content);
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
sub getFiles {
     die "CsaAgent getFiles call not yet implemented";
     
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
