#!/usr/bin/perl -w
use strict;

use lib qw(.);

use CsaAgent;

my (@names, @stations);

foreach my $machine (201..227) {
    push @names, 'Cyber-'.substr($machine, 1);
    push @stations, CsaAgent->new("67.154.136.$machine", 8013, 'CHANGE_ME');
}

print "\n\nIdle Time reported by each machine:\n";
foreach my $machine (0..26) {
    next if $machine == 4;   # Because I somehow missed installing CsaAgent there
    (my $success, my $idleTime, my $sinceStart) = $stations[$machine]->idle;
    next if not $success;
    print $names[$machine], " ", $idleTime, "\n";
}
