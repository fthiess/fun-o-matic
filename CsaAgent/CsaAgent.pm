#!/usr/local/ActivePerl-5.8/bin/perl -w
# $Header$

# Perl module to provide an object-oriented API to access CsaAgents
# running on remote PCs


use strict;
use Data::Dumper;

# Test code
my $obj = CsaAgentAPI->new('67.154.136.227', 8013, 'CHANGE_ME');

my ($success, $answer) = $obj->version1;
print "version1: Success=$success, Reply=", $answer->{csaVersion}, "\n";

($success, $answer) = $obj->version2;
print "version2: Success=$success, Reply=$answer\n";

#($success, $answer) = $obj->volume;
#print "volume: Success=$success, Reply=", $answer->{left}, "/", $answer->{right}, "\n";

($success, $answer) = $obj->authCheck1;
print "authCheck1: Success=", $success,
      ", epochTime=",  $answer->{epochTime},
      ", deltaTime=",  $answer->{deltaTime},
      ", authWindow=", $answer->{authWindow},
      ", agentIP=",    $answer->{agentIP},
      ", peerIP=",     $answer->{peerIP},
      "\n";

my ($s, $epochTime, $deltaTime, $authWindow, $agentIP, $peerIP) = $obj->authCheck2;
print "authCheck2: Success=", $s,
      ", epochTime=",  $epochTime,
      ", deltaTime=",  $deltaTime,
      ", authWindow=", $authWindow,
      ", agentIP=",    $agentIP,
      ", peerIP=",     $peerIP,
      "\n";


($success, $answer) = $obj->play('');
if ($success) {
    print "play succeeded!\n  List of sounds returned:\n";
    foreach my $sound ( @{$answer->{soundList}} ) {
                print "    $sound\n";
    }
}
else {
    print "play failed: $answer\n";
}



exit;



package CsaAgentAPI;

use SOAP::Lite;
use IO::Socket;
use Sys::Hostname;


#######################################################################
sub new {
  my $class    = shift;
  
  my $targetIP = shift;  # This MUST be a numeric IP address, since it's used in authentication
  my $csaPort  = shift;
  my $password = shift;

  
  # This should work on both Linux and Windows:
  my $myIP = inet_ntoa( (gethostbyname( hostname() ))[4] );
  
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
#######################################################################
#######################################################################
sub version1 {
    my $self = shift;
    
    my $soapObj = $self->{soapObj};

    my $response = $soapObj->version( Utilities::authentication($self) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, $response->method) : 1;
}

sub version2 {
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
    my ($self, $volume) = @_;
    
    my $soapObj = $self->{soapObj};
  
    my $response = $soapObj->volume( Utilities::authentication($self) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, $response->method) : 1;

}

#######################################################################
sub authCheck1 {
    my $self = shift;

    my $soapObj = $self->{soapObj};

    my $response = $soapObj->authCheck( Utilities::authentication($self) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, $response->method) : 1;

}

sub authCheck2 {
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
    my ($self, $sound) = @_;

    my $soapObj = $self->{soapObj};

    my $response = $soapObj->play( Utilities::authentication($self),
                                   SOAP::Data->type('string')->name(soundFile => $sound) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, $response->method) : 1;

}


#######################################################################
sub launch {
    my ($self, $sound) = @_;

    my $soapObj = $self->{soapObj};

    my $response = $soapObj->launch(
                        Utilities::authentication($self),
                        SOAP::Data->type('string')->name(application => $ARGV[1]),
                        SOAP::Data->type('string')->name(arguments   => $ARGV[2]),
                        SOAP::Data->type('string')->name(directory   => $ARGV[3])
                                   );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, $response->method) : 1;

}


1;



#######################################################################
# Internal utility functions not accessible from outside
#######################################################################
package Utilities;

use SOAP::Lite;
use Digest::SHA1 qw(sha1_base64);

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
