package CsaAgentAPI;
use strict;

use SOAP::Lite;

my $password = 'CHANGE_ME';  # Default authentication password
my $csaPort  = 8013;                   # Default port csaAgent listens on

qx/ipconfig/ =~ /IP Address.*: (\w+\.\w+\.\w+\.\w+)/;  my $myIP = $1;

my $targetIP = shift;     # This really must be an IP address, since it's used for authentication
my $command  = $ARGV[0];

sub new {
  my $class = shift;
  my $self = bless {}, $class;
  
  my $soap = SOAP::Lite
    -> uri('http://cyberscapearena.com/CsaAgent')
    -> proxy("http://$targetIP:$csaPort",
             options => {compress_threshold => 5000}
             );
  
  return $self;
}

sub version {
  return $soap->version(&authentication);
}

1;

package Utilities;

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
