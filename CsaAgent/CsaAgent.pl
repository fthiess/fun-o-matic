#!/usr/local/ActivePerl-5.8/bin/perl -w
# $Header$

# CsaAgent: Remote system management agent, part of the Cyberscape
# Game Center Management System.  Allows remote monitoring and control
# of personal computers used in internet cafes / game centers.


# ***** BEGIN LICENSE BLOCK *****
# Version: MPL 1.1/GPL 2.0/LGPL 2.1
#
# The contents of this file are subject to the Mozilla Public License Version
# 1.1 (the "License"); you may not use this file except in compliance with
# the License. You may obtain a copy of the License at
# http://www.mozilla.org/MPL/
#
# Software distributed under the License is distributed on an "AS IS" basis,
# WITHOUT WARRANTY OF ANY KIND, either express or implied. See the License
# for the specific language governing rights and limitations under the
# License.
#
# The Original Code is CsaAgent.
#
# The Initial Developer of the Original Code is
# Cyberscape Enterprises, Inc.
# Portions created by the Initial Developer are Copyright (C) 2003-2004
# the Initial Developer. All Rights Reserved.
#
# Contributor(s):
#   Forrest Thiessen (thiessen@cyberscapearena.com)
#   Gregory Bloom (Gregory.Bloom@gmail.com)
#
# Alternatively, the contents of this file may be used under the terms of
# either the GNU General Public License Version 2 or later (the "GPL"), or
# the GNU Lesser General Public License Version 2.1 or later (the "LGPL"),
# in which case the provisions of the GPL or the LGPL are applicable instead
# of those above. If you wish to allow use of your version of this file only
# under the terms of either the GPL or the LGPL, and not to allow others to
# use your version of this file under the terms of the MPL, indicate your
# decision by deleting the provisions above and replace them with the notice
# and other provisions required by the GPL or the LGPL. If you do not delete
# the provisions above, a recipient may use your version of this file under
# the terms of any one of the MPL, the GPL or the LGPL.
#
# ***** END LICENSE BLOCK *****


# In progress for version 2.1:
# - See if authenticate method of bypassing null parameter problem will
#   work for other subs
# - BUG: drives command shows some serial numbers as negative; maybe it
#   should be displayed as an unsigned integer instead of signed?
# - Make putFiles/getFiles overwrite directories/files during transfers
#   (right now they require that target directories don't exist)
#   UPDATE: putFiles seems to tell you overwrites are successful, but
#   doesn't do them at all.
# - Hog times out during long FTP transfers--they are still running when
#   Hog reports they are done.  Maybe have csaAgent send some kind of
#   heartbeat signal?  Something that could be used to display a progress
#   indicator?
# - BUG: Can't delete dcpp/dc++
# - BUG: When doing getFiles on a long name with spaces, file is copied
#   to server with a single-character filename--that letter being the last
#   character of the full real name of the file.
# - BUG: Seems we can't deal with non-standard character sets; Korean
#   directory name can't be used.
# - Check for memory leaks
# - Figure out why CsaAgent.pm doesn't get correct local IP on Louie
# - Why does volume command sometimes affect Counter-Strike, and sometimes not?
# - Need a command-line tool for sending messages to CsaAgent; something
#   suitable for including in croned shell scripts (for example: to mqake
#   a script that will automatically shut everything down at closing time).
#   This tool can completely replace apiTest.pl and testCsa.pl.
# - Drives returns empty untyped items for null serial numbers; is
#   that what we really want?  Regular serial numbers are returned
#   as integer items; a structure with both int and untyped items
#   looks odd, and may have interoperability problems.  However,
#   SOAP::Lite doesn't seem to be able to do the coercion we want
#   on an inner part of a nested structure.

use strict;

our $VERSION = '2.1.0b2';


#######################################################################
# This package contains the "plumbing" needed to implement a Windows service
#######################################################################

package PerlSvc;

our %Config;

sub Startup {
    main::Init();
    while ( ContinueRun(5) ) {
        main::doCSA();
    }
}

sub Interactive {
    main::Init();
    print "CsaAgent $VERSION daemon now running at ", $main::daemon->url, "\n\n";
    
    do { main::doCSA() } while ( PerlSvc::Sleep(5) );
}

sub Install {
    $Config{ServiceName} = 'CsaAgent';
    $Config{DisplayName} = "CSA Agent $VERSION";
    $Config{Interactive} = 'TRUE';
    $Config{Description} =
        'Provides remote management capabilities as part of Cyberscape Game '.
        'Center Management System';
    
    print "\nCsaAgent is copyrighted commercial software that may only be used\n";
    print "in accordance with a valid license agreement.  Unauthorized use or\n";
    print "redistribution is prohibited.    www.cyberscapearena.com\n\n";
}

sub Remove {
    $Config{ServiceName} = 'CsaAgent';
}

sub Help {
    print "\nCsaAgent version $VERSION\n";
    print "This service provides remote management capabilities as part of the\n";
    print "Cyberscape Game Center Management System.  This is copyrighted\n";
    print "commercial software that may only be used in accordance with a valid\n";
    print "license agreement.  Unauthorized use or redistribution is prohibited.\n";
    print "                    www.cyberscapearena.com\n\n";
}


######################################################################
# The "main" package contains subs to initialize the agent, as well
# as the agent's event handler
#######################################################################

package main;

use SOAP::Transport::HTTP;

use Crypt::CBCeasy qw( Rijndael );   # For config file encryption
use Crypt::Rijndael;                 # For config file encryption
use Digest::SHA1 qw( sha1_base64 );  # For config file integrity check
use FindBin qw( $Bin );              # To locate the directory CsaAgent lives in
use MIME::Base64;                    # For config file integrity check
use Net::Ping;                       # To determine if a default syslog server exists
use Socket;                          # Has some functions needed to decode IP addresses
use Sys::Hostname;                   # To determine hostname


sub Init {
    $main::configFile  = "$Bin/CsaAgent.cfg";   # Name of config file used by CSA
    $main::configKey   = 'my key';              # Encryption key used on the config file
    $main::authWindow  =  300;                  # Authentication time window, seconds
    $main::authGCLimit =  100;                  # Max size of auth token cache before we garbage collect

    # This code will generally be running as services are starting up during
    # the computer's boot process, but networking starts up late in the boot;
    # the following code tries to set the local IP address, and keeps trying
    # until networking is started and the IP address can be determined.
    do {
        $main::myIP = inet_ntoa( scalar gethostbyname( hostname() ) );
        sleep(15) if $main::myIP eq '127.0.0.1';
    } until $main::myIP ne '127.0.0.1';
    
    # Set up CsaAgent's default configuration
    my %defaultConfig =
        (authPassword => 'CHANGE_ME', # Default authentication password
         listenPort   => 8013,                  # Default port CsaAgent will listen on for commands
        );
    
    # Read the config file, if there is one; if there isn't set up
    # the default configuration
    my ($rawText, $configText);
    my $useDefaults = 1;
    
    if (-e $main::configFile) {
        if (open CONFIG, $main::configFile) {
            my $hash = <CONFIG>;
            chomp $hash;
           
            {local(undef $/);  #Setup to slurp the file
             $rawText = <CONFIG>;}
    
            if ( $hash eq sha1_base64($main::myIP, $rawText) ) {
                my $rawCrypt = decode_base64($rawText);
                $configText = Rijndael::decipher( $main::configKey, $rawCrypt );
                foreach (split /\n/, $configText) {
                    s/#.*//; s/^\s+//; s/\s+$//;  # clear any whitespace & comments
                    next unless length;
                    my ($param, $value) = split(/\s*=\s*/, $_, 2);
                    $main::config{$param} = $value;
                }
                $useDefaults = 0;
            }
            else {
                CsaUtil::syslog("Config file contents are invalid", 'warning');
                CsaUtil::alarm();
            }
            close CONFIG;
        }
        else {
            CsaUtil::syslog("Config file can't be opened", 'warning');
            CsaUtil::alarm();
        }
    }
    
    # If there's no config file, or if we can't read it, use defaults
    if ($useDefaults) {
        %main::config = %defaultConfig;
        
        # Create a default syslog server if one named "syslog" responds to pings
        my $p = Net::Ping->new('icmp');  # Danger: ICMP won't work if not running as Admin
        $main::config{syslog} = 'syslog' if $p->ping('syslog');
        $p->close();
    }
    
    
    # Create a SOAP daemon
    
    $main::daemon = SOAP::Transport::HTTP::Daemon
      -> new(LocalPort => $main::config{listenPort})
      -> dispatch_to('CsaAgent')
      -> options( {compress_threshold => 5000} );

}

sub doCSA {
    my ($c, $a, $r);
    while ( PerlSvc::ContinueRun() && ( ($c, $a) = $main::daemon->accept ) ) {
        my ($port, $packedAddr) = unpack_sockaddr_in($a);
        $main::peerAddr = inet_ntoa($packedAddr);

        while ($r = $c->get_request) {
            $main::daemon->request($r);
            $main::daemon->SOAP::Transport::HTTP::Server::handle;
            $c->send_response($main::daemon->response);
        }
        $c->close;
        undef $c;
    }
    
    return;
}


#######################################################################
# This package contains all the SOAP RPC functions that CsaAgent implements
#######################################################################

package CsaAgent;

use base qw( SOAP::Server::Parameters );

use Crypt::CBCeasy qw( Rijndael );       # config
use Crypt::Rijndael;                     # config
use Digest::SHA1 qw( sha1_base64 );      # config
use File::Listing;                       # putFiles
use FindBin qw( $Bin );                  # config, play
use MIME::Base64;                        # config
use Net::FTP;                            # putFiles, getFiles
use Time::HiRes qw( time usleep );       # authCheck, beep
use Win32;                               # idle, reportAll
use Win32::OLE;                          # say
use Win32::Process;                      # launch
use Win32::Process::Info;                # ps, reportAll, killName
use Win32::Sound;                        # play
use Win32::API;                          # volume, idle, beep, reportAll
use Win32API::File 0.08 qw( :ALL );      # drives
use Win32API::Registry 0.21 qw( :ALL );  # shutdown


#######################################################################
# version: Returns the version number of CsaAgent
sub version {
    CsaUtil::authenticate(pop);
    return SOAP::Data->name(csaVersion => "CsaAgent version $VERSION");
}
#######################################################################

#######################################################################
# authCheck: Returns information that can be used to troubleshoot
#            authentication problems.  Basically, it returns to the
#            requestor all the information used in creating authentication
#            tokens, except the password.
#            IMPORTANT: Because of it's debugging role, this command
#            is NOT authenticated--anyone can execute it!
sub authCheck {
    my $envelope = pop;
    
    my $headerHash = $envelope->header;
    my $timeStamp = $headerHash->{timeStamp};
    my $deltaTime = defined $timeStamp ? time - $timeStamp : undef;
    
    return SOAP::Data->name(epochTime  => time),
           SOAP::Data->name(deltaTime  => $deltaTime ),
           SOAP::Data->name(authWindow => $main::authWindow),
           SOAP::Data->name(agentIP    => $main::myIP),
           SOAP::Data->name(peerIP     => $main::peerAddr);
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
    my (@procId, @name, @path, @userTime, @memory);
    
    my $envelope = pop;
    CsaUtil::authenticate($envelope);

    my $pi = Win32::Process::Info->new();
    my @info = $pi->GetProcInfo();

    foreach my $proc (@info) {
        if (defined $proc->{ExecutablePath}) {
                push @procId,   $proc->{Handle};
                push @name,     $proc->{Name};
                push @path,     $proc->{ExecutablePath};
                push @userTime, $proc->{UserModeTime};
                push @memory,   $proc->{WorkingSetSize};
        }
    }

    return SOAP::Data -> name(procId   => \@procId),
           SOAP::Data -> name(name     => \@name),
           SOAP::Data -> name(userTime => \@userTime),
           SOAP::Data -> name(memory   => \@memory),
           SOAP::Data -> name(path     => \@path);
}
#######################################################################

#######################################################################
# reportAll: Returns lots of information about what's going on in the
#            PC running CsaAgent.  This is intended primarily for use
#            by a management program that periodically polls all
#            CsaAgents.  The data returned by this method is a
#            a combination of what you would get from the ps, volume,
#            and idle methods.
sub reportAll {
    my $envelope = pop;
    CsaUtil::authenticate($envelope);

    # To do our dirty work we're going to hijack the ps, volume and idle
    # methods; for the sake of efficiency, we turn off authentication
    # while we're doing so, then set it back the way it was when we're done.
    my $password = $main::config{authPassword};
    delete $main::config{authPassword};
    
    my @psResult   = ps(0);
    my @volResult  = volume(0);
    my @idleResult = idle(0);

    $main::config{authPassword} = $password if defined $password;

    return @psResult, @volResult, @idleResult;
}
#######################################################################

#######################################################################
# killPID: Send kill signal to all processes with Process IDs (PIDs) in
#          the "pidList" array argument.
sub killPID {
    my $failed = 0;
    my @pidList;
    
    my $envelope = pop;
    CsaUtil::authenticate($envelope);
    
    (@_ > 1) or die "kill: No processes specified to kill"; 
    my $pidListRef = $envelope->method->{pidList};
    if (defined $pidListRef) {@pidList = @{$pidListRef};}
    else {die "No processes specified to kill";}

    die "kill: Some specified processes could not be signaled"
        if kill(9, @pidList) < @pidList;
    return;
}
#######################################################################

#######################################################################
# killName: Send kill signal to all processes whose names are the same
#           as one specified in an argument (on XP multiple processes
#           can have the same name).
sub killName {
    
    my $envelope = pop;
    CsaUtil::authenticate($envelope);
    
    (@_ > 1) or die "kill: No processes specified to kill"; 
    my $procName = $envelope->method->{procName};
    die "No processes specified to kill" if not defined $procName;

    my $pi = Win32::Process::Info->new();
    my @info = $pi->GetProcInfo();
    
    my $failed = 0;
    foreach my $proc (@info) {
        if (defined $proc->{ExecutablePath}) {
            if ($proc->{Name} eq $procName) {
                $failed = 1 if not kill(9, $proc->{Handle});
            }
        }
    }

    die "kill: Some specified processes could not be signaled" if $failed;
    return;
}
#######################################################################

#######################################################################
# idle: returns time since last user input event (keyboard or mouse)
#       and time since system started, both in seconds.
sub idle {
    CsaUtil::authenticate(pop);
    
    Win32::API::Struct->typedef('LASTINPUTINFO', qw(
                                UINT cbSize;
                                DWORD dwTime;
                            ));

    Win32::API->Import('user32', 'BOOL GetLastInputInfo (LASTINPUTINFO plii)')
        or die "idle: Failed to import GetLastInputInfo";
    
    my $sinceStart = Win32::GetTickCount;
    
    my $inputInfo = Win32::API::Struct->new('LASTINPUTINFO');
    $inputInfo->{cbSize} = $inputInfo->sizeof;
    
    GetLastInputInfo($inputInfo);
    my $idleTime = ($sinceStart - $inputInfo->{dwTime})/1000;
    
    return SOAP::Data -> type('float') -> name(idleTime   => $idleTime),
	   SOAP::Data -> type('int')   -> name(sinceStart => int($sinceStart/1000));
}
#######################################################################

#######################################################################
# volume: Set volume level.  Regardless of whether or not a new volume
#         level is specified, the left/right volume levels will be
#         returned. Volume levels are in the range 0..255; makes no
#         change if new volume is out of range.  (Uses Win32::API
#         method because Win32::Sound is broken).
sub volume {
    my $envelope = pop;
    CsaUtil::authenticate($envelope);
    
    Win32::API::Type->typedef('MMRESULT', 'DWORD');
    Win32::API::Type->typedef('HWAVEOUT', 'DWORD');
    
    Win32::API->Import(
                'winmm',
                "MMRESULT waveOutGetVolume (HWAVEOUT deviceId, LPDWORD volume)")
        or die "volume: Failed to import waveOutGetVolume";
    
    my $newVolume;

    if (@_ > 1) {
        $newVolume = $envelope->method->{newVolume};
        }

    if (defined $newVolume and $newVolume >= 0 and $newVolume <= 255) {
        $newVolume <<= 8;
        my $leftRightVol = ($newVolume << 16) | $newVolume;

        Win32::API->Import(
                    'winmm',
                    "MMRESULT waveOutSetVolume (HWAVEOUT deviceId, DWORD volume)")
            or die "volume: Failed to import waveOutSetVolume";
        
        waveOutSetVolume(0, $leftRightVol) and die "volume: Can't set volume";
    }

    my $readLeftRightVol = 0xdeadbeef;        # reserve a 4-byte buffer
    waveOutGetVolume(0, $readLeftRightVol) and die "Unable to read volume";
    my $left  =  $readLeftRightVol           >> 24;
    my $right = ($readLeftRightVol & 0xffff) >>  8;

    return SOAP::Data -> type('int') -> name(left  => $left),
	   SOAP::Data -> type('int') -> name(right => $right);
}
#######################################################################

#######################################################################
# play: Play a sound, if one is specified.  Regardless of whether or
#       not a sound is given, a list of available sounds will be
#       returned.
sub play {
    my $soundFile;
    
    my $envelope = pop;
    CsaUtil::authenticate($envelope);
     
    if (@_ > 1) {
        $soundFile = $envelope->method->{soundFile};
        }

    if (defined $soundFile and $soundFile ne '') {
        my $soundPath = "$Bin/Sounds/$soundFile";

        -f $soundPath or die "play: Soundfile $soundFile not found";
        
        defined Win32::Sound::Play($soundPath, SND_ASYNC) or die "play: Can't play $soundFile";
    }

    my @soundList;
    opendir(SOUNDS, "$Bin/Sounds");
    my @sounds = grep (/\.wav/, readdir(SOUNDS));
    closedir(SOUNDS);
    foreach my $sound (@sounds) {
        push @soundList, $sound;
    }
    return SOAP::Data -> name(soundList => \@soundList);
}
#######################################################################

#######################################################################
# say: Speak a message in the "message" argument using Microsoft's
#      Text-to-Speech API.
sub say {
    my $envelope = pop;
    CsaUtil::authenticate($envelope);
    
    (@_ > 1) or die "say: No message specified";   
    my $message = $envelope->method->{message};
    defined $message or die "say: No message specified";

    my $voice = Win32::OLE->new('SAPI.SpVoice');
    $voice->Speak($message);

    return;
}
#######################################################################

#######################################################################
# beep: Play a tone on the PC's built-in speaker.  Frequency is in Hertz,
# and duration is in milliseconds.
sub beep {
    my ($frequency, $duration, $repeat);
    
    my $envelope = pop;
    CsaUtil::authenticate($envelope);
    
    if (@_ > 1) {  
        ($frequency, $duration, $repeat) = @{$envelope->method}{qw(frequency duration repeat)};
    }
    $frequency = 2000 if not defined $frequency;
    $duration  = 1000 if not defined $duration;
    $repeat    =    1 if not defined $repeat;

    Win32::API->Import('kernel32', 'LONG Beep (LONG frequency, LONG duration)')
        or die "beep: Failed to import Beep";
    
    for (my $i=0; $i<$repeat; $i++) {
        Beep($frequency, $duration);
        usleep 500000;       # 0.5 second quiet interval between repetitions
    }
    
    return;
}
#######################################################################

#######################################################################
# cmd: Execute a command and return the results.
sub cmd {
    my ($command, $directory);
    
    my $envelope = pop;
    CsaUtil::authenticate($envelope);
    
    if (@_ > 1) {
        ($command, $directory) = @{$envelope->method}{qw(command directory)};
    }

    defined $command or die "cmd: No command specified";
    if (not defined $directory) {
        $directory = '.';
    }

    my $output = qx/pushd $directory && $command/;
    
    return SOAP::Data -> type('string') -> name(resultText => $output);
}
#######################################################################

#######################################################################
# launch: Launch an application.
sub launch {
    my ($application, $arguments, $directory);
    
    my $envelope = pop;
    CsaUtil::authenticate($envelope);
    
    if (@_ > 1) {
        ($application, $arguments, $directory) =
            @{$envelope->method}{qw(application arguments directory)};
    }

    defined $application or die "launch: No executable path specified";

    $directory = '.' if not defined $directory;

    Win32::Process::Create(my $ProcessObj,
                           $application,
                           $arguments,
                           0,
                           NORMAL_PRIORITY_CLASS,
                           $directory) or
        die "launch: Launch failed for $application: ".
            Win32::FormatMessage(Win32::GetLastError());
    
    return;
}
#######################################################################

#######################################################################
# shutdown: Shutdown or reboot the machine. "action" is 0 for shutdown,
#           and 1 for reboot.  Optional parameters: "message" is to
#           be displayed for user before action, "force" with whether
#           or not to force the action, and "delay" is how long to wait
#           from time user is notified until action takes place.
sub shutdown {
    my $envelope = pop;
    CsaUtil::authenticate($envelope);
    
    (@_ > 1) or die "shutdown: No action specified";   
    my ($action, $delay, $force, $message) =
	@{$envelope->method}{qw(action delay force message)};
    defined $action or die "shutdown: No action specified";
    
    Win32API::Registry::AllowPriv('SeShutdownPrivilege', 1) or
	die "shutdown: Unable to set SeShutdownPrivilege";

    my $localMachine = '';
    $delay   = 0  if not defined $delay;
    $force   = 1  if not defined $force;
    $message = '' if not defined $message;

    Win32::InitiateSystemShutdown($localMachine,
				  $message,
				  $delay,
				  $force,
				  $action) or
          die "shutdown: Shutdown failed: $^E";

    return;
}
#######################################################################

#######################################################################
# blockInput: Blocks input (action=1) from both mouse and keyboard,
#             or unblocks it (action=0)
sub blockInput {
    my $envelope = pop;
    CsaUtil::authenticate($envelope);
    
    (@_ > 1) or die "blockInput: No action specified";   
    my $action = $envelope->method->{action};
    defined $action or die "blockInput: No action specified";
    
    Win32::API->Import("user32", 'BOOL BlockInput(BOOL fBlockIt)' )
        or die "blockInput: Failed to import BlockInput";

    BlockInput($action);
    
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
#         same drive.
sub drives {
    my $envelope = pop;
    CsaUtil::authenticate($envelope);
    
    my (@roots, @names, @serialNumbers, @fsTypes, @driveTypes);
    my ($volName, $volNameBufSize, $serialNum, $maxNameLen, $fsFlags, $fsType, $fsTypeBufSize);
    my %driveDesc = (Win32API::File::DRIVE_UNKNOWN     => 'Unknown',
                     Win32API::File::DRIVE_NO_ROOT_DIR => 'No Root',
                     Win32API::File::DRIVE_REMOVABLE   => 'Removable',
                     Win32API::File::DRIVE_FIXED       => 'Fixed',
                     Win32API::File::DRIVE_REMOTE      => 'Remote',
                     Win32API::File::DRIVE_CDROM       => 'CDROM',
                     Win32API::File::DRIVE_RAMDISK     => 'RAM Disk');

    @roots = Win32API::File::getLogicalDrives();

    foreach my $rootPath (@roots) {
	if (not Win32API::File::GetVolumeInformation(
                    $rootPath,
                    $volName, $volNameBufSize,
                    $serialNum,
                    $maxNameLen,
                    $fsFlags,
                    $fsType, $fsTypeBufSize)) {
	    $volName   = '';
	    $serialNum = undef;
	    $fsType    = '';
	}

        my $driveType = $driveDesc{Win32API::File::GetDriveType($rootPath)};

	push @names,         $volName;
	push @serialNumbers, $serialNum;
	push @fsTypes,       $fsType;
	push @driveTypes,    $driveType;
    }

    return SOAP::Data -> name(root         => \@roots),
	   SOAP::Data -> name(name         => \@names),
	   SOAP::Data -> name(serialNumber => \@serialNumbers),
	   SOAP::Data -> name(fsType       => \@fsTypes),
	   SOAP::Data -> name(driveType    => \@driveTypes);
}
#######################################################################

#######################################################################
# putFiles: FTP files from a remote server to the machine the agent
#           resides on.  This function will recursively send all
#           directories and files contained in "srcPath", creating
#           "tgtPath" and new directories under it as needed.  Note
#           that both paths must be specified using "/" as a delimiter.
#           IMPORTANT: for putFiles, "srcPath" MUST be a directory
#           (because there doesn't seem to be a reliabile way of
#           testing whether its a file or directory without a LOT of work).
sub putFiles {
    my $resultText;
    
    my $envelope = pop;
    CsaUtil::authenticate($envelope);
    
    (@_ > 1) or die "putFiles: No parameters specified";
    my ($server, $login, $password, $srcPath, $tgtPath) =
	@{$envelope->method}{qw(server login password srcPath tgtPath)};
    defined $server   or die "putFiles: No FTP server specified";
    defined $login    or die "putFiles: No FTP server login specified";
    defined $password or die "putFiles: No FTP server password specified";
    defined $srcPath  or die "putFiles: No source path on the server specified";
    defined $tgtPath  or die "putFiles: No target path on the agent's machine specified";

    my $ftp = Net::FTP->new($server)
        or die "putFiles: Couldn't connect to $server: $@";
    $ftp->login($login,$password)
        or die "putFiles: Can't login to FTP server: ", $ftp->message;
    $ftp->binary;
    $resultText = CsaUtil::ftpPut($ftp, $srcPath, $tgtPath, '');
    $ftp->quit;

    return SOAP::Data->name(resultText => $resultText);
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
    my $resultText;
    
    my $envelope = pop;
    CsaUtil::authenticate($envelope);
    
    (@_ > 1) or die "getFiles: No parameters specified";
    my ($server, $login, $password, $srcPath, $tgtPath) =
	@{$envelope->method}{qw(server login password srcPath tgtPath)};
    defined $server   or die "getFiles: No FTP server specified";
    defined $login    or die "getFiles: No FTP server login specified";
    defined $password or die "getFiles: No FTP server password specified";
    defined $srcPath  or die "getFiles: No source path on the agent's machine specified";
    defined $tgtPath  or die "getFiles: No target path on the server specified";

    my $ftp = Net::FTP->new($server)
        or die "getFiles: Couldn't connect to $server: $@";
    $ftp->login($login,$password)
        or die "getFiles: Can't login to FTP server: ", $ftp->message;
    $ftp->binary;
    
    if (not $ftp->cwd($tgtPath)) { # An unsatisfying way of testing if remote dir exists
        $ftp->mkdir($tgtPath) or die "getFiles: Couldn't mkdir target path '$tgtPath'";
    }
    
    if (-d $srcPath) {
        $resultText = CsaUtil::ftpGet($ftp, $srcPath, $tgtPath, '');
    }
    elsif (-f $srcPath) {
        $srcPath =~ /.:*.*\/*(.+)/; my $name = $1;
        $ftp->put($srcPath, "$tgtPath/$name")
            or die "getFiles: FTP failed: ", $ftp->message;
        $resultText .= "Source file: $srcPath --> ".
                       "new target file: $tgtPath/$name\n";
    }
    else {die "srcPath '$srcPath' must be a normal file or directory";}
    
    $ftp->quit();

    return SOAP::Data->name(resultText => $resultText);
}
#######################################################################
# config: Read or change CsaAgent persistent configuration.  Regardless
#         of how called, config always returns two arrays, parameters
#         and values, that together specify the parameter/values pairs
#         of the current CsaAgent configuration.  If called with
#         an array of parameters as the only argument, config will
#         delete the corresponding parameter/value pairs from the
#         configuration.  If called with both an array of parameters
#         and an array of values, then the configuration will be
#         changed by adding/updating the specified parameter/value
#         pairs.  If any changes are made to the configuration,
#         a new encrypted configuration file will be saved.
sub config {
    my ($parameter, @parameters, $value, @values);
    
    my $envelope = pop;
    CsaUtil::authenticate($envelope);

    if (@_ > 1) {
        my $argshash = $envelope->method;
        
        my $paramRef = $argshash->{parameters};
        if (defined $paramRef) {@parameters = @{$paramRef};}
        else {die "config: No configuration parameters specified";}
        
        my $valRef   = $argshash->{values};
        if (defined $valRef) {@values = @{$valRef};}
        
        # If values specified, add/change settings
        if (@values) {
            for (my $index = 0; $index < @parameters; $index++) {
                $main::config{$parameters[$index]} = $values[$index];
            }
        }
        
        # If no values specified, delete settings
        else {
            foreach $parameter (@parameters) {
                delete $main::config{$parameter};
            }
        }
    
        # If any changes made, save the modified configuration
        if (scalar @parameters) {
            open CONFIG, ">".$main::configFile
                or die "config: Unable to update configuration file";
            my $plainText = '';
            while ( ($parameter, $value) = each(%main::config) ) {
                $plainText .= "$parameter = $value\n";
            }
            my $rawCypher = encode_base64( Rijndael::encipher($main::configKey, $plainText) );
            my $hash = sha1_base64($main::myIP, $rawCypher)."\n";
            print CONFIG $hash.$rawCypher;
            close CONFIG;
        }
    }

    # Regardless of how config was called, return
    # all parameter/value pairs in configuration
    undef @parameters;  undef @values;
    while ( ($parameter, $value) = each(%main::config) ) {
        push @parameters, $parameter;
        push @values,     $value;
    }
    return SOAP::Data -> name(parameters => \@parameters),
           SOAP::Data -> name(values     => \@values);
}


#######################################################################
# This package contains private utility functions used by CsaAgent; they
# have to be in a separate package so that they aren't exposed as
# externally callable methods
#######################################################################

# Private Utility functions used by CsaAgent

package CsaUtil;

use Digest::SHA1 qw( sha1_base64 );
use File::Listing;
use Net::FTP;
use Net::Syslog;
use Time::HiRes qw( time );
use Win32::API;

#######################################################################
# Utility subroutine to validate the caller's authentication token.
# If the token is invalid, an alarm will be sounded and, if configured,
# a message will be sent to syslog.  All token data will be extracted
# from the header of the SOAP message CsaAgent is responding to.
# Authenticate's only argument is the SOAP envelope of the command to
# be authenticated.  Note that if the authPassword config parameter
# has been deleted, then authentication will be disabled
# IMPORTANT: Because a timestamp is part of the token, clocks on
# computers using CsaAgent must be synchronized to within the tolerance
# set by the authWindow parameter.
{
    my %tokenCache;
    
    sub authenticate {
        my $password = $main::config{authPassword};
        return if not defined $password;       # Authentication disabled if no password set
        
        my ($envelope) = shift;

        my ($pack, $file, $line, $method, $hasargs, $wantarray,
            $evaltext, $is_require) = caller(1);
        $method =~ s/.*:://;      # Name of method asking for authentication

        my $headerHash = $envelope->header;
        my $timeStamp = $headerHash->{timeStamp};
        my $authToken = $headerHash->{authToken};

        if (defined $timeStamp and
            defined $authToken and
            not defined $tokenCache{$authToken} and
            abs(time - $timeStamp) <= $main::authWindow) {
                my $token = sha1_base64($password, $timeStamp, $main::myIP, $main::peerAddr)."=";
                if ($authToken eq $token) {
                    $tokenCache{$authToken} = $timeStamp;    # Cache token so it can't be used again
                    if (keys %tokenCache > $main::authGCLimit) {
                        while ( my ($at, $tm) = each(%tokenCache) ) {   # Garbage collection
                            delete $tokenCache{$at} if abs ($tm - time) > $main::authWindow;
                        }
                    }
                    return;  # Token is good, we're properly authenticated
                }
        }
        
        CsaUtil::syslog(
            "Authentication failure executing method '$method' from $main::peerAddr",
            "alert");
        CsaUtil::alarm();
        die "Authentication failure\n";
    }
}
#######################################################################

#######################################################################
# Utility subroutine to send a message to syslog, if a syslog server
# has been configured
{
    my $syslogObj;
    
    sub syslog {
        return if not defined $main::config{syslog};
        
        my ($message, $priority) = @_;
        
        if (not defined $syslogObj) {
            $syslogObj = new Net::Syslog(SyslogHost => $main::config{syslog},
                                         Name       => "CsaAgent",
                                         Facility   => 'authpriv',
                                         Priority   => 'info');
        }
    
        $syslogObj->send($message, Priority => $priority);
        return;
    }
}
#######################################################################

#######################################################################
# Utility subroutine to play an "alarm" sound on the PC built-in
# speaker (we use the PC speaker so that the alarm will sound even if
# regular audio speakers are turned down or turned off).
sub alarm {
    Win32::API->Import('kernel32', 'LONG Beep (LONG frequency, LONG duration)')
        or return 0;
        
    Beep(2000, 1000);
    Beep(1500,  500);
    Beep(2000, 1000);
    Beep(1500,  500);
    
    return;
}
#######################################################################

#######################################################################
# Utility subroutine to recursively receive remote source into local
# target using an established ftp session
sub ftpPut {
    my ($ftp, $srcPath, $tgtPath, $resultText) = @_;
    
    if (not -e $tgtPath) {
        mkdir($tgtPath) or die "putFiles: Couldn't mkdir target path '$tgtPath'";
    }

    for (parse_dir($ftp->dir($srcPath))) {
        my ($name, $type, $size, $mtime, $mode) = @$_;

        if ($type eq 'd') {
            mkdir ("$tgtPath/$name") or die "Couldn't mkdir target path '$tgtPath/$name'";
            $resultText .= "Source directory: $srcPath/$name, ".
                           "new target directory: $tgtPath/$name\n";
            $resultText = ftpPut($ftp, "$srcPath/$name",
                                "$tgtPath/$name", $resultText);
        }
        elsif ($type eq 'f') {
            $ftp->get("$srcPath/$name", "$tgtPath/$name")
                or die "putFiles: FTP transfer failed: ", $ftp->message;
            $resultText .= "Source file: $srcPath/$name --> ".
                           "new target file: $tgtPath/$name\n";
        }
    }

    return $resultText;
}
#######################################################################

#######################################################################
# Utility subroutine to recursively send local source to remote
# target using an established ftp session
sub ftpGet {
    my ($ftp, $srcPath, $tgtPath, $resultText) = @_;

    opendir(my $handle, $srcPath) or die "getFiles: Can't opendir source path '$srcPath'";
    
    while ( defined (my $name = readdir($handle)) ) {
        next if $name =~ /^\.\.?$/;
        if (-d "$srcPath/$name") {
            $ftp->mkdir("$tgtPath/$name")
                or die "getFiles: FTP couldn't mkdir target path '$tgtPath/$name': ", $ftp->message;
            $resultText .= "Source directory: $srcPath/$name, ".
                           "new target directory: $tgtPath/$name\n";
            $resultText .= ftpGet($ftp, "$srcPath/$name", "$tgtPath/$name", $resultText);
        }
        elsif (-f "$srcPath/$name") {
            $ftp->put("$srcPath/$name", "$tgtPath/$name")
                or die "getFiles: FTP transfer failed: ", $ftp->message;
            $resultText .= "Source file: $srcPath/$name --> ".
                           "new target file: $tgtPath/$name\n";
        }
    }
    
    closedir($handle);
    
    return $resultText;
}
#######################################################################
