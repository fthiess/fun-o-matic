use strict;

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
  
  # WARNING: The following only works on Windows!
  #qx/ipconfig/ =~ /IP Address.*: (\w+\.\w+\.\w+\.\w+)/;  my $myIP = $1;
  
  # This should work on both Linux and Windows:
  my $myHostName = hostname();
  my $MyIP = inet_ntoa((gethostbyname($myHostName))[4]);
  
  my $soapObj = SOAP::Lite
    -> uri('http://cyberscapearena.com/CsaAgent')
    -> proxy("http://$targetIP:$csaPort",
             options => {compress_threshold => 5000}
             );
  
  my $self = bless {soapObj  => $soapObj,
                    password => $password,
                    myIP     => $myIP,
                   }, $class;
  
  return $self;
}


#######################################################################
sub version {
  my $self = shift;
  my $soapObj = $self->{soapObj};
  
  my $response = $soapObj->version(&Utilities::authentication);
  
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
    return if $password eq "";
    my $timeStamp = time;
    my $authToken = sha1_base64($password, $timeStamp, $targetIP, $myIP).'=';
    return SOAP::Header->name(timeStamp => $timeStamp),
           SOAP::Header->name(authToken => $authToken);
}
#######################################################################
