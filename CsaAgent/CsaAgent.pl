#!/usr/local/ActivePerl-5.8/bin/perl -w

# The purpose of this test server and its accompanying test client
# is to illustrate how to pass and return RPC parameters via SOAP
# in the ways that are most useful to implementing csaAgent.
# FJT 11 Jan 2004

our $VERSION = '2.0a1';

use SOAP::Transport::HTTP;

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
use Win32::TieRegistry 0.20 qw(
        TiedRef $Registry
        Delimiter /  ArrayValues 1  SplitMultis 1  AllowLoad 1
        REG_SZ REG_EXPAND_SZ REG_DWORD REG_BINARY REG_MULTI_SZ
        KEY_READ KEY_WRITE KEY_ALL_ACCESS
    );


my $daemon = SOAP::Transport::HTTP::Daemon
  -> new (LocalPort => 8012)
  -> dispatch_to('csaAgent')
  -> handle;



package csaAgent;

use Data::Dumper;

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
            $userTime{$proc->{ExecutablePath}} = $proc->{UserModeTime};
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
    
    if ( not defined Win32::Sound::Volume() ) {
	die "Can't get volume: $!";
    }
    
    my ($left, $right) = Win32::Sound::Volume();
    return SOAP::Data->type('int') -> name('left' => $left),
	   SOAP::Data->type('int') -> name('right' => $right);
}


# play: If called with a single parameter, will play a sound contained in
#       a file by that name in the csa\sounds directory.  If called with
#       no parameter, will return an array containing the names of the
#       sounds available to be played (which are, the names of the files
#       in the csa\sounds directory).
sub play {
    use Win32::Sound;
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

