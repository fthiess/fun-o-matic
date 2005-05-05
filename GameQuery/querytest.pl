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

$server->query( players => 0,
                teams => 1,
                rules => 0
                );

my %rules   = $server->rules;
my %players = $server->players;
my %teams   = $server->teams;


print '';
