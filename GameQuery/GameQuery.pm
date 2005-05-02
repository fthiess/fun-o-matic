#!/usr/bin/perl -w
# $Header$

# GameQuery: Tools for remotely querying a game server running a game supporting
# the "new" GameSpy protocol and returning its current status.


# ***** BEGIN LICENSE BLOCK *****
# Version: MPL 1.1/GPL 2.0/LGPL 2.1
#
# The contents of this file are subject to the Mozilla Public License Version
# 1.1 (the "License"); you may not use this file except in compliance with
# the License. You may obtain a copy of the License at
# http://www.mozilla.org/MPL/
#
# Software distributed under the License is distributed on an "AS IS" basis,
# WITHOUT WARRANTY OF ANY KIND, either express or implied. See the License
# for the specific language governing rights and limitations under the
# License.
#
# The Original Code is GameQuery.
#
# The Initial Developer of the Original Code is
# Cyberscape Enterprises, Inc.
# Portions created by the Initial Developer are Copyright (C) 2005
# the Initial Developer. All Rights Reserved.
#
# Contributor(s):
#   Forrest Thiessen (thiessen@cyberscapearena.com)
#
# Alternatively, the contents of this file may be used under the terms of
# either the GNU General Public License Version 2 or later (the "GPL"), or
# the GNU Lesser General Public License Version 2.1 or later (the "LGPL"),
# in which case the provisions of the GPL or the LGPL are applicable instead
# of those above. If you wish to allow use of your version of this file only
# under the terms of either the GPL or the LGPL, and not to allow others to
# use your version of this file under the terms of the MPL, indicate your
# decision by deleting the provisions above and replace them with the notice
# and other provisions required by the GPL or the LGPL. If you do not delete
# the provisions above, a recipient may use your version of this file under
# the terms of any one of the MPL, the GPL or the LGPL.
#
# ***** END LICENSE BLOCK *****


# To-do:
# - If we get a failure on sending, receiving, or timeout, we should
#   report that the server is down or restarting, not just die.
# - See if we can modify the parsing regex so it can accomodate any combination
#   of requested response sections.
# - Find out of BF1942 can respond to "new" GameSpy protocol; if not, see
#   about building-in ability to use the "old" protocol.
# - Test with BFV servers.
# - Turn this into an object-oriented module.
# - Test if data is captured correctly on a server with zero players.
# - During testing, one of the servers started returning weird stuff--why? I
#   noticed it because the response ID didn't match, but all the other
#   data was garbage, too.
# - Use qr// to compile regexes?
# - Map?
# - Are we using the right data structure for the player and team tables?
#   Would straight arrays be better?
# - Can't add ^$ to parse regex; what else is in the packet?

# Methods:
# - new(server=>'IP:port', timeout=>'seconds')
#      Creates GameQuery object bound to particular server
# - query([wantRules], [wantPlayers], [wantTeams] [,timeout] [,queryID])
#      

use strict;

package GameQuery;

use IO::Socket;

# Server is specified by an IP address or hostname followed by the server's
# GameSpy port number, with the two separated by a ":"
# Default GameSpy internet port numbers:
#   BF1942:  23000
#   BFV:     
#   BF2:     29900
#my $server = 'bf.cyberscapearena.net:23000';
# List of BF2 servers to test against: http://bfcentral.ca/serverstatus

#######################################################################
# new method: creates new query object bound to a server.
sub new {
    my $class = shift;
    
    my %args = @_;
    $args{timeout} ||= 5;   # Default timeout is 5 seconds
    
    
    my $socket = IO::Socket::INET
                    ->new( PeerAddr => $args{server},
                           Proto    => 'udp',
                           ) or die "Couldn't open socket: $@";
                    
    my $self = bless {socket  => $socket,
                      timeout => $args{timeout},
                      }, $class;
  
    return $self;
}

#######################################################################
# query method: queries server for status, saves results into
# instance variables
sub query {
    my $self = shift;
    
    my %args = @_;
    
    # Set up default values for parameters
    $args{rules}   ||= 1;
    $args{players} ||= 1;
    $args{teams}   ||= 1;
    $args{queryID} ||= 'deadbeef';  # Query ID (server will tag response with same hex ID)
    
    my $socket = $self->{socket};
    
    my $rulesFlag   = $args{rules}   ? 'FF' : '00';
    my $playersFlag = $args{players} ? 'FF' : '00';
    my $teamsFlag   = $args{teams}   ? 'FF' : '00';
    
    my $query =
        'FEFD00'.        # GameSpy Query header
        $args{queryID}.  # Query ID
        $rulesFlag.      # Request RULES info ('00' means 'no', 'FF' means 'yes')
        $playersFlag.    # Request PLAYER info ('00' means 'no', 'FF' means 'yes')
        $teamsFlag;      # Request TEAM info ('00' means 'no', 'FF' means 'yes')
    
    $self->{socket}
         ->send( pack('H*', $query) )
            or die "Couldn't send request: $!";
    
    #######################################################################
    # Receive response
    my $timed_out;
    $SIG{ALRM} = sub { $timed_out = 1 };
    
    alarm $self->{timeout};
    $socket->recv( my $response, 8*1024 ) or die "Error receiving response: $!";
    alarm 0;
    
    die "Timed out waiting for response\n" if $timed_out;
    
    #######################################################################
    # Parse the response from server
    
    # "New" GameSpy Protocol Response Format:
    # Results header: x00 followed by a 4-byte ID that matches the ID sent in
    #    the query that requested this response.
    # One or more of three possible sections (Server Info, Player Table, and Team
    #    Table, in that order) follows, with x00 between each section and the next,
    #    but *not* after the final section.
    # Server Info: key/value pairs, with x00 after each key and each value,
    #    including the final one.
    # Player Table: 2-byte binary player count (LSB first), followed by a row of
    #    column headings, followed by one row of fields of data per player, with
    #    x00 after each heading or field, including the final one.  Note that
    #    headings, rows, and fields all run together, with only a single x00
    #    after each item. You can figure out the number of columns by dividing
    #    the number of fields by the row count plus 1, or by knowing the correct
    #    number for a given game in advance.
    # Team Table: 1-byte binary team count, followed by a table with a row of
    #    headers followed by one row of data per team, using the same
    #    structure as the player table.
    # NOTE: The protocol allows "null" values for some parameters; if a
    #    parameter has a null value, then there are no bytes in the message for
    #    its value--but the empty space is still followed by the regular x00.
    
    $response =~ /^
                  \x00                                                   # Header
                  (....)                                                 # Query ID
                  ((?:[^\x00]+ \x00 [^\x00]* \x00)+)               \x00  # Rules
                  (..)((?:[^\x00]+\x00)+) \x00 ((?:[^\x00]*\x00)+) \x00  # Players
                  (.) ((?:[^\x00]+\x00)+) \x00 ((?:[^\x00]*\x00)+)       # Teams
                  $/sx
        or die "Improperly formatted response";
    
    my $responseID = unpack('H*', $1);
    die "Response ID ($responseID) doesn't match query ID"
        if $responseID ne lc($args{queryID});
    
    my $ruleData       = $2;
    my $playerCount    = unpack('n', $3);   # Convert 2-byte binary to a scalar
    my @playerHeadings = split( /\x00/, $4);
    my $playerData     = $5;
    my $teamCount      = unpack('C', $6);   # Convert 1-byte binary to a scalar
    my @teamHeadings   = split( /\x00/, $7);
    my $teamData       = $8;
    
    my (%rules, %players, %teams);
    my $cols;
    
    # Convert rule data into a hash
    while ($ruleData   =~ s/ ([^\x00]+) \x00 ([^\x00]*) \x00 //sx) {
        $rules{$1} = $2;
    }
    die "Response data appears to be misformatted or corrupted" if $ruleData;
    
    # Convert player table into a hash of hashes; key is player name (we
    # assume first column are player names), value is a hash of parameter/value
    # pairs for that player
    $cols = scalar(@playerHeadings) - 1;
    #while ($playerData =~ s/ ([^\x00]+) \x00 ( (?:[^\x00]* \x00){$cols} ) //sx) {
    #    $players{$1} = [split( /\x00/, $2 )];
    #}
    while ($playerData =~ s/ ([^\x00]+) \x00 ( (?:[^\x00]* \x00){$cols} ) //sx) {
        my %data = map split( /\x00/, $2 );
        $players{$1} = [split( /\x00/, $2 )];
    }
    die "Response data appears to be misformatted or corrupted" if $playerData;
    
    # Convert team table into a hash of arrays; key is team name, value
    # is array of team data (we assume first column are team names)
    $cols = scalar(@teamHeadings) - 1;
    while ($teamData =~ s/ ([^\x00]+) \x00 ( (?:[^\x00]* \x00){$cols} ) //sx) {
        $teams{$1} = [split( /\x00/, $2 )];
    }
    die "Response data appears to be misformatted or corrupted" if $teamData;
    
    # At this point we've loaded everything in the response packet into easy-to-use
    # data structures.
    
    return (\%rules, \%players, \%teams);
}


#######################################################################
# accessor methods: returns server data obtained by last call to
# the query method
sub rules {
    my $self = shift;
    return $self->{rules};
}

sub players {
    my $self = shift;
    return $self->{players};
}

sub teams {
    my $self = shift;
    return $self->{teams};
}
    
1;

