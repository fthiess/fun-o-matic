#!/usr/local/ActivePerl-5.8/bin/perl -w
# $Header$

# This program justs sends a "version" command to CsaAgent on the local machine
# Its purpose is to force CsaAgent to unblock when it is being uninstalled
# FJT 4 May 2004


use SOAP::Lite;
use Digest::SHA1 qw(sha1_base64);

my $password = 'CHANGE_ME';  # Default authentication password
my $csaPort  = 8013;                   # Default port csaAgent listens on

# Note that we can't just use 127.0.0.1 because it will fail authentication
qx/ipconfig/ =~ /IP Address.*: (\w+\.\w+\.\w+\.\w+)/;  $myIP = $1;
my $targetIP = $myIP;


my $response;


my $soap = SOAP::Lite
    -> uri('http://cyberscapearena.com/CsaAgent')
    -> proxy("http://$targetIP:$csaPort",
             options => {compress_threshold => 5000}
             );

# Test version function

print "*** Starting test of $command\n";

$response = $soap->version(&authentication);

if ($response->fault) {
    print "$command failed: ", $response->faultstring, "\n";
}
else {
    print "Response: ", $response->method->{csaVersion}, "\n";
}

print "*** Test of $command finished\n";


exit;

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



