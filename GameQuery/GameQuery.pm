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
# - Test if data is captured correctly on a server with zero players.
# - During testing, one of the servers started returning weird stuff--why? I
#   noticed it because the response ID didn't match, but all the other
#   data was garbage, too.
# - Build in POD documentation
# - Package for CPAN
# - Improve error handling


use strict;

package GameQuery;

use IO::Socket;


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
    $args{rules}   = 1 if not defined $args{rules};
    $args{players} = 1 if not defined $args{players};
    $args{teams}   = 1 if not defined $args{teams};
    $args{queryID} ||= 'deadbeef';  # Query ID (server will tag response with same hex ID)
    
    my $socket = $self->{socket};
    
    my $rulesFlag   = $args{rules}   ? 'FF' : '00';
    my $playersFlag = $args{players} ? 'FF' : '00';
    my $teamsFlag   = $args{teams}   ? 'FF' : '00';
    
    my $query =
        'FEFD00'      .  # GameSpy Query header
        $args{queryID}.  # Query ID
        $rulesFlag    .  # Request RULES info ('00' means 'no', 'FF' means 'yes')
        $playersFlag  .  # Request PLAYER info ('00' means 'no', 'FF' means 'yes')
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
    
    $response =~ /^
                  \x00                                                   # Header
                  (....)                                                 # Query ID
                  ((?:[^\x00]+ \x00 [^\x00]* \x00)+)               \x00  # Rules
                  (..)((?:[^\x00]+\x00)+) \x00 ((?:[^\x00]*\x00)+) \x00  # Players
                  (.) ((?:[^\x00]+\x00)+) \x00 ((?:[^\x00]*\x00)+)       # Teams
                  $/sx
        or die "Response was misformatted or corrupted";
    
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
    
    $self->{playerHeadings} = \@playerHeadings;
    $self->{teamHeadings}   = \@teamHeadings;
    
    my (%rules, %players, %teams);
    my $cols;
    
    # Convert rule data into a hash
    while ($ruleData   =~ s/ ([^\x00]+) \x00 ([^\x00]*) \x00 //sx) {
        $rules{$1} = $2;
    }
    die "Response data appears to be misformatted or corrupted" if $ruleData;
    $self->{rules} = \%rules;
    
    # Convert player table into a hash of hashes; key is player name,
    # value is a hash of parameter/value pairs for that player
    shift @playerHeadings;             # We assume first column is player name
    $cols = scalar(@playerHeadings);   # Number of columns after player name

    while ($playerData =~ s/ ([^\x00]+) \x00 ( (?:[^\x00]* \x00){$cols} ) //sx) {
        my %row;
        @row{@playerHeadings} = split( /\x00/, $2 );
        $players{$1} = \%row;
        }
    die "Response data appears to be misformatted or corrupted" if $playerData;
    $self->{players} = \%players;
    
    # Convert team table into a hash of hashes; key is team name, value
    # is a hash of parameter/value pairs for that team
    shift @teamHeadings;              # We assume first column is team name
    $cols = scalar(@teamHeadings);    # Number of columns after team name
    while ($teamData =~ s/ ([^\x00]+) \x00 ( (?:[^\x00]* \x00){$cols} ) //sx) {
        my %row;
        @row{@teamHeadings} = split( /\x00/, $2 );
        $teams{$1} = \%row;
    }
    die "Response data appears to be misformatted or corrupted" if $teamData;
    $self->{teams} = \%teams;
    
    return;
}


#######################################################################
# accessor methods: returns server data obtained by last call to
# the query method
sub rules {
    my $self = shift;
    return %{$self->{rules}};
}

sub playerHeadings {
    my $self = shift;
    return @{$self->{playerHeadings}};
}

sub players {
    my $self = shift;
    return %{$self->{players}};
}

sub teamHeadings {
    my $self = shift;
    return @{$self->{teamHeadings}};
}

sub teams {
    my $self = shift;
    return %{$self->{teams}};
}
    
1;

