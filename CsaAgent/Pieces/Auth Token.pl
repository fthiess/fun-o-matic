#!/usr/bin/perl -w
use strict;

use Digest::SHA1 qw(sha1_base64);


my $password = $ARGV[0];
print "The password is: $password\n";

qx/ipconfig/ =~ /IP Address.*: (\w+\.\w+\.\w+\.\w+)/;
my $ip = $1;
print "Local IP address is: $ip\n";

my $time = time;
print "The Unix-Epoch time is: $time\n";

my $token = sha1_base64($password, $time, $ip)."=";
print "The base64 SHA-1 hash is: $token\n";
