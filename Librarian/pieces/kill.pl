#!/usr/local/ActivePerl-5.8/bin/perl

# Quickie program to demonstrate sending a
# "kill process" command to CSA running on a gamestation

use strict;
use LWP::UserAgent;
use URI::Escape;

my $csaPort = 8012;

# Parameters that should be set by caller
my $csaIP = '67.154.136.201';
my $procID = '123';



my $ua = LWP::UserAgent->new;
$ua->agent("Send Command/0.1 ");

my $url = "http://".$csaIP.":".$csaPort;
$url .= "/kill?proclist=".$procID;
my $req = HTTP::Request->new(GET => $url);

print "Sending $url\n";

my $res = $ua->request($req);

print uri_unescape($res->content());
