#!/usr/bin/perl -w
use strict;

use SOAP::Lite;
use SOAP::Transport::HTTP;

$main::daemon = SOAP::Transport::HTTP::Daemon
  -> new (LocalPort => 8012)
  -> dispatch_to('TestObject')
  -> options({compress_threshold => 5000});

print "TestObject daemon now running at ", $main::daemon->url,".\n";

$main::daemon->handle;


package TestObject;

use SOAP::Lite;
use SOAP::Transport::HTTP;
use base qw(SOAP::Server::Parameters);
use Data::Dumper;

sub test {  
    my $envelope = pop;

    #my $header = $envelope->headerof("//testHeader")->value;

    my $header = ${$envelope->header}{testHeader};
    print "Header value: $header\n";
    
    return SOAP::Header->name("returnHeader" => "whatever"),
           SOAP::Data->name("returnValue" => "wild, man!");
}




