#!/usr/local/ActivePerl-5.8/bin/perl -w
# $Header$

# Perl module to provide an object-oriented API to access CsaAgents
# running on remote PCs


use strict;
use Data::Dumper;

# Test code
my $obj = CsaAgentAPI->new('67.154.136.227', 8013, 'CHANGE_ME');

my ($result, $reply) = $obj->version;
print "version: Result=$result, Reply=$reply\n";

#my @answer = $obj->volume;
#print "volume: Result=", shift @answer, ", Reply=", shift @answer, "\n";

my ($success, $answer) = $obj->authCheck;
print "authCheck: Success=", $success,
      ", epochTime=",  $answer->{epochTime},
      ", deltaTime=",  $answer->{deltaTime},
      ", authWindow=", $answer->{authWindow},
      ", agentIP=",    $answer->{agentIP},
      ", peerIP=",     $answer->{peerIP},
      "\n";

if ($obj->authCheck) {
  print "authCheck succeeded\n";
}
else {
  print "authCheck failed\n";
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
sub version {
    my $self = shift;
    
    my $soapObj  = $self->{soapObj};
    my $password = $self->{password};
    my $myIP     = $self->{myIP};
    my $targetIP = $self->{targetIP};

    #my $response = $soapObj->version( Utilities::authentication( $password, $myIP, $targetIP ) );
    my $response = $soapObj->version( Utilities::authentication( $self ) );

    if ($response->fault) {
        return 0, $response->faultstring;
        }
    else {
        return 1, $response->method->{csaVersion};
        }
    
    return;
}

#######################################################################
sub volume {
    my ($self, $volume) = @_;
    
    my $soapObj  = $self->{soapObj};
    my $password = $self->{password};
    my $myIP     = $self->{myIP};
    my $targetIP = $self->{targetIP};
  
    my $response = $soapObj->volume( Utilities::authentication( $password, $myIP, $targetIP ) );

    if ($response->fault) {
        return 0, $response->faultstring;
        }
    else {
        my ($left, $right) = @{$response->method}{ qw(left right) };
        return 1, $left, $right;
        }

}

#######################################################################
sub authCheck {
    my $self = shift;

    my $soapObj  = $self->{soapObj};
    my $password = $self->{password};
    my $myIP     = $self->{myIP};
    my $targetIP = $self->{targetIP};

    #my $response = $soapObj->authCheck( Utilities::authentication( $password, $myIP, $targetIP ) );
    my $response = $soapObj->authCheck( Utilities::authentication( $self ) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    else {
        return wantarray ? (1, $response->method) : 1;
        }
    
    return;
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
