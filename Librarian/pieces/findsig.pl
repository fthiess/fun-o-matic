#!/usr/local/ActivePerl-5.8/bin/perl

# Quickie program to demonstrate sending commands
# to CSA running on a gamestation to find the
# process ID (if any) of a "signature" process

use strict;
use LWP::UserAgent;

my $csaPort = 8012;

# Parameters that should be set by caller
my $csaIP = '67.154.136.202';
my $sigProcRegex = '.*bf1942\.exe';
#my $sigProcRegex = '.*Zero Hour\\\\game.dat';

my $process;

my $ua = LWP::UserAgent->new;
$ua->agent("Send Command/0.1 ");

my $url = "http://".$csaIP.":".$csaPort;
$url .= "/ps";
my $req = HTTP::Request->new(GET => $url);

print "Sending $url\n";

my $res = $ua->request($req);

$res->content() =~
   m{^\<tr\>\<td\>([0-9]*)\</td\>\<td\>($sigProcRegex)\</td\>}mi;
my $procID = $1;
my $procPath = $2;

if ($1) {print "Signature Process found: $procID\n";}
   else {print "No signature Process running.\n";}


