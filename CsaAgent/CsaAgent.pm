#!/usr/local/ActivePerl-5.8/bin/perl -w
# $Header$

# Perl module to provide an object-oriented API to access CsaAgents
# running on remote PCs

# The API module doesn't do much argument checking: if you supply the wrong arguments
# the CsaAgent receiving the commands you send will return errors.

# In general, parameters that are optional in the SOAP messages (e.g. the directory
# parameter for cmd) should be specified as nulls when not needed, otherwise SOAP::Lite
# will complain, since this API asks it to send all parameters for each method, and it
# doesn't like to send a parameters with undef values.


use strict;


# Test code
my $obj = CsaAgentAPI->new('67.154.136.227', 8013, 'CHANGE_ME')
            ->ftp('louie.cyberscapearena.net', 'csa', 'CHANGE_ME');

my ($success, $answer) = $obj->version;
print "version: Success=$success, Reply=$answer\n";


#($success, my $left, my $right) = $obj->volume;
#print "volume: Success=$success, Reply=$left/$right\n";

#my ($s, $epochTime, $deltaTime, $authWindow, $agentIP, $peerIP) = $obj->authCheck;
#print "authCheck: Success=", $s,
#      ", epochTime=",  $epochTime,
#      ", deltaTime=",  $deltaTime,
#      ", authWindow=", $authWindow,
#      ", agentIP=",    $agentIP,
#      ", peerIP=",     $peerIP,
#      "\n";


#($success, $answer) = $obj->play('');
#if ($success) {
#    print "play succeeded!\n  List of sounds returned:\n";
#    foreach my $sound ( @$answer ) {
#                print "    $sound\n";
#    }
#}
#else {
#    print "play failed: $answer\n";
#}

#($success, my $procRef, my $pathRef, my $timeRef) = $obj->ps;
#my @procId   = @$procRef;
#my @path     = @$pathRef;
#my @userTime = @$timeRef;

#print "Running Processes:\n",
#    "PID   User Mode Time  Path to Executable\n";
#my @indexSortedByPid = sort {$procId[$a] <=> $procId[$b]} (0..scalar(@procId)-1);
#foreach my $index (@indexSortedByPid) {
#    printf "%4d   %11.6f    %s\n",$procId[$index],$userTime[$index],$path[$index];
#}

#($success, $answer) = $obj->launch('c:/windows/system32/notepad.exe');
#print "launch: Success=$success, Response to launch: $answer\n";

#($success, $answer) = $obj->kill(212, 664);     # New style
#print "kill: Success=$success, Response to kill: $answer\n";

#($success, $answer) = $obj->cmd('dir "c:/program files"', '');
#print "cmd: Success=$success, Response to cmd: $answer\n";

#($success, $answer) = $obj->say('Jimmy, Jimmy, Jimmy!');
#print "say: Success=$success, Response to say: $answer\n";

#($success, $answer) = $obj->shutdown;
#print "shutdown: Success=$success, Response to shutdown: $answer\n";

#($success, $answer) = $obj->reboot;
#print "reboot: Success=$success, Response to reboot: $answer\n";

#($success, my $rootRef, my $nameRef, my $serialNumberRef, my $fsTypeRef, my $driveTypeRef) = $obj->drives;
#my @root         = @$rootRef;
#my @name         = @$nameRef;
#my @serialNumber = @$serialNumberRef;
#my @fsType       = @$fsTypeRef;
#my @driveType    = @$driveTypeRef;
#
#print "Drives:\n",
#    "ROOT   NAME          SERIAL NUMBER  FILE SYS    TYPE\n";
#foreach my $index (0..scalar(@root)-1) {
#    printf "%3s  %-15s %12d   %-8s  %s\n",
#        $root[$index],$name[$index],$serialNumber[$index],$fsType[$index],$driveType[$index];
#}

#($success, $answer) = $obj->beep(2000, 1000);
#print "beep: Success=$success, Response to beep: $answer\n";

#($success, $answer) = $obj->msgBox('Test window message', 4, 'Test Window Title');
#print "msgBox: Success=$success, result=$answer\n";

#($success, $answer) = $obj->getFiles('c:/windows/zapotec.bmp', '/home/csa');
#print "getFiles: Success=$success, Response=$answer\n";

#($success, $answer) = $obj->putFiles('/home/csa', 'c:/My Music');
#print "putFiles: Success=$success, Response=$answer\n";

#($success, my $paramRef, my $valueRef) = $obj->config;
#if ($success) {
#    print "Config command succeeded; returned configuration:\n";
#    foreach my $index (0..scalar(@$paramRef)-1) {
#        print "$${paramRef}[$index] = ${$valueRef}[$index]\n";
#    }
#}
#else {
#    print "Config command failed: $paramRef\n";
#}


exit;



package CsaAgentAPI;

use SOAP::Lite;
use IO::Socket;
use Sys::Hostname;


#######################################################################
# Construct a new CsaAgent object
sub new {
  my $class    = shift;
  
  my $targetIP = shift;  # This MUST be a numeric IP address, since it's used in authentication
  my $csaPort  = shift;
  my $password = shift;

  
  # This should work on both Linux and Windows:
  my $myIP = inet_ntoa( scalar gethostbyname( hostname() ) );
  
  my $soapObj = SOAP::Lite
    -> uri('http://cyberscapearena.com/CsaAgent')
    -> proxy("http://$targetIP:$csaPort",
             options => {compress_threshold => 5000}
             );
  
  my $self = bless {soapObj  => $soapObj,
                    password => $password,
                    myIP     => $myIP,
                    targetIP => $targetIP,
                   }, $class;
  
  return $self;
}

#######################################################################
# Set parameters used by ftpPut and ftpGet
sub ftp {
    my $self = shift;
    
    $self->{ftpServer}   = $_[0];
    $self->{ftpLogin}    = $_[1];
    $self->{ftpPassword} = $_[2];

    return $self;
}


#######################################################################
#######################################################################
#######################################################################
sub version {
    my $self = shift;
    
    my $soapObj = $self->{soapObj};

    my $response = $soapObj->version( Utilities::authentication($self) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, $response->method->{csaVersion}) : 1;
}

#######################################################################
sub volume {
    my $self = shift;
    
    my $soapObj = $self->{soapObj};
  
    my $response = $soapObj->volume( Utilities::authentication($self),
                                     SOAP::Data->type('int')->name(newVolume => $_[0]) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, $response->method->{left}, $response->method->{right}) : 1;

}

#######################################################################
sub authCheck {
    my $self = shift;

    my $soapObj = $self->{soapObj};

    my $response = $soapObj->authCheck( Utilities::authentication($self) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, @{$response->method}
                                {qw(epochTime deltaTime authWindow agentIP peerIP)}) : 1;

}

#######################################################################
sub play {
    my $self = shift;

    my $soapObj = $self->{soapObj};

    my $response = $soapObj->play( Utilities::authentication($self),
                                   SOAP::Data->type('string')->name(soundFile => $_[0]) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, $response->method->{soundList}) : 1;
}


#######################################################################
sub launch {
    my $self = shift;

    my $soapObj = $self->{soapObj};

    my $response = $soapObj->launch(
                        Utilities::authentication($self),
                        SOAP::Data->type('string')->name(application => $_[0]),
                        SOAP::Data->type('string')->name(arguments   => $_[1]),
                        SOAP::Data->type('string')->name(directory   => $_[2])
                                   );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, '') : 1;
}

#######################################################################
sub ps {
    my $self = shift;

    my $soapObj = $self->{soapObj};

    my $response = $soapObj->ps( Utilities::authentication($self) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    my $arghash = $response->method;
    return wantarray ? (1, $arghash->{procId},
                           $arghash->{path},
                           $arghash->{userTime}) : 1;
}

#######################################################################
sub kill {
    my $self = shift;

    my $soapObj = $self->{soapObj};

    my $response = $soapObj->kill( Utilities::authentication($self),
                                   SOAP::Data->name(pidList => \@_) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, '') : 1;
}

#######################################################################
sub cmd {
    my $self = shift;

    my $soapObj = $self->{soapObj};

    my $response = $soapObj->cmd(
                        Utilities::authentication($self),
                        SOAP::Data->type('string')->name(command   => $_[0]),
                        SOAP::Data->type('string')->name(directory => $_[1])
                                   );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, $response->method->{resultText}) : 1;
}

#######################################################################
sub say {
    my $self = shift;

    my $soapObj = $self->{soapObj};

    my $response = $soapObj->say( Utilities::authentication($self),
                                  SOAP::Data->type('string')->name(message => $_[0]) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, '') : 1;
}

#######################################################################
sub shutdown {
    my $self = shift;
    
    my $soapObj = $self->{soapObj};
  
    my $response = $soapObj->shutdown( Utilities::authentication($self),
                                       SOAP::Data->type('int')->name(action => 0) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, '') : 1;
}

#######################################################################
sub reboot {
    my $self = shift;
    
    my $soapObj = $self->{soapObj};
  
    my $response = $soapObj->shutdown( Utilities::authentication($self),
                                       SOAP::Data->type('int')->name(action => 1) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, '') : 1;
}

#######################################################################
sub drives {
    my $self = shift;

    my $soapObj = $self->{soapObj};

    my $response = $soapObj->drives( Utilities::authentication($self) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    my $arghash = $response->method;
    return wantarray ? (1, $arghash->{root},
                           $arghash->{name},
                           $arghash->{serialNumber},
                           $arghash->{fsType},
                           $arghash->{driveType},
                           ) : 1;
}

#######################################################################
sub beep {
    my $self = shift;

    my $soapObj = $self->{soapObj};

    my $response = $soapObj->beep( Utilities::authentication($self),
                                   SOAP::Data->type('int')->name(frequency => $_[0]),
                                   SOAP::Data->type('int')->name(duration  => $_[1]) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, '') : 1;
}

#######################################################################
sub idle {
    my $self = shift;
    
    my $soapObj = $self->{soapObj};
  
    my $response = $soapObj->idle( Utilities::authentication($self) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, $response->method->{idleTime}, $response->method->{sinceStart}) : 1;
}

#######################################################################
sub blockInput {
    my $self = shift;
    
    my $soapObj = $self->{soapObj};
  
    my $response = $soapObj->blockInput( Utilities::authentication($self),
                                         SOAP::Data->type('int')->name(action => 1) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, '') : 1;
}

#######################################################################
sub unBlockInput {
    my $self = shift;
    
    my $soapObj = $self->{soapObj};
  
    my $response = $soapObj->blockInput( Utilities::authentication($self),
                                         SOAP::Data->type('int')->name(action => 0) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, '') : 1;
}

#######################################################################
sub msgBox {
    my $self = shift;

    my $soapObj = $self->{soapObj};

    my $response = $soapObj->msgBox( Utilities::authentication($self),
                                     SOAP::Data->type('string')->name(message => $_[0]),
                                     SOAP::Data->type('int')   ->name(flags   => $_[1]),
                                     SOAP::Data->type('string')->name(title   => $_[2]));

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, $response->method->{result}) : 1;
}

#######################################################################
sub getFiles {
    my $self = shift;

    my $soapObj = $self->{soapObj};

    my $response = $soapObj->getFiles( Utilities::authentication($self),
                                       SOAP::Data->type('string')->name(server   => $self->{ftpServer}),
                                       SOAP::Data->type('string')->name(login    => $self->{ftpLogin}),
                                       SOAP::Data->type('string')->name(password => $self->{ftpPassword}),
                                       SOAP::Data->type('string')->name(srcPath  => $_[0]),
                                       SOAP::Data->type('string')->name(tgtPath  => $_[1]) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, $response->method->{resultText}) : 1;
}

#######################################################################
sub putFiles {
    my $self = shift;

    my $soapObj = $self->{soapObj};

    my $response = $soapObj->putFiles( Utilities::authentication($self),
                                       SOAP::Data->type('string')->name(server   => $self->{ftpServer}),
                                       SOAP::Data->type('string')->name(login    => $self->{ftpLogin}),
                                       SOAP::Data->type('string')->name(password => $self->{ftpPassword}),
                                       SOAP::Data->type('string')->name(srcPath  => $_[0]),
                                       SOAP::Data->type('string')->name(tgtPath  => $_[1]) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, $response->method->{resultText}) : 1;
}

#######################################################################
sub config {
    my $self = shift;

    my $soapObj = $self->{soapObj};

    my $response = $soapObj->config( Utilities::authentication($self),
                                     SOAP::Data->name(parameters => $_[0]),
                                     SOAP::Data->name(values     => $_[1]) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, $response->method->{parameters}, $response->method->{values}) : 1;

}


1;



#######################################################################
# Internal utility functions not accessible from outside
#######################################################################
package Utilities;

use SOAP::Lite;
use Digest::SHA1 qw( sha1_base64 );
use Time::HiRes qw( time );

#######################################################################
# Returns a SOAP::Header object containing authentication information
sub authentication {
    my $self = shift;
    
    my $password = $self->{password};
    my $myIP     = $self->{myIP};
    my $targetIP = $self->{targetIP};
    
    return if $password eq '';
    my $timeStamp = time;
    my $authToken = sha1_base64($password, $timeStamp, $targetIP, $myIP).'=';
    return SOAP::Header->name(timeStamp => $timeStamp),
           SOAP::Header->name(authToken => $authToken);
}
#######################################################################
