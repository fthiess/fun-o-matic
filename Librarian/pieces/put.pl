#!/usr/local/ActivePerl-5.8/bin/perl

# Quickie program to demonstrate sending a
# "put file" command to CSA running on a gamestation

use strict;
use LWP::UserAgent;

my $csaPort = 8012;

# Parameters that should be set by caller
my $csaIP = '67.154.136.222';
my $ftpAccess = 'csa:CHANGE_ME@67.154.136.143';
my $sourceDir = 'test';
my $destDir = 'C:';

my $ua = LWP::UserAgent->new;
$ua->agent("Send Command/0.1 ");

my $url = "http://".$csaIP.":".$csaPort;
$url .= "/putfiles?ftpserver=$ftpAccess".
        "&sourcepath=".$sourceDir.
        "&targetpath=".$destDir;

my $req = HTTP::Request->new(GET => $url);
print "Sending $url\n";
my $res = $ua->request($req);
print $res->content();
