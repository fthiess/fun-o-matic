#!/usr/bin/perl -w
use strict;

use SOAP::Transport::HTTP;


$main::daemon = SOAP::Transport::HTTP::Daemon
  -> new (LocalPort => 8012)
  -> dispatch_to('TestObject')
  -> options({compress_threshold => 5000});

print "TestObject daemon now running.\n";

$main::daemon->handle;


package TestObject;

use SOAP::Lite;
use SOAP::Transport::HTTP;
use Data::Dumper;

sub test {
    print "Now executing test\n";
    
    my $envelope = pop;
    print "Envelope popped\n";
    print "Envelope:\n", Dumper($envelope);
    my $header = $envelope->headerof("//User-Agent")->value;
    print "Header retrieved\n";
    print "Header value: $header\n";
    return;
}




