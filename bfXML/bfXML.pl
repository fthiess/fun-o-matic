#!/usr/bin/perl -w

# Program to parse BF1942 and BFV XML log file; only works with BF1942 v1.6
# FJT, February 2004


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
# The Original Code is bfXML.
#
# The Initial Developer of the Original Code is
# Cyberscape Enterprises, Inc.
# Portions created by the Initial Developer are Copyright (C) 2004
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


# There are three parts to this program:
# Part 1: The main program, which just sets up some global data structures
#         and calls XML::Parser.
# Part 2: Handlers for SAX events. These are called by XML::Parser::PerlSAX.
# Part 3: Handlers for specific XML events, called by the SAX handlers.
# Part 4: Handlers for in-game events.  These events are all different
#         variations of bf:event that are caught in Part 2, and are all
#         called by the end_element handler in Part 2 when a bf:event
#         tag is closed.


# Note on player ID numbers: There are three different ID numbers used
# for players:
#  pid:  Player ID number assigned by BF1942 engine during gameplay.
#        For humans, pids start at 0 and go up, for robots they
#        start at 255 and come down.  The same player can be referred
#        to by more than one pid during a round if they disconnect
#        and reconnect.
# upid:  "Unique" player ID assigned by parser to track a specific
#        player across disconnects/reconnects during one round.  While
#        a player is connected, his pid can be mapped to his upid
#        by looking it up in the pid2upid hash.  Note that bots don't
#        have a upid, but in structures that record information on all
#        players, each bot's pid is used as their upid.
# ppid:  "Permanent" player ID used in the bfXML database to refer
#        to refer to data linked with a specific player name across
#        multiple rounds.


# Development Notes:
#
# To Be Done:
# - Handle banned players and banned names, as well as Cyber-XX names; we
#   want to see them listed in round results, but not saved as independent players
# - Command-line parameters
# - Less than minTime handled correctly? We won't get ref to non-existent players?
# - Read settings from a config file (Config::Properties ?)
# - Log file
# - Monitor a folder for new completed log files
# - Check out what units are for range calculation; do they vary
#   depending on map scale?
# - What happens when zlib errors out? Any graceful way to catch it?
# - Objectives and ObjectiveTKs are not tracked, nor are they stored in the
#   database; should they be, to save work later when DICE implements them?
# - More general system for handling radio message encodings
# - Need to make handling of player/bot upid more consistent; consider getting
#   rid of %team and %bot and storing bot data in %players.

# Long Term:
# - Handicaping: make kills/deaths of better players worth more
# - Record favorite weapons, favorite kits, favorite vehicles
# - Track heals and repairs
# - Consider doing something with team size data; maybe a bonus for
#   being on an undersized team?
# - Database locking so that multiple instances of bfXML running on
#   different servers can update the same stats database

# Design Decisions:
# - Log files must have their original names to be loaded in the database;
#   otherwise we don't know how to date them properly.
# - Players are assumed to be telling the truth about their names;
#   whatever name they are playing under is assumed to be who they are.
#   So, if they change names in the middle of the game, it is assumed
#   the original player left and a new one took his place.  Same with
#   keyhashes--the player is assumed to be whoever is identified with
#   the name they are using, regardless of what their keyhash is.
# - Player skill is computed using a formula that can always be recomputed
#   from the game data we save, so no reference ever needs to be made back
#   to the original log files after they are parsed and stored.
# - Precomputed overall stats are stored in the database for performance
#   reasons, but they could in principle be found by lots of DB queries.

#######################################################################
#######################################################################
# PART 1: Main Program
#######################################################################
#######################################################################
use strict;

use XML::Parser::PerlSAX;
use Compress::Zlib;
use DBI qw(:sql_types);
use Time::Local;
use Getopt::Long;
use Time::HiRes qw(gettimeofday tv_interval);

my $zlibBuffer;

my $startProgram = [gettimeofday];

# Variables to track parse state
my @elementStack = ('TOPLEVEL');

my ($engine, $namespace);
my $logBaseTime;
my $currentTime;
my $currentName;
my $currentType;
my $currentChars;
my $previousChars;
my $currentEvent;
my $currentTeam;
my $chatLog = '';

my %settings;
my %parameters;

my ($newPlayerID, $newPlayerName, $newPlayerTeam);
my (@players, %pid2upid);

my %bots;
my @botsOnTeam   = (0,0,0);
my @humansOnTeam = (0,0,0);
my %spawnTime;
my %team;

my %partialKillData;
my @killData;


# Dispatch table for end of event tag
my %dispatchEvent = (roundInit        => \&bfHandler::eventRoundInit,
                     createPlayer     => \&bfHandler::eventCreatePlayer,
                     playerKeyHash    => \&bfHandler::eventPlayerKeyHash,
                     spawnEvent       => \&bfHandler::eventSpawnEvent,
                     reSpawnEvent     => \&bfHandler::eventReSpawnEvent,
                     pickupKit        => \&bfHandler::eventPickupKit,
                     enterVehicle     => \&bfHandler::eventEnterVehicle,
                     exitVehicle      => \&bfHandler::eventExitVehicle,
                     destroyVehicle   => \&bfHandler::eventDestroyVehicle,
                     scoreEvent       => \&bfHandler::eventScoreEvent,
                     setTeam          => \&bfHandler::eventSetTeam,
                     changePlayerName => \&bfHandler::eventChangePlayerName,
                     destroyPlayer    => \&bfHandler::eventDestroyPlayer,
                     disconnectPlayer => \&bfHandler::eventDisconnectPlayer,
                     beginMedPack     => \&bfHandler::eventBeginMedPack,
                     endMedPack       => \&bfHandler::eventEndMedPack,
                     chat             => \&bfHandler::eventChat,
                     radioMessage     => \&bfHandler::eventRadioMessage,
                     restartMap       => \&bfHandler::eventRestartMap,
                     beginRepair      => \&bfHandler::eventBeginRepair,
                     endRepair        => \&bfHandler::eventEndRepair,
                    );

# Radio messages; BF1942 and BFV have completely different codings, but theoretically
# mods can have their own encodings, too--so, we need a more general system than
# what's used here.
my %radioMsg1942 = ( 1 => 'Roger',
                     2 => 'Negative',
                     8 => 'Requesting transport',
                     9 => 'Requesting reinforcements',
                    10 => 'Requesting anti-armor',
                    11 => 'Requesting air defense',
                    12 => 'Requesting close air support',
                    13 => 'Requesting artillery spotter',
                    14 => 'Requesting engineer',
                    15 => 'Armor spotted',
                    16 => 'Infantry spotted',
                    17 => 'Helo spotted',
                    18 => 'Ship spotted',
                    19 => 'Submarine spotted',
                    20 => 'Aircraft spotted',
                    21 => 'Mines spotted',
                    22 => '(Location 1)',
                    23 => '(Location 2)',
                    24 => '(Location 3)',
                    25 => '(Location 4)',  # Is this real?  Saw it in a log
                    26 => '(Location 5)',
                    27 => '(Location 6)',
                    28 => '(Location 7)',
                    29 => 'Defending',
                    30 => 'Attacking',
                    31 => 'Roger',
                    32 => 'Negative',
                    36 => 'Wait',
                    37 => 'Fire',
                    38 => 'Hold your fire',
                    39 => 'Take cover',
                    40 => 'Need a medic', # BF Only
                    54 => 'Need a medic', # DC Only
                    41 => 'Take cover',   # BF Only
                    52 => 'Reloading',    # DC Only
                    42 => 'Bail out',
                    43 => 'Cover me',
                    44 => 'Hold your position',
                    45 => 'Area secured',
                    46 => 'Fall back',
                    47 => 'Stick together',
                    48 => 'Follow me',
                    49 => 'Go go go!',
                    # The following are not regular F-Key messages
                    59 => 'Spotter calling for artillery',
                    51 => 'UNKNOWN RADIO MESSAGE #51',
                   );

my %radioMsgBFV =  (  1  => 'Roger',
                      2  => 'Negative',
                      3  => 'Thank You',
                      4  => 'Sorry',
                      8  => 'Requesting pickup',
                      9  => 'Requesting reinforcements',
                     14  => 'Requesting armor support',
                     15  => 'Requesting airstrike',
                     16  => 'Requesting river support',
                     17  => 'Requesting helicopter support',
                     11  => 'Cease fire',
                     12  => 'Requesting airlift',
                     13  => 'Artillery requesting target',
                     21  => 'Helicopter spotted',
                     22  => 'Airplane spotted',
                     23  => 'Infantry spotted',
                     24  => 'Scout spotted',
                     25  => 'Armor spotted',
                     26  => 'Artillery spotted',
                     27  => 'Ship spotted',
                     36  => '(Location 1) cleared',
                     37  => '(Location 2) cleared',
                     38  => '(Location 3) cleared',
                     39  => '(Location 4) cleared',
                     40  => '(Location 5) cleared',
                     41  => '(Location 6) cleared',
                     43  => 'Attack (Location 1)',
                     44  => 'Attack (Location 2)',
                     45  => 'Attack (Location 3)',
                     46  => 'Attack (Location 4)',
                     47  => 'Attack (Location 5)',
                     48  => 'Attack (Location 6)',
                     50  => 'Defend (Location 1)',
                     51  => 'Defend (Location 2)',
                     52  => 'Defend (Location 3)',
                     53  => 'Defend (Location 4)',
                     54  => 'Defend (Location 5)',
                     55  => 'Defend (Location 6)',
                     57  => 'Attack (Location 1)!',
                     58  => 'Attack (Location 2)!',
                     59  => 'Attack (Location 3)!',
                     60  => 'Attack (Location 4)!',
                     61  => 'Attack (Location 5)!',
                     62  => 'Attack (Location 6)!',
                     64  => 'Defend (Location 1)!',
                     65  => 'Defend (Location 2)!',
                     66  => 'Defend (Location 3)!',
                     67  => 'Defend (Location 4)!',
                     68  => 'Defend (Location 5)!',
                     69  => 'Defend (Location 6)!',
                     71  => 'Roger',
                     72  => 'Negative',
                     75  => 'Attack (Location 1)',
                     76  => 'Attack (Location 2)',
                     77  => 'Attack (Location 3)',
                     78  => 'Attack (Location 4)',
                     79  => 'Attack (Location 5)',
                     80  => 'Attack (Location 6)',
                     97  => 'Defend (Location 1)',
                     98  => 'Defend (Location 2)',
                     99  => 'Defend (Location 3)',
                    100  => 'Defend (Location 4)',
                    101  => 'Defend (Location 5)',
                    102  => 'Defend (Location 6)',
                     94  => 'Taunt',
                     82  => 'Wait!',
                     83  => 'Fire!',
                     84  => 'Hold Fire!',
                     85  => 'Take Cover!',
                     86  => 'Bail out!',
                     87  => 'Cover Me!',
                     88  => 'Hold!',
                     89  => 'Go for Flag!',
                     90  => 'Retreat!',
                     91  => 'Gather!',
                     92  => 'Follow me!',
                     93  => 'Go!',
                   );

# These are the key hashes of PCs that are to be treated specially
my %localKeys = (
                 # Cyberscape BF1942 key hashes
                 '6e0b633ab8040bf78465d13bc0e5f362' =>  1,
                 'ba60c4c87c34a4dadebce24a22ad1da9' =>  2,
                 '803965d8445324a0690cf701aa10a190' =>  3,
                 '1f48bdbcacfdf4a10ba3bd3d9bba0205' =>  4,
                 '91723bcd8ddf4b5517ca93c1b7fe5fa6' =>  5,
                 'd31c34bbd81345bde9ea1023c3bb84dd' =>  6,
                 'dd86ec98f0c9863499b2376d8d437477' =>  7,
                 '75c79529dd326d29ecd61f6fb3197725' =>  8,
                 '9c8a6cff5481226eede08811e01a02eb' =>  9,
                 '2c5fb6ec9ceeaad974ea3c3aa130c8c0' => 10,
                 '3cfd9072cef32cf91bb85d0f4ae9342d' => 11,
                 'e301b2148ab72ac944e2832e7b20765e' => 12,
                 '46a86d7bf5b1085a3e3dee462817526f' => 13,
                 '5bcf220cdecab819d381bd996c82793f' => 14,
                 '33dc9696baf246e03653206a773f2161' => 15,
                 'a42d3d70e5a062f20b90c2a5de257a3d' => 16,
                 '9c2ac29fbc5d256fd8bf97b7c19bb484' => 17,
                 '0fe64237eb9f78859c8e94be5109ce0c' => 18,
                 'b326998babf5a7abcc720cfc0060d702' => 19,
                 'd3610e89108001cb2f9084d1bb150af2' => 20,
                 '121af1e6bca038e6d40d5e599ea6c53a' => 21,
                 'c4cee1c151c830e700d0ce6c6d1de15a' => 22,
                 'c728f5db7b5ec1f6d33b27a86cf42326' => 23,
                 'ada361e66a964486d5f8476d96de0c15' => 24,
                 'da92e5de144a663c18e82d559e6722f0' => 25,
                 'd4f73f8909a5062bce4f760c74c9d743' => 26,
                 '0c1f7f7fce7716b481870b5986ef6968' => 27,
                 
                 # Cyberscape BFV key hashes
                 
                 );

my $safeTime = 10;  # Kills count as SKs if victim spawned within this many seconds

# Parameters used to translate game events into skill
my $minTime =     3.0;  # Minumum number of minutes a player must be alive to earn skill points
my $hk      =     1.0;  # Human kill points
my $bk      =     0.2;  # Bot kill points
my $sk      =    -0.2;  # Spawn kill points
my $tk      =    -2.0;  # Team kill points
my $fa      =     2.0;  # Flag attack points
my $fc      =    10.0;  # Flag capture (CTF) points
my $fd      =     1.0;  # Flag defense points (BFV)
my $dc      =     0.2;  # Cost of each death, in points
my $lb      =     1.1;  # Local bonus multiplier for players with key hashes in localKeys
my $mf      =  1000.0;  # Generic multipler to make points have a nice value

# Database parameters
my $dbServer = 'louie.cyberscapearena.net';
my $db       = 'bfXML';
my $dbUser   = 'bfXML';
my $dbPass   = 'CHANGE_ME';

# Skill decay parameters: as rounds age, the skill they add to players' cumulative
# skill is multiplied by decayMultiplier every time decayPeriod days pass; after
# decayLimit days, the skill from individual rounds no longer count toward
# cumulative skill.
my $decayPeriod     = 30.0;  # Days
my $decayMultiplier =  0.5;
my $decayLimit      = 90.0;  # Days

# See what command we're supposed to execute, and do it.  bfXML commands:
#   bfXML parse    parse log files and print the results
#   bfXML store    parse log files and store the results into a database
#   bfXML monitor  parse log files, store them into a database, and watch
#                  for new ones--which will be parsed and stored in their turn.
# The parse and store commands may be followed by one or more log files or
# directories of log files; monitor must be followed by the base directories
# of one or more BF1942/BFV servers running on the local machine, all of whose
# mod/log directories will be monitored.

my $command = shift @ARGV;
my $logFile = shift @ARGV;

parse($logFile);

exit;

#######################################################################
# Top-level parser: this subroutine reads a single log file and parses
# it.
#######################################################################
sub parse {
    # Initialize the parser; this sets up PerlSAX to use the
    # subroutines in the package bfHandler as XML event handlers
    my $parser = XML::Parser::PerlSAX->new( Handler => bfHandler->new );
    
    die "Log file \'$logFile\' is (more or less) empty.\n"
        if (stat $logFile)[7] < 2500;
    
    die "Log file can't be read: $logFile" if not -r $logFile;
    if ( $logFile =~ /ev_(\d+)-(\d{4})(\d{2})(\d{2})_(\d{2})(\d{2})\.(z?xml)$/ ) {
        print "Logfile stamped as:\n";
        print "  Server on port $1\n";
        print "  Log started $3/$4/$2 $5:$6\n\n";
        $logBaseTime = timelocal(0, $6, $5, $4, $3-1, $2-1900);
    }
    else {
        $logBaseTime = 0;  # Use this if someone renamed the log file so there's no timestamp
    }
    
    print "Beginning parse. . .\n";
    
    if ($7 eq 'zxml') {
        my $startUncompress = [gettimeofday];
        open(FILE,$logFile);
        binmode(FILE);
        {local(undef $/);  # Setup to slurp the file
         $zlibBuffer = uncompress(<FILE>);}
        printf "zxml uncompressed in %5.2f seconds\n\n", tv_interval($startUncompress);
        
        eval { $parser->parse(Source => {String => $zlibBuffer}); };
        undef $zlibBuffer;
    }
    else {
        eval { $parser->parse(Source => {SystemId => $logFile}); };
    }
    
    if ( $@ ) {
        $@ =~ s/([0-9]) at .*?$/$1/s;
        print "*** PARSE ERROR AFTER TIME $currentTime: $@";
        $settings{roundEndTime} = $currentTime;
    }
    else {
        print "\nParse complete!\n\n";
    }
    
    my $elapsed = tv_interval($startProgram);
    print "\nParser run time: $elapsed seconds.\n";

}

#######################################################################
#######################################################################
# PART 2: Handlers for SAX Events
#######################################################################
#######################################################################

package bfHandler;
use DBI qw(:sql_types);
#######################################################################
# Initialize the SAX handler package
sub new {
    my $type = shift;
    return bless {}, $type;
}

#######################################################################
# SAX Event Handlers
#######################################################################
# Handle a start-of-element event
sub start_element {
    my ($self, $properties) = @_;
    my $elName = $properties->{Name};
    my $elAttr = $properties->{Attributes};

    push @elementStack, $elName;

    if    ($elName eq 'bf:nonprint')    {startNonPrint($elAttr);}
    elsif ($elName eq 'bf:log')         {startLog($elAttr);}
    elsif ($elName eq 'bf:round')       {startRound($elAttr);}
    elsif ($elName eq 'bf:server')      {startServer($elAttr);}
    elsif ($elName eq 'bf:setting')     {startSetting($elAttr);}
    elsif ($elName eq 'bf:event')       {startEvent($elAttr);}
    elsif ($elName eq 'bf:param')       {startParam($elAttr);}
    elsif ($elName eq 'bf:roundstats')  {startStats($elAttr);}
    elsif ($elName eq 'bf:winningteam') {startWinner($elAttr);}
    elsif ($elName eq 'bf:victorytype') {startVictory($elAttr);}
    elsif ($elName eq 'bf:teamtickets') {startTickets($elAttr);}
    elsif ($elName eq 'bf:playerstat')  {}  # Ignore these
    elsif ($elName eq 'bf:statparam')   {}  # Ignore these
    else {die "Unrecognized start tag: $elName";}
    
    return;
}

#######################################################################
# Handle an end-of-element event
sub end_element {
    my ($self, $properties) = @_;
    my $elName = $properties->{Name};
    
    die "XML Error: closing tag doesn't match opening tag"
        if $elName ne $elementStack[-1];
    
    if        ($elName eq 'bf:nonprint')    {endNonPrint();}
    else {
        $currentChars = $previousChars . $currentChars;
        $previousChars = '';
    
        if    ($elName eq 'bf:log')         {endLog();}
        elsif ($elName eq 'bf:round')       {endRound();}
        elsif ($elName eq 'bf:server')      {}  # Ignore these
        elsif ($elName eq 'bf:setting')     {endSetting();}
        elsif ($elName eq 'bf:event') {
            die "Unknown event type $currentEvent"
                if not defined $dispatchEvent{$currentEvent};
            &{$dispatchEvent{$currentEvent}};
        }
        elsif ($elName eq 'bf:param')       {endParam();}
        elsif ($elName eq 'bf:roundstats')  {endStats();}
        elsif ($elName eq 'bf:winningteam') {endWinner();}
        elsif ($elName eq 'bf:victorytype') {endVictory();}
        elsif ($elName eq 'bf:teamtickets') {endTickets();}
        elsif ($elName eq 'bf:playerstat')  {}  # Ignore these
        elsif ($elName eq 'bf:statparam')   {}  # Ignore these
        else {die "Unrecognized end tag: $elName";}
    }
    
    pop @elementStack;
    
    return;
}

#######################################################################
# Handle a characters event
sub characters {
    my ($self, $properties) = @_;
    $currentChars = $properties->{Data};
    return;
}

#######################################################################
#######################################################################
# PART 3: Handlers for specific XML events
#######################################################################
#######################################################################
# Handle bf:nonprint start tag
sub startNonPrint {
    $previousChars .= $currentChars;
}
#######################################################################
# Handle bf:nonprint end tag
sub endNonPrint {
    $previousChars .= chr($currentChars);
    $currentChars = '';
}
#######################################################################
#######################################################################
# Handle bf:log start tag
sub startLog {
    my $attributes = pop;
    die "Invalid BF XML log structure" if $elementStack[-2] ne "TOPLEVEL";
    
    # We go through some gyrations here because of the way DICE Sweden (BF1942) and
    # DICE Canada (BFV) chose to incompatibly identify and name their XML name spaces
    die "Incompatible BF XML log format version" if $attributes->{version} ne '1.1';
    if ( $attributes->{'xmlns:bf'} ) {
        $engine = 'BF1942';
        $namespace = $attributes->{'xmlns:bf'};
        die "Incompatible BF XML log format namespace" if $namespace ne 'http://www.dice.se/xmlns/bf/1.1';
    }
    elsif ( $attributes->{'xmlns:bfv'} ) {
        $engine = 'BFV';
        $namespace = $attributes->{'xmlns:bfv'};
        die "Incompatible BF XML log format namespace" if $namespace ne 'http://www.dice.se/xmlns/bfv/1.0';
    }
    else {
        die "Incompatible BF XML log format namespace";
    }

    return;
}
#######################################################################
# Handle bf:log end tag
sub endLog {
}
#######################################################################
#######################################################################
# Handle bf:round start tag
sub startRound {
    my $attributes = pop;
    
    # This is a fallback to estimate the time the round started in case there is no
    # roundInit event (it was omitted in the earliest versions of the BFV Linux server)
    # and no restartMap event (don't know if that can happen, but seems like it could).
    # In all cases, the final value of roundStartTime is the latest of bf:round, roundInit,
    # and restartMap.
    $settings{roundStartTime} = $attributes->{timestamp};
    return;
}
#######################################################################
# Handle bf:round end tag
sub endRound {
    print "*** END OF ROUND TAG ENCOUNTERED ***\n";
    return;
}
#######################################################################
#######################################################################
# Handle bf:server start tag
sub startServer {
    my $attributes = pop;
}
#######################################################################
# Handle bf:server end tag
sub endServer {
}
#######################################################################
#######################################################################
# Handle bf:setting start tag
sub startSetting {
    my $attributes = pop;
    $currentName = $attributes->{name};
    return;
}
#######################################################################
# Handle bf:setting end tag
sub endSetting {
    $settings{$currentName} = $currentChars;
    return;
}
#######################################################################
#######################################################################
# Handle bf:event start tag
sub startEvent {
    my $attributes = pop;
    undef %parameters;
    $currentEvent = $attributes->{name};
    $currentTime  = $attributes->{timestamp};
    return;
}
#######################################################################
# Handle bf:event end tag
sub endEvent {
}
#######################################################################
#######################################################################
# Handle bf:param start tag
sub startParam {
    my $attributes = pop;
    $currentName = $attributes->{name};
    $currentType = $attributes->{type};
    return;
}
#######################################################################
# Handle bf:param end tag
sub endParam {
    $parameters{$currentName} = $currentChars;
    return;
}
#######################################################################
#######################################################################
# Handle bf:roundstats start tag
sub startStats {
    my $attributes = pop;
    $settings{roundEndTime} = $attributes->{timestamp};

    # Clean up time alive for anyone still alive at end of round
    for my $player (keys %pid2upid) {
        if ( $spawnTime{$player} ) {
            $players[ $pid2upid{$player} ]{ 'aliveTeam'.$players[ $pid2upid{$player} ]{team} } +=
                $currentTime - $spawnTime{$player};
            $spawnTime{$player} = 0;
        }
    }
    
    return;
}
#######################################################################
# Handle bf:roundstats end tag
sub endStats {
    print "\nROUNDSTATS STRUCTURE ENCOUNTERED--------------------\n";
    my $duration = $settings{roundEndTime} - $settings{roundStartTime};
    
    print  "            Server Name: $settings{'server name'}\n";
    print  "            Game Engine: $engine\n";
    print  "                    Mod: $settings{modid}\n";
    print  "                    Map: $settings{map}\n";
    print  "                   Mode: $settings{'game mode'}\n";
    printf "          Game duration: %2d:%02d\n", $duration/60, $duration%60;
    print  "   Final Tickets Team 1: $settings{finalTicketsTeam1}\n";
    print  "   Final Tickets Team 2: $settings{finalTicketsTeam2}\n";
    print  "           Victory Type: $settings{victoryType}\n";
    
    print "\nHUMAN PLAYERS WE SAW IN THE ROUND:\n\n";
    print "                         Sc HKs BKs SKs TKs Dth  K/D  Flg Def CTF  Alive1 Alive2  Stn   Skill\n";
    for (my $i=0; $i<@players; $i++) {
        my $alive = $players[$i]{aliveTeam1} + $players[$i]{aliveTeam2};
        my $localPC = $localKeys{ $players[$i]{keyHash} };
        
        my $skill = 0;
        if ( $alive >= 60 * $minTime ) {
            $skill = ( $hk * $players[$i]{humanKills} +
                       $bk * $players[$i]{botKills}   +
                       $sk * $players[$i]{sks}        +
                       $tk * $players[$i]{tks}        +
                       $fa * $players[$i]{flags}      +
                       $fc * $players[$i]{CTF}        +
                       $fd * $players[$i]{defences}   -
                       $dc * $players[$i]{deaths})
                     * $mf / $alive;
            $skill *= $lb if defined $localPC and $skill > 0;
        }
                
        printf "%23s %3d %3d %3d %3d %3d %3d %5.2f %3d %3d %3d  %3d:%02d %3d:%02d   %2s %7.2f\n",
            $players[$i]{name},
            $players[$i]{score},
            $players[$i]{humanKills},
            $players[$i]{botKills},
            $players[$i]{sks},
            $players[$i]{tks},
            $players[$i]{deaths},
            ($players[$i]{humanKills}+$players[$i]{botKills}+$players[$i]{sks}+$players[$i]{tks})/($players[$i]{deaths}+1),
            $players[$i]{flags},
            $players[$i]{defences},
            $players[$i]{CTF},
            int($players[$i]{aliveTeam1}/60), $players[$i]{aliveTeam1}%60,
            int($players[$i]{aliveTeam2}/60), $players[$i]{aliveTeam2}%60,
            $localPC,
            $skill;
    }
    
    my ($killerName, $victimName);
    print "\n\nKILL DATA:\n\n";
    print "  Time           Killer                  Victim                 Weapon          Range\n";
    for (my $i=0; $i<@killData; $i++) {
        my $killer = $killData[$i][1];
        if ($killer < 150) { $killerName = $players[$killer]{name}; }
        else               { $killerName = "Robot " . $killer; }
        my ($kx, $ky, $kz) = split /\//, $killData[$i][3];
        
        my $victim = $killData[$i][5];
        if ($victim < 150) { $victimName = $players[$victim]{name}; }
        else               { $victimName = "Robot " . $victim; }
        my ($vx, $vy, $vz) = split /\//, $killData[$i][7];
        
        my $range = sqrt( ($kx-$vx)**2 + ($ky-$vy)**2 + ($kz-$vz)**2 );
        
        printf "%8.3f %-23s %-23s %-20s %7.1f\n",
            $killData[$i][0],
            $killerName,
            $victimName,
            $killData[$i][4],
            $range;
    }
    
    print "\n\nCHATLOG:\n$chatLog\n";
    
    print "----------------------------------------------------\n";
    
    # It seems we get a restartMap event after every round, which
    # can suffice to clear out the stats for the previous round;
    # if that's not always true, code can be put here to force
    # the stats to be cleared.

    print "\n\nNow updating database. . .\n";
    dbWrite();
    print "\nDatabase update complete\n\n";

}
#######################################################################
#######################################################################
# Handle bf:winningteam start tag
sub startWinner {
}
#######################################################################
# Handle bf:winningteam end tag
sub endWinner {
    $settings{winningTeam} = $currentChars;
}
#######################################################################
#######################################################################
# Handle bf:victorytype start tag
sub startVictory {
}
#######################################################################
# Handle bf:victorytype end tag
sub endVictory {
    $settings{victoryType} = $currentChars;
}
#######################################################################
#######################################################################
# Handle bf:teamtickets start tag
sub startTickets {
    my $attributes = pop;
    $currentTeam = $attributes->{team};
    return;
}
#######################################################################
# Handle bf:teamtickets end tag
sub endTickets {
    $settings{'finalTicketsTeam'.$currentTeam} = $currentChars;
}
#######################################################################
#######################################################################
# PART 4: Handlers for In-Game Events
#######################################################################
#######################################################################
sub eventRoundInit {
    # Anything that happens between roundInit and restartMap is in a twilight-zone;
    # the game can be played, but nothing that happens counts.  We want to track
    # chat during this time, so we reset the chatLog here, but DON'T reset it
    # in restartMap.  On the other hand, you could argue that all player data
    # (alive times, scores, etc.) should be reset here--but the earliest versions
    # of the BFV Linux server didn't have roundInit events, so, since what
    # happens in the twilight-zone interval doesn't matter (other than chat)
    # we leave all the player data alone, and reset it later during the restartMap
    # event, which we KNOW will be coming along shortly.  Just to be paranoid,
    # though, we set the roundStartTime here, just in case there isn't a
    # restartMap. . .
    
    $settings{roundStartTime} = $currentTime;
    $chatLog = '';
    foreach my $key (keys %parameters) {
        $settings{$key} = $parameters{$key};
    }
    print "*** ROUNDINIT EVENT ENCOUNTERED at $currentTime ***\n";
    return;
}
#######################################################################
sub eventCreatePlayer {
    return if $parameters{is_ai};  # This shouldn't happen, but just in case
    
    # Remember player info from this event, but don't process it until
    # the subsequent playerKeyHash event.
    $newPlayerID   = $parameters{player_id};
    $newPlayerName = $parameters{name};
    $newPlayerTeam = $parameters{team};
    
    my $newPlayer = 1;
    
    for (my $i=0; $i<@players; $i++) {
        if ($players[$i]{name} eq $newPlayerName) {  # Saw someone reenter the game
                $newPlayer = 0;
                $players[$i]{team} = $newPlayerTeam;
                $pid2upid{$newPlayerID} = $i;
                last;
        }
    }
    if ($newPlayer) {
        push @players, {name       => $newPlayerName,
                        team       => $newPlayerTeam,
                        score      => 0,  # Original BF1942 score
                        humanKills => 0,
                        botKills   => 0,
                        sks        => 0,  # Spawn kills
                        deaths     => 0,
                        tks        => 0,  # Team kills
                        flags      => 0,  # Flags captured
                        defences   => 0,  # Flag defenses
                        CTF        => 0,  # CTF flags captured
                        points     => 0,  # Skill points earned
                        aliveTeam1 => 0,  # Time played in game on Team 1
                        aliveTeam2 => 0,  # Time played in game on Team 2
                        };
        $pid2upid{$newPlayerID} = @players - 1;
    }
    
    $humansOnTeam[$newPlayerTeam]++;

    return;
}
#######################################################################
sub eventPlayerKeyHash {

    my $player = $parameters{player_id};
    my $upid = $pid2upid{$player};
    
    # Note that no effort is made to compare player keyhashes to those
    # previously seen--we assume the player's name is his identity, and
    # only record the keyhash so it can be logged.
    $players[$upid]{keyHash} = $parameters{keyhash};
    
    return;
}
#######################################################################
sub eventSpawnEvent {
    my $player = $parameters{player_id};
    $spawnTime{$player} = $currentTime;
    my $upid = $player < 150 ? $pid2upid{$player} : $player;
    $team{$upid} = $parameters{team};
    
    if ($player < 150) {  # Human player
        $players[$upid]{team} = $parameters{team};
    }
    else {  # Robot player
        if (not defined $bots{$player}) {
            $bots{$player} = $parameters{team};   # What's this for?  Now we use %team?
            $botsOnTeam[ $parameters{team} ]++;
        }
    }
    return;
}
#######################################################################
sub eventReSpawnEvent {
    my $player = $parameters{player_id};
    $spawnTime{$player} = $currentTime;
    my $upid = $player < 150 ? $pid2upid{$player} : $player;  # Just in case: humans shouldn't reSpawn
    $team{$upid} = $parameters{team};
    
    printTime($currentTime);
    print "<<Respawn event>> Bot $player, Time=$currentTime\n";
}
#######################################################################
sub eventPickupKit {
}
#######################################################################
sub eventEnterVehicle {
}
#######################################################################
sub eventExitVehicle {
}
#######################################################################
sub eventDestroyVehicle {
}
#######################################################################
sub eventScoreEvent {
    my $player     = $parameters{player_id};
    my $playerUpid = $pid2upid{$player};
    my $victim     = $parameters{victim_id};
    my $victimUpid = $pid2upid{$victim};
    my $scoreType  = $parameters{score_type};

    if ($scoreType eq 'Kill') {
        # A "Kill" scoreEvent is the first part of a two-part attributable
        # death; the Kill scoreEvent says who killed whom with what weapon,
        # and it is followed by a "DeathNoMsg" scoreEvent in which the
        # victim actually dies
        
        # Update kill counts
        $players[$victimUpid]{deaths}++ if defined $victimUpid;
        if (defined $playerUpid) {
            $players[$playerUpid]{score}++;
            if ($currentTime - $spawnTime{$victim} < $safeTime) {
                $players[$playerUpid]{sks}++;
            }
            else {
                if (defined $victimUpid) { $players[$playerUpid]{humanKills}++; }
                else                     { $players[$playerUpid]{botKills}++;   }
            }
        }
        
        # Record partial data about the kill; we'l get the rest of it
        # in a subsequent DeathNoMsg scoreEvent.
        $player = $playerUpid if defined $playerUpid;
        $victim = $victimUpid if defined $victimUpid;
        die "Old partial kill data never cleared" if defined $partialKillData{$victim};
        $partialKillData{$victim} = [ $currentTime,                    # Timestamp
                                      $player,                         # Killer
                                      $team{$player},                  # Killer team
                                      $parameters{player_location},    # Killer coord
                                      $parameters{weapon},             # Weapon used
                                    ];
    }
    elsif ($scoreType eq 'DeathNoMsg') {
        # "DeathNoMsg" records the death of a player *after* a corresponding
        # "Kill" scoreEvent has attributed it to their killer
        if (defined $playerUpid) {
            #die "DeathNoMsg with no prior spawn at $currentTime"
            #    if $players[$playerUpid]{lastspawn} == 0;
            $players[$playerUpid]{ 'aliveTeam'.$players[$playerUpid]{team} } +=
                $currentTime - $spawnTime{$player};
        }
        $spawnTime{$player} = 0;
        
        # the DeathNoMsg scoreEvent contains the second half of the
        # data on a kill; retrieve the matching first half and save
        # the whole set of kill data
        $player = $playerUpid if defined $playerUpid;
        die "DeathNoMsg with no matching Kill" if not defined $partialKillData{$player};
        push @killData, [ $partialKillData{$player}[0],    # Timestamp
                          $partialKillData{$player}[1],    # Killer
                          $partialKillData{$player}[2],    # Killer team
                          $partialKillData{$player}[3],    # Killer coord
                          $partialKillData{$player}[4],    # Weapon used
                          $player,                         # Victim
                          $team{$player},                  # Victim team
                          $parameters{player_location},    # Victim coord
                        ];
        delete $partialKillData{$player};
    }
    elsif ($scoreType eq 'Death') {
        # "Death" is an unattributable death
        if (defined $playerUpid) {
            $players[$playerUpid]{deaths}++;
            #die "Death with no prior spawn at $currentTime"
            #    if not $spawnTime{$player};
            $players[$playerUpid]{ 'aliveTeam'.$players[$playerUpid]{team} } +=
                $currentTime - $spawnTime{$player};
        }
        $spawnTime{$player} = 0;
    }
    elsif ($scoreType eq 'TK') {
        $players[$playerUpid]{tks}++           if defined $playerUpid;
        $players[$playerUpid]{score} -= 2      if defined $playerUpid;
    }
    elsif ($scoreType eq 'Attack') {
        # "Attack" in BF1942 means a non-CTF flag capture; there is no "Attack" in BFV
        $players[$playerUpid]{flags}++         if defined $playerUpid;
        if ($engine eq 'BF1942') {
            $players[$playerUpid]{score} += 2  if defined $playerUpid;
        }
    }
    elsif ($scoreType eq 'FlagCapture') {
        # In BF1942, "FlagCapture" means a CTF flag capture; in BFV it means a regular flag capture
        if ($engine eq 'BF1942') {
            $players[$playerUpid]{CTF}++       if defined $playerUpid;
            $players[$playerUpid]{score} += 10 if defined $playerUpid;
        }
        elsif ($engine eq 'BFV') {
            $players[$playerUpid]{flags}++     if defined $playerUpid;
            $players[$playerUpid]{score} += 2  if defined $playerUpid;
        }
    }
    elsif ($scoreType eq 'Defence') {
        # "Defence" in BFV means making an enemy flag go neutral;
        # there is no "Defence" in BF1942
        $players[$playerUpid]{defences}++      if defined $playerUpid;
        $players[$playerUpid]{score} += 1      if defined $playerUpid;
    }
    elsif ($scoreType eq 'Objective') {
        # Note: As of BF1942 1.6 / BFV 1.0 these are NOT logged, but we'll put it here, anyway
        $players[$playerUpid]{objectives}++    if defined $playerUpid;
        $players[$playerUpid]{score} += 5      if defined $playerUpid;
    }
    elsif ($scoreType eq 'ObjectiveTK') {
        # Note: As of BF1942 1.6 / BFV 1.0 these are NOT logged, but we'll put it here, anyway
        $players[$playerUpid]{objectivetks}++  if defined $playerUpid;
        # $players[$playerUpid]{score} -= 2 if defined $playerUpid;  # Don't know how to score
    }
    else {
        print "*** UNRECOGNIZED SCORE TYPE: $scoreType at Time $currentTime ***\n";
    }

    return;
}
#######################################################################
sub eventSetTeam {
    my $player = $parameters{player_id};
    my $upid = $player < 150 ? $pid2upid{$player} : $player;
    $team{$upid} = $parameters{team};
    
    return if $player > 150;
    my $newTeam = $parameters{team};
    
    $players[$upid]{team} = $parameters{team};
    
    $humansOnTeam[$newTeam]++;
    $humansOnTeam[ 3 - $newTeam ]--;

    # Since you can only change teams when you're dead, do we need the
    # following?
    if ( $spawnTime{$player} ) {
        $players[$upid]{ 'aliveTeam'.(3 - $newTeam) } +=
            $currentTime - $spawnTime{$player};
        $spawnTime{$player} = $currentTime;
    }

    $chatLog .= printTime($currentTime);
    $chatLog .= $players[$upid]{name} . " changed to Team $newTeam\n";

    return;
}
#######################################################################
sub eventChangePlayerName {
    my $player = $parameters{player_id};
    my $upid = $pid2upid{ $player };
    my $oldKeyHash = $players[$upid]{keyHash};

    # Because of our philosophy of believing players are who they say
    # they are, if a player changes their name, we assume that if the name
    # changes the old player has left, and a player with the new name
    # has joined.
    my $spawned = 0;
    if ( $spawnTime{$player} ) {
        $spawned = 1;
        $players[$upid]{ 'aliveTeam'.$players[$upid]{team} } +=
                    $currentTime - $spawnTime{ $player };
    }
    $parameters{team} = $players[$upid]{team};  # So team is set correctly for new createPlayer
    eventDestroyPlayer();
    eventCreatePlayer();
    $upid = $pid2upid{ $player };  # Get the newly-assigned upid
    $spawnTime{ $player } = $spawned ? $currentTime : 0; # New spawn time (if spawned) is time of name change
    $players[$upid]{keyHash} = $oldKeyHash;  # Since there won't be a keyHashEvent for the name change

    $chatLog .= printTime($currentTime);
    $chatLog .= $players[$upid]{name} . " changed name to " .
        $parameters{name} . "\n";
    return;
}
#######################################################################
sub eventDestroyPlayer {
    my $pid = $parameters{player_id};
    $spawnTime{$pid} = 0;  # Just in case player death was missed
    
    if ($pid < 150) {  # Human
        my $upid = $pid2upid{$pid};
        $humansOnTeam[ $players[$upid]{team} ]--;
        delete $pid2upid{$pid};
    }
    else {  # Robot
        $botsOnTeam[ $bots{$pid} ]--;
        delete $bots{$pid};
    }
}
#######################################################################
sub eventDisconnectPlayer {
}
#######################################################################
sub eventBeginMedPack {
}
#######################################################################
sub eventEndMedPack {
}
#######################################################################
sub eventChat {
    my $upid = $pid2upid{ $parameters{player_id} };
    my $to = $parameters{team} ? ' (to own team): ' : ' (to everyone): ';
    $chatLog .= printTime($currentTime);
    $chatLog .= $players[$upid]{name} . $to . $parameters{text} . "\n";
    return;
}
#######################################################################
sub eventRadioMessage {
    my $msgText;
    my $msg = $parameters{message};
    
    if ($engine eq 'BF1942') {
        $msgText = $radioMsg1942{$msg};
    }
    elsif ($engine eq 'BFV') {
        $msgText = $radioMsgBFV{$msg};
    }
    
    if ($msgText) {
        my $sender = $parameters{player_id};
        if ($sender < 150) {
            $chatLog .= printTime($currentTime);
            $chatLog .= $players[ $pid2upid{$sender} ]{name} .
                " radios Team " . $players[ $pid2upid{$sender} ]{team} .
                ": " . $msgText . "\n";
        }
    }
    else {
        print "UNKNOWN RADIO MESSAGE #$msg at $currentTime\n" if not $msgText;
    }
    return;
}
#######################################################################
sub eventRestartMap {
    print "*** RESTART MAP EVENT ENCOUNTERED  at $currentTime ***\n";
    
    $settings{roundStartTime} = $currentTime;
    
    for (my $i=0; $i<@players; $i++) {
            my $href = $players[$i];
            for my $key (keys %$href) {
                if ($key ne "name" and
                    $key ne "team" and
                    $key ne "keyHash") {
                        $players[$i]{$key} = 0;
            }
        }
    }   
    
    return;
}
#######################################################################
sub eventBeginRepair {
}
#######################################################################
sub eventEndRepair {
}

#######################################################################
#######################################################################
#######################################################################
# Utility to print the current time
sub printTime {
    my $now  = shift; 
    my $min  = int($now / 60);
    my $sec  = int($now - 60*$min);
    my $frac = int(100*($now - 60*$min - $sec));
    return sprintf '%3d:%02d.%02d - ', $min, $sec, $frac;
}
#######################################################################
# Utility to dump round data to the database
sub dbWrite {
    my ($sth1, $sth2, $sth3, $sth4, $sthX, $sth5, $sth7, $sth6, $sth8, $sth9, $sthA);
    my ($aliasID, $ppid, $clanID, $pLastSeen, $pScore, $pHK, $pBK, $pSK, $pTK, $pDeaths, $pFC, $pFD, $pCTF, $pAlive1, $pAlive2, $pSkill, $pRounds);
    my $skill;
    my $temp;
    
    # Don't bother saving to the database if there were no human players in the game
    return if @players == 0;

    my $dbh = DBI->connect("dbi:mysql:$db:$dbServer", $dbUser, $dbPass);
    
    # We prepare all the queries here so they can be pre-compiled to
    # improve performance
    $sth1 = $dbh->prepare('INSERT INTO rounds
                                (logFile, logBaseTime, engine, roundStartTime, roundEndTime, chatLog,
                                 serverName, mod, map, gameMode, timeLimit, scoreLimit,
                                 spawnTime, spawnDelay, gameStartDelay,
                                 soldierFF, vehicleFF, ticketRatio, alliedTR, coopSkill, coopCPU,
                                 tagDistance, tagDistanceScope, kickBack, kickBackSplash,
                                 soldierFFonSplash, vehicleFFonSplash, punkbuster,
                                 finalTicketsTeam1, finalTicketsTeam2, winningTeam, victoryType)
                            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?,
                                    ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?,
                                    ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)');
    $sth2 = $dbh->prepare('SELECT aliasID, playerID
                            FROM aliases
                            WHERE UPPER(alias) = UPPER(?)');
    $sth3 = $dbh->prepare('SELECT playerID, clanID, lastSeen, score, hk, bk, sk, tk,
                                deaths, fc, fd, ctf, aliveTeam1, aliveTeam2,
                                skill, rounds
                            FROM players
                            WHERE UPPER(name) = UPPER(?)');
    $sth4 = $dbh->prepare('SELECT playerID, clanID, lastSeen, score, hk, bk, sk, tk,
                                deaths, fc, fd, ctf, aliveTeam1, aliveTeam2,
                                skill, rounds
                            FROM players
                            WHERE playerID = ?');
    $sth5 = $dbh->prepare('INSERT INTO players (name) VALUES (?)');
    $sth6 = $dbh->prepare('UPDATE players
                            SET lastSeen=?, score=?, hk=?, bk=?, sk=?, tk=?,
                                deaths=?, fc=?, fd=?, ctf=?, aliveTeam1=?, aliveTeam2=?,
                                skill=?, rounds=?
                            WHERE playerID = ?');
    $sth7 = $dbh->prepare('INSERT INTO results
                                (roundID, playerID, aliasID, keyHash,
                                 score, hk, bk, sk, tk, deaths, fc, fd, ctf,
                                 aliveTeam1, aliveTeam2, skill, station)
                            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)');
    $sth8 = $dbh->prepare('SELECT lastSeen, score, hk, bk, sk, tk,
                                deaths, fc, fd, ctf, aliveTeam1, aliveTeam2,
                                skill, rounds
                            FROM clans
                            WHERE clanID = ?');
    $sth9 = $dbh->prepare('UPDATE clans
                            SET lastSeen=?, score=?, hk=?, bk=?, sk=?, tk=?,
                                deaths=?, fc=?, fd=?, ctf=?, aliveTeam1=?, aliveTeam2=?,
                                skill=?, rounds=?
                            WHERE clanID = ?');
    $sthA = $dbh->prepare('INSERT INTO kills
                                (roundID, timestamp,
                                 killerID, killerTeam, killerCoord,
                                 victimID, victimTeam, victimCoord,
                                 weapon)
                            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)');
    
    
    # Create a new entry in the "rounds" table for this round, then copy
    # all the relevent settings and results into it.
    $sth1->bind_param( 1, $logFile,                     SQL_VARCHAR);
    $sth1->bind_param( 2, $logBaseTime,                 SQL_INTEGER);
    $sth1->bind_param( 3, $engine,                      SQL_VARCHAR);
    $sth1->bind_param( 4, $settings{roundStartTime},    SQL_FLOAT);
    $sth1->bind_param( 5, $settings{roundEndTime},      SQL_FLOAT);
    $sth1->bind_param( 6, $chatLog);
    $sth1->bind_param( 7, $settings{'server name'},     SQL_VARCHAR);
    $sth1->bind_param( 8, $settings{modid},             SQL_VARCHAR);
    $sth1->bind_param( 9, $settings{map},               SQL_VARCHAR);
    $sth1->bind_param(10, $settings{'game mode'},       SQL_VARCHAR);
    $sth1->bind_param(11, $settings{gametime},          SQL_INTEGER);
    $sth1->bind_param(12, $settings{scorelimit},        SQL_INTEGER);
    $sth1->bind_param(13, $settings{spawntime},         SQL_INTEGER);
    $sth1->bind_param(14, $settings{spawndelay},        SQL_INTEGER);
    $sth1->bind_param(15, $settings{gamestartdelay},    SQL_INTEGER);
    $sth1->bind_param(16, $settings{soldierff},         SQL_INTEGER);
    $sth1->bind_param(17, $settings{vehicleff},         SQL_INTEGER);
    $sth1->bind_param(18, $settings{ticketratio},       SQL_INTEGER);
    $sth1->bind_param(19, $settings{alliedtr},          SQL_INTEGER);
    $sth1->bind_param(20, $settings{coopskill},         SQL_INTEGER);
    $sth1->bind_param(21, $settings{coopcpu},           SQL_INTEGER);
    $sth1->bind_param(22, $settings{tagdistance},       SQL_INTEGER);
    $sth1->bind_param(23, $settings{tagdistancescope},  SQL_INTEGER);
    $sth1->bind_param(24, $settings{kickback},          SQL_INTEGER);
    $sth1->bind_param(25, $settings{kickbacksplash},    SQL_INTEGER);
    $sth1->bind_param(26, $settings{soldierffonsplash}, SQL_INTEGER);
    $sth1->bind_param(27, $settings{vehicleffonsplash}, SQL_INTEGER);
    $sth1->bind_param(28, $settings{sv_punkbuster},     SQL_INTEGER);
    $sth1->bind_param(29, $settings{finalTicketsTeam1}, SQL_INTEGER);
    $sth1->bind_param(30, $settings{finalTicketsTeam2}, SQL_INTEGER);
    $sth1->bind_param(31, $settings{winningTeam},       SQL_INTEGER);
    $sth1->bind_param(32, $settings{victoryType},       SQL_INTEGER);

    
    $sth1->execute;
    my $roundID = $dbh->{'mysql_insertid'};  # Caution if porting: MySQL-specific feature
    $sth1->finish;
    print "Settings for round id=$roundID saved\n";
    
    my $timeNow = time;
    
    # Find player in "players" table, or insert them if they're not in it yet
    for (my $i=0; $i<@players; $i++) {
        next if not ( $players[$i]{aliveTeam1} + $players[$i]{aliveTeam2} );  # Ignore players who never spawned in
        
        # Check if player name is an alias for an existing player; if it is,
        # we use the primary player's ppid instead of creating one for the alias name
        undef $aliasID;
        $sth2->bind_param(1, $players[$i]{name});
        $temp = $sth2->execute;
        if ($temp == 1) {
            $sth2->bind_col( 1, \$aliasID);
            $sth2->bind_col( 2, \$ppid);
            $sth2->fetch;
            
            $sth4->bind_param(1, $ppid);
            $sthX = $sth4;
        }
        else {
            $sth3->bind_param(1, $players[$i]{name});
            $sthX = $sth3;
        }

        $temp = $sthX->execute;
        if ($temp == 1) {
            $sthX->bind_col( 1, \$ppid);
            $sthX->bind_col( 2, \$clanID);
            $sthX->bind_col( 3, \$pLastSeen);
            $sthX->bind_col( 4, \$pScore);
            $sthX->bind_col( 5, \$pHK);
            $sthX->bind_col( 6, \$pBK);
            $sthX->bind_col( 7, \$pSK);
            $sthX->bind_col( 8, \$pTK);
            $sthX->bind_col( 9, \$pDeaths);
            $sthX->bind_col(10, \$pFC);
            $sthX->bind_col(11, \$pFD);
            $sthX->bind_col(12, \$pCTF);
            $sthX->bind_col(13, \$pAlive1);
            $sthX->bind_col(14, \$pAlive2);
            $sthX->bind_col(15, \$pSkill);
            $sthX->bind_col(16, \$pRounds);
            $sthX->fetch;
            $players[$i]{ppid} = $ppid;  # This is used later when writing the "kills" table
        }
        else {
            $sth5->bind_param(1, $players[$i]{name});
            $sth5->execute;
            $ppid = $dbh->{'mysql_insertid'};  # Caution if porting: MySQL-specific feature
            $players[$i]{ppid} = $ppid;
            undef $clanID;
            $pLastSeen =0; $pScore = 0; $pHK = 0; $pBK = 0; $pSK = 0; $pTK = 0; $pDeaths = 0;
            $pFC = 0; $pFD = 0; $pCTF = 0; $pAlive1 = 0; $pAlive2 = 0; $pSkill = 0; $pRounds = 0;
        }

        my $alive = $players[$i]{aliveTeam1} + $players[$i]{aliveTeam2};
        next if $alive < 60 * $minTime;
        
        my $localPC = $localKeys{ $players[$i]{keyHash} };

        $skill = ( $hk * $players[$i]{humanKills} +
                   $bk * $players[$i]{botKills}   +
                   $sk * $players[$i]{sks}        +
                   $tk * $players[$i]{tks}        +
                   $fa * $players[$i]{flags}      +
                   $fc * $players[$i]{CTF}        +
                   $fd * $players[$i]{defenses}   -
                   $dc * $players[$i]{deaths})
                 * $mf / $alive;
        $skill *= $lb if defined $localPC and $skill > 0;
        
        
        # Update the player's cumulative stats (Note: the cumulative stats stored
        # in the "players" table are there for performance reasons only--so we
        # don't need to do lots of queries and calculations every time someone
        # wants to display stats.  The cumulative stats need to be updated
        # periodically to account for the declining value of past games toward
        # skill level and to correct for any "data rot" that may creep in.
        $pLastSeen = $pLastSeen > $logBaseTime + $settings{roundStartTime}
            ? $pLastSeen
            : $logBaseTime + $settings{roundStartTime};
        my $age = ( $timeNow - ($logBaseTime + $settings{roundStartTime}) )/86400;
        my $addedSkill = $age < $decayLimit
            ? $skill * $decayMultiplier ** int($age / $decayPeriod)
            : 0;

        $sth6->bind_param( 1, $pLastSeen,                          SQL_INTEGER);
        $sth6->bind_param( 2, $pScore  + $players[$i]{score},      SQL_INTEGER);
        $sth6->bind_param( 3, $pHK     + $players[$i]{humanKills}, SQL_INTEGER);
        $sth6->bind_param( 4, $pBK     + $players[$i]{botKills},   SQL_INTEGER);
        $sth6->bind_param( 5, $pSK     + $players[$i]{sks},        SQL_INTEGER);
        $sth6->bind_param( 6, $pTK     + $players[$i]{tks},        SQL_INTEGER);
        $sth6->bind_param( 7, $pDeaths + $players[$i]{deaths},     SQL_INTEGER);
        $sth6->bind_param( 8, $pFC     + $players[$i]{flags},      SQL_INTEGER);
        $sth6->bind_param( 9, $pFD     + $players[$i]{defences},   SQL_INTEGER);
        $sth6->bind_param(10, $pCTF    + $players[$i]{CTF},        SQL_INTEGER);
        $sth6->bind_param(11, $pAlive1 + $players[$i]{aliveTeam1}, SQL_FLOAT);
        $sth6->bind_param(12, $pAlive2 + $players[$i]{aliveTeam2}, SQL_FLOAT);
        $sth6->bind_param(13, $pSkill  + $addedSkill,              SQL_FLOAT);
        $sth6->bind_param(14, $pRounds + 1,                        SQL_INTEGER);
        $sth6->bind_param(15, $ppid,                               SQL_INTEGER);
        
        $sth6->execute;
        
        # Copy player stats from this round into the "results" table
        $sth7->bind_param( 1, $roundID,                            SQL_INTEGER);
        $sth7->bind_param( 2, $ppid,                               SQL_INTEGER);
        $sth7->bind_param( 3, $aliasID,                            SQL_INTEGER);
        $sth7->bind_param( 4, $players[$i]{keyHash},               SQL_VARCHAR);
        $sth7->bind_param( 5, $players[$i]{score},                 SQL_INTEGER);
        $sth7->bind_param( 6, $players[$i]{humanKills},            SQL_INTEGER);
        $sth7->bind_param( 7, $players[$i]{botKills},              SQL_INTEGER);
        $sth7->bind_param( 8, $players[$i]{sks},                   SQL_INTEGER);
        $sth7->bind_param( 9, $players[$i]{tks},                   SQL_INTEGER);
        $sth7->bind_param(10, $players[$i]{deaths},                SQL_INTEGER);
        $sth7->bind_param(11, $players[$i]{flags},                 SQL_INTEGER);
        $sth7->bind_param(12, $players[$i]{defences},              SQL_INTEGER);
        $sth7->bind_param(13, $players[$i]{CTF},                   SQL_INTEGER);
        $sth7->bind_param(14, $players[$i]{aliveTeam1},            SQL_FLOAT);
        $sth7->bind_param(15, $players[$i]{aliveTeam2},            SQL_FLOAT);
        $sth7->bind_param(16, $skill,                              SQL_FLOAT);
        $sth7->bind_param(17, $localKeys{ $players[$i]{keyHash} }, SQL_VARCHAR);
        
        $sth7->execute;
        
        # If the player is a member of a clan, update their clan's cumulative stats
        if (defined $clanID) {
            print $players[$i]{name}, " is a member of clan $clanID\n";
            $sth8->bind_param(1, $clanID);
            $sth8->execute;
            
            $sth8->bind_col( 1, \$pLastSeen);
            $sth8->bind_col( 2, \$pScore);
            $sth8->bind_col( 3, \$pHK);
            $sth8->bind_col( 4, \$pBK);
            $sth8->bind_col( 5, \$pSK);
            $sth8->bind_col( 6, \$pTK);
            $sth8->bind_col( 7, \$pDeaths);
            $sth8->bind_col( 8, \$pFC);
            $sth8->bind_col( 9, \$pFD);
            $sth8->bind_col(10, \$pCTF);
            $sth8->bind_col(11, \$pAlive1);
            $sth8->bind_col(12, \$pAlive2);
            $sth8->bind_col(13, \$pSkill);
            $sth8->bind_col(14, \$pRounds);
            $sth8->fetch;
            
            $pLastSeen = $pLastSeen > $logBaseTime + $settings{roundStartTime}
                ? $pLastSeen
                : $logBaseTime + $settings{roundStartTime};

            $sth9->bind_param( 1, $pLastSeen,                          SQL_INTEGER);
            $sth9->bind_param( 2, $pScore  + $players[$i]{score},      SQL_INTEGER);
            $sth9->bind_param( 3, $pHK     + $players[$i]{humanKills}, SQL_INTEGER);
            $sth9->bind_param( 4, $pBK     + $players[$i]{botKills},   SQL_INTEGER);
            $sth9->bind_param( 5, $pSK     + $players[$i]{sks},        SQL_INTEGER);
            $sth9->bind_param( 6, $pTK     + $players[$i]{tks},        SQL_INTEGER);
            $sth9->bind_param( 7, $pDeaths + $players[$i]{deaths},     SQL_INTEGER);
            $sth9->bind_param( 8, $pFC     + $players[$i]{flags},      SQL_INTEGER);
            $sth9->bind_param( 9, $pFD     + $players[$i]{defences},   SQL_INTEGER);
            $sth9->bind_param(10, $pCTF    + $players[$i]{CTF},        SQL_INTEGER);
            $sth9->bind_param(11, $pAlive1 + $players[$i]{aliveTeam1}, SQL_FLOAT);
            $sth9->bind_param(12, $pAlive2 + $players[$i]{aliveTeam2}, SQL_FLOAT);
            $sth9->bind_param(13, $pSkill  + $addedSkill,              SQL_FLOAT);
            $sth9->bind_param(14, $pRounds + 1,                        SQL_INTEGER);
            $sth9->bind_param(15, $clanID,                             SQL_INTEGER);
        
            $sth9->execute;
        }
    }
    $sth2->finish; $sth3->finish; $sth4->finish; $sth5->finish;
    $sth6->finish; $sth7->finish; $sth8->finish; $sth9->finish;
     
    # Copy all the relevent kill data into the "kills" table
    #my ($killerName, $victimName);
    for (my $i=0; $i<@killData; $i++) {
        # This code finds the ppid for killer and victim, or -1 if they are bots
        my $killerID = $killData[$i][1] < 150 ? $players[$killData[$i][1]]{ppid} : -1;
        my $victimID = $killData[$i][5] < 150 ? $players[$killData[$i][5]]{ppid} : -1;

        $sthA->bind_param( 1, $roundID,         SQL_INTEGER);  # Round ID
        $sthA->bind_param( 2, $killData[$i][0], SQL_FLOAT);    # Timestamp
        $sthA->bind_param( 3, $killerID,        SQL_INTEGER);  # Killer ppid
        $sthA->bind_param( 4, $killData[$i][2], SQL_INTEGER);  # Killer team
        $sthA->bind_param( 5, $killData[$i][3], SQL_VARCHAR);  # Killer coord
        $sthA->bind_param( 6, $victimID,        SQL_INTEGER);  # Victim ppid
        $sthA->bind_param( 7, $killData[$i][6], SQL_INTEGER);  # Killer team
        $sthA->bind_param( 8, $killData[$i][7], SQL_VARCHAR);  # Victim coord
        $sthA->bind_param( 9, $killData[$i][4], SQL_VARCHAR);  # Weapon
        
        $sthA->execute;
    }
    $sthA->finish;
    
    $dbh->disconnect;
}
