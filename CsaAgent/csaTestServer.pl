#!/usr/local/ActivePerl-5.8/bin/perl -w

# The purpose of this test server and its accompanying test client
# is to illustrate how to pass and return RPC parameters via SOAP
# in the ways that are most useful to implementing csaAgent.
# FJT 11 Jan 2004
# $Header$

# Development notes:
#   - Test calls completely omitting optional parameters (not just leaving
#     them blank); seems like we might need a different way of loading
#     call parameters, because omitted ones cause an error in the current system.
#   - Check that SOAP parameter names and Perl variable names are the same
#   - Define call and return parameters in comments for each procedure
#   - See about shortening the syntax of some of the "if" statements
#   - Why do we need to put "use" in each subroutine, rather than at top?
#     Would it work to put them at the top of the package?
#   - Where can we put ftpFetch so that it isn't accessible as a SOAP call?
#   - Why doesn't the stand-alone .exe work on a machine other than
#     the development one?  Missing dependencies?
#   - Decide whether to leave ps responses as maps or change to something else
#   - Is there anything that can be done to fix Win32::Sound::Volume?
#   - Put subs in an order than looks aesthetic
#   - Add call to return mounted drives and drive information


our $VERSION = '2.0a1';

use SOAP::Transport::HTTP;

# Only necessary to let SOAPscope monitor messages when client & server
# are on the same machine
$ENV{HTTP_proxy} = "http://localhost:5049/";

use strict;
use File::Listing;
use Net::FTP;
use Fcntl qw(:seek);
use Data::Dumper;
use Win32::Service;
#use HTTP::Daemon;
#use HTTP::Status;  
#use URI::Escape;
#use CGI qw/:standard/;
#use CGI::URI2param qw(uri2param);
use Win32;    
use Win32::Process;
use Win32::Process::Info;
use Win32::Sound;
use Win32API::Registry 0.21 qw( :ALL );
#use Win32::TieRegistry 0.20 qw(
#        TiedRef $Registry
#        Delimiter /  ArrayValues 1  SplitMultis 1  AllowLoad 1
#        REG_SZ REG_EXPAND_SZ REG_DWORD REG_BINARY REG_MULTI_SZ
#        KEY_READ KEY_WRITE KEY_ALL_ACCESS
#    );


my $daemon = SOAP::Transport::HTTP::Daemon
  -> new (LocalPort => 8012)
  -> dispatch_to('csaAgent')
  -> handle;



package csaAgent;

use Data::Dumper;
use File::Listing;
use Net::FTP;

use base qw(SOAP::Server::Parameters);


my ($envelope, $argshash);


# ps: Returns information about currently running processes
#     in two hashes, with the keys to both being the path to
#     a running executable: %procID contains the process IDs,
#     and %userTime contains the number of seconds of user
#     time used by each process.
sub ps {
     my %procId;
     my %userTime;

     my $pi = Win32::Process::Info->new();
     my @info = $pi->GetProcInfo();

     foreach my $proc (@info) {
          if (defined $proc->{ExecutablePath}) {
               $procId{$proc->{ExecutablePath}} = $proc->{Handle};
          }
     }
   
     return SOAP::Data->name('procId')   -> type(map => \%procId),
	    SOAP::Data->name('userTime') -> type(map => \%userTime);
}


# kill: Send kill signal to all processes in input parameter list.
#       Returns 1 if all kill messages were successful, otherwise 0.
sub kill {
     my $failed = 0;

     my @pidList = @{pop->method->{'pidList'}};
    
     if (scalar(@pidList) == 0) {die "No processes specified to kill";}

     foreach my $proc (@pidList) {
          print "Killing $proc\n";
          my $dead = kill(9, $proc);
          if (not $dead) {
               $failed = 1;
          }
     }
     
     if ($failed) {die "Some processes could not be killed";}
     return;
}


# volume: If called with one parameter, sets the volume to the level
#         specified.  Regardless of whether a new volume level is
#         specified or not, returns two values giving the current
#         left and right volume settings, or -1 if the operation failed.
sub volume {
     my $newVol = @{pop->method}{qw(newVolume)};
    
     if (defined $newVol) {
          $newVol = 0 if $newVol < 0;
          $newVol = 255 if $newVol > 255;
          
          if (not defined Win32::Sound::Volume($newVol)) {
               die "Can't set volume to $newVol";
          }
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


# play: If called with a single parameter, will play a sound contained in
#       a file by that name in the csa\sounds directory.  If called with
#       no parameter, will return an array containing the names of the
#       sounds available to be played (which are, the names of the files
#       in the csa\sounds directory).
sub play {
     use Win32::Sound;   # Don't understand why this is necessary
     
     my $whichSound = @{pop->method}{qw(file)};

     if (defined $whichSound) {
          my $soundFile = "C:/Program Files/CSA/Sounds/".$whichSound;

          if (not -f $soundFile) {
               die "Soundfile $soundFile not found";
          }
          else {
               if (not defined Win32::Sound::Play($soundFile, SND_ASYNC)) {
                    die "Can't play $soundFile";
               }
          }
     }

     my @soundList;
     opendir(SOUNDS, "C:/Program Files/CSA/Sounds");
     my @sounds = grep (/\.wav/, readdir(SOUNDS));
     foreach my $sound (@sounds) {
          push @soundList, $sound;
     }
     return SOAP::Data->name('soundList' => \@soundList);
}

# version: returns the version number of csaAgent
sub version {
    return SOAP::Data->name('csaVersion' => "CSA Agent version $VERSION");
}

# cmd: execute a command and return the results
sub cmd {
     my ($command, $directory) = @{pop->method}{qw(command directory)};

     if (not defined $command) {
          die "No command specified";
     }
     if (not defined $directory) {
          $directory = ".";
     }

     my $output = qx/pushd $directory && $command/;
    
     return SOAP::Data->type('string')->name('resultText' => $output);

}

# say: Speak a message using Microsoft's Text-to-Speech API
sub say {
     my ($message) = @{pop->method}{qw(message)};
    
     if (not defined $message) {
          die "No message specified";
     }

     my $voice = Win32::OLE->new('SAPI.SpVoice');
     $voice->Speak($message);
     
     return;
}

# launch: Launch an application
sub launch {
     use Win32::Process;
     
     my ($application, $arguments, $directory) =
          @{pop->method}{qw(application arguments directory)};
     
     if (not defined $application) {
          die "No executable path specified";
     }
     if (not defined $directory) {
          $directory = ".";
     }

     my $okay = Win32::Process::Create(my $ProcessObj,
                                       $application,
                                       $arguments,
                                       0,
                                       NORMAL_PRIORITY_CLASS,
                                       $directory);
     
     if (not $okay) {
          die "Launch failed for $application: ".
               Win32::FormatMessage(Win32::GetLastError());
     }
     
     return;
}

# reboot: reboot the machine
sub reboot {
     use Win32API::Registry 0.21 qw( :ALL );
     
     my $okay = AllowPriv("SeShutdownPrivilege", 1);
     if (not $okay) {
          die "Unable to set SeShutdownPrivilege";
          }

     my $localMachine = "";
     my $delay = 0;
     my $force = 0;
     my $message = "";
                
     $okay = InitiateSystemShutdown($localMachine,
                                    $message,
                                    $delay,
                                    $force,
                                    1);
     if (not $okay) {
          die "System reboot failed: $^E";
     }
     
     return;
}


# shutdown: shutdown the machine
sub shutdown {
     use Win32API::Registry 0.21 qw( :ALL );
     
     my $okay = AllowPriv("SeShutdownPrivilege", 1);
     if (not $okay) {
          die "Unable to set SeShutdownPrivilege";
          }

     my $localMachine = "";
     my $delay = 0;
     my $force = 0;
     my $message = "";
                
     $okay = InitiateSystemShutdown($localMachine,
                                    $message,
                                    $delay,
                                    $force,
                                    0);
     if (not $okay) {
          die "System shutdown failed: $^E";
     }
     
     return;
}

# putFiles: FTP files from a server to the machine the agent resides on
sub putFiles {
     my ($login, $password, $server, $srcPath, $tgtPath) =
          @{pop->method}{qw(login password server srcPath tgtPath)};
     if (not defined $login) {
          die "No FTP server login specified";
     }
     if (not defined $password) {
          die "No FTP server password specified";
     }
     if (not defined $server) {
          die "No FTP server specified";
     }
     if (not defined $srcPath) {
          die "No source path on the server specified";
     }
     if (not defined $tgtPath) {
          die "No target path on the agent's machine specified";
     }

     my  $ftp = Net::FTP->new("$server", Debug => 0);
     $ftp->login("$login","$password");
     $ftp->binary;
     my $content = ftpFetch($ftp, $srcPath, $tgtPath, "");
     $ftp->quit();

     return SOAP::Data->name('resultText' => $content);
}


# get: FTP files from machine running agent to a server
sub getFiles {
     die "csaAgent getFiles call not yet implemented";
}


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
