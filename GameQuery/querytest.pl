#!/usr/bin/perl -w
use strict;

# Test GameQuery.pm

# Server is specified by an IP address or hostname followed by the server's
# GameSpy port number, with the two separated by a ":"
# Default GameSpy internet port numbers:
#   BF1942:  23000
#   BFV:     
#   BF2:     29900
#my $server = 'bf.cyberscapearena.net:23000';
# List of BF2 servers to test against: http://bfcentral.ca/serverstatus


use lib qw(.);
use GameQuery; 

my $addr = shift @ARGV;

my $server = GameQuery->new( server => $addr );

$server->query(
                #players => 1,
                #teams => 1,
                #rules => 1
                );

my %rules          = $server->rules;
my @playerHeadings = $server->playerHeadings;
my %players        = $server->players;
my @teamHeadings   = $server->teamHeadings;
my %teams          = $server->teams;


print "STATUS INFORMATION FOR SERVER $addr\n\n";

print "SERVER INFORMATION / RULES:\n\n";
foreach my $rule (sort keys %rules) {
    printf "%20s ==> %-s\n", $rule, $rules{$rule};
}


print "\nPLAYER INFORMATION:\n\n";
if (scalar %players) {
    print "Player ", (map $_.' ', @playerHeadings), "\n";
    foreach my $player (sort keys %players) {
        print $player, ' ';
        foreach my $column (@playerHeadings) {
            print $players{$player}->{$column}, ' ';
        }
        print "\n";
    }
}
else {
    print "No players on server\n";
}


print "\nTEAM INFORMATION:\n\n";
if (scalar %teams) {
    print "Team ", (map $_.' ', @teamHeadings), "\n";
    foreach my $team (sort keys %teams) {
        print $team, ' ';
        foreach my $column (@teamHeadings) {
            print $teams{$team}->{$column}, ' ';
        }
        print "\n";
    }
}
else {
    print "No teams on server\n";
}
