#!/usr/bin/perl -w
use strict;

use XML::Parser::PerlSAX;

# Variables to track parse state
my @elementStack = ('TOPLEVEL');

my $currentTime;
my $currentName;
my $currentType;
my $currentChars;
my $currentEvent;

my %settings;
my %parameters;

# Dispatch table for end of event tag
my %dispatchEvent = (roundInit        => \&bfHandler::eventRoundInit,
                     createPlayer     => \&bfHandler::eventCreatePlayer,
                     playerKeyHash    => \&bfHandler::eventPlayerKeyHash,
                     spawnEvent       => \&bfHandler::eventSpawnEvent,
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
                    );

# Initialize the parser
my $parser = XML::Parser::PerlSAX->new( Handler => bfHandler->new );

my $logFile = shift @ARGV;
my $baseTime = 0;  # In real life, set this from file name

print "Beginning parse. . .\n";
$settings{baseTime} = $baseTime;
$parser->parse(Source => {SystemId => $logFile});
print "Parse complete!\n";

print "Here's what we got:\n";
foreach my $key (keys %settings) {
    print $key, " = ", $settings{$key}, "\n";
}

exit;

#######################################################################
#######################################################################
#######################################################################

package bfHandler;

#######################################################################
# Initialize the handler package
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

    if    ($elName eq 'bf:log')     {startLog($elAttr);}
    elsif ($elName eq 'bf:round')   {startRound($elAttr);}
    elsif ($elName eq 'bf:server')  {startServer($elAttr);}
    elsif ($elName eq 'bf:setting') {startSetting($elAttr);}
    elsif ($elName eq 'bf:event')   {startEvent($elAttr);}
    elsif ($elName eq 'bf:param')   {startParam($elAttr);}
    #else                            {die "Unrecognized start tag: $elName";}
    
    return;
}

#######################################################################
# Handle an end-of-element event
sub end_element {
    my ($self, $properties) = @_;
    my $elName = $properties->{Name};
    
    die "XML Error: closing tag doesn't match opening tag" if $elName ne $elementStack[-1];
    
    if    ($elName eq 'bf:log')     {endLog();}
    elsif ($elName eq 'bf:round')   {endRound();}
    #elsif ($elName eq 'bf:server')  {endServer();}  # We don't care about these
    elsif ($elName eq 'bf:setting') {endSetting();}
    elsif ($elName eq 'bf:param')   {endParam();}
    elsif ($elName eq 'bf:event') {
        die "Unknown event type $currentEvent" if not defined $dispatchEvent{$currentEvent};
        &{$dispatchEvent{$currentEvent}};
    }
    #else                            {die "Unrecognized end tag: $elName";}
    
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
# Handlers for specific XML elements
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
    $settings{roundTime} = $attributes->{timestamp} + $baseTime;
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
    print "Server tag\n";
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
    if ($currentType eq 'vec3') {
        my ($x, $y, $z) = split /\//, $currentChars;
        $parameters{$currentName.'_x'} = $x;
        $parameters{$currentName.'_y'} = $y;
        $parameters{$currentName.'_z'} = $z;
    }
    else {
        $parameters{$currentName} = $currentChars;
    }
    return;
}
#######################################################################
#######################################################################
#######################################################################
# Handlers for specific in-game events
#######################################################################
sub eventRoundInit {
    $settings{initTime} = $currentTime;
    foreach my $key (keys %parameters) {
        $settings{$key} = $parameters{$key};
    }
    return;
}
#######################################################################
sub eventCreatePlayer {
}
#######################################################################
sub eventPlayerKeyHash {
}
#######################################################################
sub eventSpawnEvent {
    print "We have a spawn event with parameters:\n";
    foreach my $key (keys %parameters) {
        print "$key = ",$parameters{$key},"\n";
    }
    return;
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
}
#######################################################################
sub eventSetTeam {
}
#######################################################################
sub eventChangePlayerName {
}
#######################################################################
sub eventDestroyPlayer {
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
}
#######################################################################
sub eventRadioMessage {
}
#######################################################################
