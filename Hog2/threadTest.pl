#!/usr/bin/perl -w
use strict;

# Does a multi-threaded "authCheck" on each game station and prints
# each station's self-reported IP address.  As each thread gets a
# SOAP response it asynchronously prints it's result so you can
# see when each thread is completing.


use threads;
use lib qw(.);
use CsaAgent;

my (@agents, @myThreads);

$|=1;  # So we don't get confused about thread performance by buffering

# Setup API objects for all workstations
foreach my $i (1..27) {
    my $station = sprintf "cyber-%02d", $i;
    push @agents, CsaAgent->new($station, 8013, 'CHANGE_ME');
}

# Now start all the threads running
print "Starting threads: ";
foreach my $stn (0..@agents-1) {
    push @myThreads, threads->new(\&getIP, $stn);
    print "($stn) ";
}
print "\nAll threads started\--now we're going to join themn\n";

# Join the threads; we'll block at each one we try to join until it's
# finished
foreach my $thr (threads->list) {
    next if not $thr->tid;
    my $result = $thr->join;
    print "[$result]";
}


print "\nAll threads finished being joined\n";
exit;

# This is where the work of each thread is done
sub getIP {
    my @result = $agents[shift]->authCheck;
    print $result[4], "\n"; # This way we asynchronously print as threads finish
    return $result[4];
}
