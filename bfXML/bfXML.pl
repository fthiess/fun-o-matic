#!/usr/bin/perl -w

# Program to parse BF1942 XML log file; only works with BF1942 v1.6
# FJT, February 2004

# There are three parts to this program:
# Part 1: The main program, which just sets up some global data structures
#         and calls XML::Parser.
# Part 2: Handlers for SAX events. These are called by XML::Parser::PerlSAX.
# Part 3: Handlers for specific XML events, called by the SAX handlers.
# Part 4: Handlers for in-game events.  These events are all different
#         variations of bf:event that are caught in Part 2, and are all
#         called by the end_element handler in Part 2 when a bf:event
#         tag is closed.

# Development Notes:
#
# To Be Done:
# - Read .zxml files
# - Store detailed kill data
# - Write parse results to MySQL
# - Read settings from a config file
# - Watch a folder for new completed log files

#######################################################################
#######################################################################
# PART 1: Main Program
#######################################################################
#######################################################################
use strict;

use XML::Parser::PerlSAX;
use Time::HiRes qw(gettimeofday tv_interval);

my $startProgram = [gettimeofday];

# Variables to track parse state
my @elementStack = ('TOPLEVEL');

my $currentTime;
my $currentName;
my $currentType;
my $currentChars;
my $previousChars;
my $currentEvent;
my $currentTeam;

my %settings;
my %parameters;

my ($newPlayerID, $newPlayerName, $newPlayerTeam);
my (@players, %pid2upid);

my %bots;
my @botsOnTeam   = (0,0,0);
my @humansOnTeam = (0,0,0);
my %spawnTime;

my %vehicles;

my $safeTime = 10;  # Kills count as SKs if victim spawned within this many seconds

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

my %radioMessage = ( 1 => 'Roger',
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
                    22 => '<Game 1>',
                    23 => '<Game 2>',
                    24 => '<Game 3>',
                    26 => '<Game 5>',
                    27 => '<Game 6>',
                    28 => '<Game 7>',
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

# These are the key hashes of PCs that are to be treated specially
my %localKeys = ('410c65c10cf6e2f9b3e9b2f4a94a7f66' =>  1,
                 '5796a18a84e13db813ec1ad24fefa877' =>  2,
                 'd09fcbe060c322f0b26cda91dd710504' =>  3,
                 '368203249f8e72be7e6828acc160c378' =>  4,
                 '3e361e3d9e014dfe3917f32f68289e53' =>  5,
                 'a4ade8a0dca5cec31dace4ba3f7f0ec6' =>  6,
                 '159b227fecbf510a3ebb0fc878e15fc1' =>  7,
                 '463775dc334cfa60b5ed7c4fe33554c1' =>  8,
                 'f510586247c31eb9054f4222107ba1e2' =>  9,
                 '8378a75600cffe01139587a6c420f74a' => 10,
                 'b32164f4d74bde557e9bdf11f377a236' => 11,
                 '12f3c0449358c3a90007cd65ddcbf776' => 12,
                 '6e31c18ead5c22b722848a139100bfae' => 13,
                 '1dc21f13bb2f2c9798a4899adfa3f13c' => 14,
                 '3f735b5c359b4f7d71e0c68cf3301732' => 15,
                 'd0e304166327f9d078a93cf853291a3d' => 16,
                 '7277b86b31ccd3afcefed6810785eef0' => 17,
                 '1fca7e58ceb24f40dfd5a43dca70b31c' => 18,
                 'd0f154569ecf413aa24862f36ee299dc' => 19,
                 '419f92960eb769a81f8da379357b1bed' => 20,
                 '15fef5e5729c8cd73befa71b206c29b2' => 21,
                 '2aeed2b9eed3dbc12332f809d06c4f19' => 22,
                 '5295a62465926ea43c5a6d0b71127abc' => 23,
                 '528a97e0461ead0be3540386941056c9' => 24,
                 'e8f2de82ad0e230fe3d2db53ceb36c76' => 25,
                 '10e6e4e3ae01fcd2436e8f9853b74b39' => 26,
                 '20e8a3bd4c22576657e94d878d9c1e7d' => 27,
                 );

# Parameters used to translate game events into skill
my $hk =    1.0;  # Human kill points
my $bk =    0.2;  # Bot kill points
my $sk =   -0.2;  # Spawn kill points
my $tk =   -2.0;  # Team kill points
my $fa =    2.0;  # Flag attack points
my $fc =   10.0;  # Flag capture (CTF) points
my $lb =    1.1;  # Local bonus multiplier for players with key hashes in localKeys
my $mf = 1000.0;  # Generic multipler to make points have a nice value

# Initialize the parser
my $parser = XML::Parser::PerlSAX->new( Handler => bfHandler->new );

my $logFile = shift @ARGV;

die "Log file can't be read: $logFile" if not -r $logFile;
if ( $logFile =~ /ev_(\d+)-(\d{4})(\d{2})(\d{2})_(\d{2})(\d{2})\..+/ ) {
    print "Logfile stamped as:\n";
    print "  Server on port $1\n";
    print "  Log started $3/$4/$2 $5:$6\n\n";
}
my $baseTime = 0;  # In real life, set this from time encoded in file name


print "Beginning parse. . .\n";
$settings{baseTime} = $baseTime;
$parser->parse(Source => {SystemId => $logFile});
print "\nParse complete!\n\n";


print "\nGAME DATA:\n";
my $duration = $settings{roundEndTime} - $settings{roundInitTime};
print "            Server Name: $settings{'server name'}\n";
print "                    Mod: $settings{modid}\n";
print "                    Map: $settings{map}\n";
print "                   Mode: $settings{'game mode'}\n";
print "          Game duration: ", int($duration/60), ":", $duration%60, "\n";
print "   Final Tickets Team 1: $settings{finalTicketsTeam1}\n";
print "   Final Tickets Team 2: $settings{finalTicketsTeam2}\n";
print "           Victory Type: $settings{victoryType}\n";

print "\nHUMAN PLAYERS WE SAW IN GAME:\n\n";
print "                         Sc HKs BKs SKs TKs Dth Flg CTF  Alive Stn   Points\n";
for (my $i=0; $i<@players; $i++) {
    my $alive = $players[$i]{aliveTime};
    my $localPC = $localKeys{ $players[$i]{keyHash} };
    
    my $points = 0;
    if ($alive) {
        $points = ( $hk * $players[$i]{humanKills} +
                    $bk * $players[$i]{botKills}   +
                    $sk * $players[$i]{sks}        +
                    $tk * $players[$i]{tks}        +
                    $fa * $players[$i]{flags}      +
                    $fc * $players[$i]{CTF} )
                  * $mf / $alive;
        $points *= $lb if defined $localPC;
    }

    printf "%23s %3d %3d %3d %3d %3d %3d %3d %3d %3d:%02d  %2s %8.2f\n",
        $players[$i]{name},
        $players[$i]{score},
        $players[$i]{humanKills},
        $players[$i]{botKills},
        $players[$i]{sks},
        $players[$i]{tks},
        $players[$i]{deaths},
        $players[$i]{flags},
        $players[$i]{CTF},
        int($alive/60), $alive%60,
        $localPC,
        $points;
}

print "\n\nVEHICLES WE SAW DESTROYED IN GAME:\n";
for my $key (keys %vehicles) {
    print "  * ", $key, " (", $vehicles{$key}, " times)\n";
}

my $elapsed = tv_interval($startProgram);
print "\nParser run time: $elapsed seconds.\n";

exit;

#######################################################################
#######################################################################
# PART 2: Handlers for SAX Events
#######################################################################
#######################################################################

package bfHandler;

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
    
    if    ($elName eq 'bf:nonprint')        {endNonPrint();}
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
}
#######################################################################
#######################################################################
# Handle bf:log start tag
sub startLog {
    my $attributes = pop;

    die "Invalid BF1942 XML log structure" if $elementStack[-2] ne "TOPLEVEL";
    die "Improper BF1942 XML log format" if $attributes->{version} ne '1.1';
    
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
    $settings{logStartTime} = $attributes->{timestamp} + $baseTime;
    return;
}
#######################################################################
# Handle bf:round end tag
sub endRound {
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
    $currentTime  = $attributes->{timestamp} + $baseTime;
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
    # Note that if the parameter is a coordinate, we save BOTH the
    # "vec3" string (for use as a hash key) as well as the individual
    # X/Y/Z coordinates
    $parameters{$currentName} = $currentChars;
    
    if ($currentType eq 'vec3') {
        my ($x, $y, $z) = split /\//, $currentChars;
        $parameters{$currentName.'_x'} = $x;
        $parameters{$currentName.'_y'} = $y;
        $parameters{$currentName.'_z'} = $z;
    }

    return;
}
#######################################################################
#######################################################################
# Handle bf:roundstats start tag
sub startStats {
    my $attributes = pop;
    $settings{roundEndTime} = $attributes->{timestamp} + $baseTime;
    
    # Clean up aliveTime for anyone still alive at end of round
    for my $player (keys %pid2upid) {
        if ($spawnTime{$player}) {
            $players[ $pid2upid{$player} ]{aliveTime} +=
                $currentTime - $spawnTime{$player};
        }
    }
    
    return;
}
#######################################################################
# Handle bf:roundstats end tag
sub endStats {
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
    $settings{roundInitTime} = $currentTime;
    foreach my $key (keys %parameters) {
        $settings{$key} = $parameters{$key};
    }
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
        if ($players[$i]{name} eq $newPlayerName) {
                print "Saw ", $newPlayerName, " reenter the game.\n";
                $newPlayer = 0;
                $players[$i]{name} = $newPlayerName;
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
                        CTF        => 0,  # CTF flags captured
                        points     => 0,  # Skill points earned
                        aliveTime  => 0,  # Time played in game
                        };
        $pid2upid{$newPlayerID} = @players - 1;
    }
    
    $humansOnTeam[$newPlayerTeam]++;
    
    printTime($currentTime);
    print "$newPlayerName created. (Player $newPlayerID)\n";
    
    return;
}
#######################################################################
# Note: This event needs work.  It should check to see whether the
# keyHash received matches a previously seen player, and, if so,
# it should change @players and %pid2upid to reflect that fact.
sub eventPlayerKeyHash {

    my $player = $parameters{player_id};
    my $upid = $pid2upid{$player};
    
    $players[$upid]{keyHash} = $parameters{keyhash};
    
    return;
}
#######################################################################
sub eventSpawnEvent {
    my $player = $parameters{player_id};
    $spawnTime{$player} = $currentTime;
    
    if ($player < 150) {  # Human player
        my $upid = $pid2upid{$player};
        $players[$upid]{team} = $parameters{team};
    }
    else {  # Robot player
        if (not defined $bots{$player}) {
            $bots{$player} = $parameters{team};
            $botsOnTeam[ $parameters{team} ]++;
        }
    }
    return;
}
#######################################################################
sub eventReSpawnEvent {
    my $player = $parameters{player_id};
    $spawnTime{$player} = $currentTime;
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
    $vehicles{ $parameters{vehicle} } += 1;
    return;
}
#######################################################################
sub eventScoreEvent {
    my $player     = $parameters{player_id};
    my $playerUpid = $pid2upid{$player};
    my $victim     = $parameters{victim_id};
    my $victimUpid = $pid2upid{$victim};
    my $scoreType  = $parameters{score_type};
    
    if ($scoreType eq 'Kill') {
        $players[$victimUpid]{deaths}++ if defined $victimUpid;
        if (defined $playerUpid) {
            $players[$playerUpid]{kills}++;
            $players[$playerUpid]{score}++;
            if ($currentTime - $spawnTime{$victim} < $safeTime) {
                $players[$playerUpid]{sks}++;
            }
            else {
                if (defined $victimUpid) { $players[$playerUpid]{humanKills}++; }
                else                     { $players[$playerUpid]{botKills}++;   }
            }
        }
        $players[$playerUpid]{humanKills}++ if (defined $playerUpid) and (defined $victimUpid);
    }
    elsif ($scoreType eq 'TK') {
        $players[$playerUpid]{tks}++      if defined $playerUpid;
        $players[$playerUpid]{score} -= 2 if defined $playerUpid;
    }
    elsif ($scoreType eq 'DeathNoMsg') {
        if (defined $playerUpid) {
            #die "DeathNoMsg with no prior spawn at $currentTime"
            #    if $players[$playerUpid]{lastspawn} == 0;
            $players[$playerUpid]{aliveTime} +=
                $currentTime - $spawnTime{$player};
        }
        $spawnTime{$player} = 0;
    }
    elsif ($scoreType eq 'Death') {
        if (defined $playerUpid) {
            $players[$playerUpid]{deaths}++;
            #die "Death with no prior spawn at $currentTime"
            #    if not $spawnTime{$player};
            $players[$playerUpid]{aliveTime} +=
                $currentTime - $spawnTime{$player};
        }
        $spawnTime{$player} = 0;
    }
    elsif ($scoreType eq 'Attack') {
        $players[$playerUpid]{flags}++    if defined $playerUpid;
        $players[$playerUpid]{score} += 2 if defined $playerUpid;
    }
    elsif ($scoreType eq 'FlagCapture') {
        $players[$playerUpid]{CTF}++       if defined $playerUpid;
        $players[$playerUpid]{score} += 10 if defined $playerUpid;
    }
    else {
        print "*** UNRECOGNIZED SCORE TYPE: $scoreType ***\n";
    }

    return;
}
#######################################################################
sub eventSetTeam {
    my $player = $parameters{player_id};
    return if $player > 150;
    my $upid = $pid2upid{ $parameters{player_id} };
    $players[$upid]{team} = $parameters{team};
    
    my $newTeam = $parameters{team};
    $humansOnTeam[$newTeam]++;
    $humansOnTeam[ 3 - $newTeam ]--;
    
    printTime($currentTime);
    print "Player ", $players[$upid]{name}," changed teams.\n";
    return;
}
#######################################################################
sub eventChangePlayerName {
    my $upid = $pid2upid{ $parameters{player_id} };
    printTime($currentTime);
    print "Player ", $players[$upid]{name}," changed name to ",
        $parameters{name}, "\n";
    $players[$upid]{name} = $parameters{name};
    return;
}
#######################################################################
sub eventDestroyPlayer {
    my $pid = $parameters{player_id};
    if ($pid < 150) {  # Human
        my $upid = $pid2upid{$pid};
        
        $humansOnTeam[ $players[$upid]{team} ]--;
        
        printTime($currentTime);
        print $players[$upid]{name}, " destroyed. (Player $pid)\n";
        delete $pid2upid{$pid};
    }
    else {  # Robot
        $botsOnTeam[ $bots{$pid} ]--;
        delete $bots{$pid};
    }
}
#######################################################################
sub eventDisconnectPlayer {
    my $pid = $parameters{player_id};
    my $upid = $pid2upid{$pid};
    printTime($currentTime);
    print $players[$upid]{name}, " disconnected.\n";
    return;
}
#######################################################################
sub eventBeginMedPack {
}
#######################################################################
sub eventEndMedPack {
}
#######################################################################
sub eventChat {
    printTime($currentTime);
    my $upid = $pid2upid{ $parameters{player_id} };
    print $players[$upid]{name}, " said: ", $parameters{text},"\n";
    return;
}
#######################################################################
sub eventRadioMessage {
    my $msg = $parameters{message};
    printTime($currentTime);
    if ($radioMessage{$msg}) {
        my $sender = $parameters{player_id};
        if ($sender > 150) {
            print "Robot ";
        }
        else {
            print "Player ", $players[ $pid2upid{$sender} ]{name}, " ";
        }
        print "radios: ", $radioMessage{$msg}, "\n";
    }
    else {
        print "UNKNOWN RADIO MESSAGE #$msg\n" if not $radioMessage{$msg};
    }
    return;
}
#######################################################################
sub eventRestartMap {
    printTime($currentTime);
    print "*** RESTART MAP EVENT\n";
    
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
    #printf '%3d:%02d.%02d - ', $min, $sec, $frac;
    printf '%3d:%02d.%02d (%2d/%2d %2d/%2d) - ',
        $min, $sec, $frac, $humansOnTeam[1], $botsOnTeam[1], $humansOnTeam[2], $botsOnTeam[2];
    return;
}
