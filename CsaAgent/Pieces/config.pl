#!/usr/bin/perl -w
use strict;

my (%config, $param, $value);

my $myDir = qx/cd/;
chop $myDir;

open CONFIG, $myDir."/csa.cfg";

while (<CONFIG>) {
    chomp;
    s/#.*//; s/^\s+//; s/\s+$//;  # clear whitespace & comments
    next unless length;
    ($param, $value) = split(/\s*=\s*/, $_, 2);
    $config{$param} = $value;
}

while (($param, $value) = each(%config)) {
    print "Param: $param set to value: $value\n";
}

