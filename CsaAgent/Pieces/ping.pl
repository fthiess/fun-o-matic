#!/usr/bin/perl -w
use strict;

use Net::Ping;

my $p = Net::Ping->new("udp");
print "$ARGV[0] is alive.\n" if $p->ping($ARGV[0]);
$p->close();
