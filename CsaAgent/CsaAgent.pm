#!/usr/local/ActivePerl-5.8/bin/perl -w
# $Header$

# Perl module to provide an object-oriented API to access CsaAgents
# running on remote PCs


use strict;

# Test code
my $obj = CsaAgentAPI->new('67.154.136.201', 8013, 'CHANGE_ME');

my ($result, $reply) = $obj->version;
print "Result=$result, Reply=$reply\n";

($result, $reply) = $obj->volume;
print "Result=$result, Reply=$reply\n";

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
  my $myHostName = hostname();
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
sub version {
    my $self = shift;
    
    my $soapObj  = $self->{soapObj};
    my $password = $self->{password};
    my $myIP     = $self->{myIP};
    my $targetIP = $self->{targetIP};
    
    my ($result, $reply);
  
    my $response = $soapObj->version( Utilities::authentication( $password, $myIP, $targetIP ) );

    if ($response->fault) {
        $result = 0; $reply = $response->faultstring;
        }
    else {
        $result = 1; $reply = $response->method->{csaVersion};
        }
    
    return $result, $reply;
}

#######################################################################
sub volume {
    my $self = shift;
    #my $volume = shift;
    
    my $soapObj  = $self->{soapObj};
    my $password = $self->{password};
    my $myIP     = $self->{myIP};
    my $targetIP = $self->{targetIP};
    
    my ($result, $reply);
  
    my $response = $soapObj->volume( Utilities::authentication( $password, $myIP, $targetIP ) );

    if ($response->fault) {
        $result = 0; $reply = $response->faultstring;
        }
    else {
        $result = 1; $reply = $response->method->{csaVersion};
        }
    
    return $result, $reply;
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
    my $password = shift;
    my $myIP     = shift;
    my $targetIP = shift;
    
    return if $password eq '';
    my $timeStamp = time;
    my $authToken = sha1_base64($password, $timeStamp, $targetIP, $myIP).'=';
    return SOAP::Header->name(timeStamp => $timeStamp),
           SOAP::Header->name(authToken => $authToken);
}
#######################################################################
