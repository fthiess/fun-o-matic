#!/usr/bin/perl -w
use strict;

use IO::Socket::INET;
use Data::Dumper;

my $ip   = shift @ARGV;
my $port = shift @ARGV;


my $socket = IO::Socket::INET->new(PeerHost => $ip,
                                   PeerPort => $port,
                                   Proto    => 'udp',
                                   )
                        or die "Error opening socket: $@\n";

my $gameSpyHeader = 'fefd00';
my $queryID       = 'deadbeef';  # This can be anything--just used to match responses to queries
my $serverQuery   = '00';        # Set to 'ff' if you want a list of server info and rules, 0 otherwise
my $playerQuery   = 'ff';        # Set to 'ff' if you want a list of players and stats, 0 otherwise
my $teamQuery     = '00';        # Set to 'ff' if you want a list of team stats, 0 otherwise

my $queryCmd = $gameSpyHeader . $queryID . $serverQuery . $playerQuery . $teamQuery;

$socket->send( pack('H*', $queryCmd) )
    or print "Error sending query command: $!\n";
print "Query sent\n";
my $buffer;
my $result;

#$socket->recv($buffer, 8192);

eval {
   local $SIG{ALRM} = sub { die "timeout\n" };
   print "In Eval/Receive cycle\n";
   alarm 5;       # Set timeout period when waiting to receive response packet
   $result = $socket->recv($buffer, 8192);
   alarm 0;
};
if ($@) {
   die $@ unless $@ eq "timeout\n";
   die "Timed out waiting for response packet";
}


$result = unpack ("H*", $buffer);
print Dumper($result);

# Response is 0-queryID-0-(Binary # of players)
# 'player_'-0
# 'score_'-0
# 'deaths_'-0
# 'ping_'-0
# 'team_'-0
# 'kills_'-0-0
# Then, for each player:
# (ASCII name)-0
# (ASCII score)-0
# (ASCII deaths)-0
# (ASCII ping)-0
# (ASCII team)-0
# (ASCII kills)-0

die "Incorrect reply header" if substr($buffer, 0, 5) ne pack('H*', '00'.$queryID);

my $players = ord( substr($buffer, 6, 1) );
print "$players players online\n";

$socket->shutdown(2);
