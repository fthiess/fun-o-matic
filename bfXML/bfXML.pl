#!/usr/bin/perl -w
use strict;

use XML::Parser::PerlSAX;

my @elementStack;
my $inElement;

# initialize the parser
#
my $parser = XML::Parser::PerlSAX->new(Handler => bfHandler->new);
my $file = shift @ARGV;

print "Beginning parse. . .\n";
$parser->parse(Source => {SystemId => $file});
print "Parse complete!\n";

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
    my %elAttr = $properties->{Attributes};
    
    print "     Attributes:\n";
    foreach my $key (%elAttr) {
                                 
    
    push @elementStack, $elName;
    $inElement = $elName;
    
    if    ($elName eq 'bf:log')     {startLog(%elAttr);}
    elsif ($elName eq 'bf:round')   {startRound(%elAttr);}
    elsif ($elName eq 'bf:server')  {startServer(%elAttr);}
    elsif ($elName eq 'bf:setting') {startSetting(%elAttr);}
    elsif ($elName eq 'bf:event')   {startEvent(%elAttr);}
    elsif ($elName eq 'bf:param')   {startParam(%elAttr);}
    #else                            {die "Unrecognized start tag: $elName";}
    
    return;
}

#######################################################################
# Handle an end-of-element event
sub end_element {
    my ($self, $properties) = @_;
    my $elName = $properties->{Name};
    
    #die "Ill-formated XML" if pop @elementStack;
    
    if    ($elName eq 'bf:log')     {endLog();}
    elsif ($elName eq 'bf:round')   {endRound();}
    elsif ($elName eq 'bf:server')  {endServer();}
    elsif ($elName eq 'bf:setting') {endSetting();}
    elsif ($elName eq 'bf:event')   {endEvent();}
    elsif ($elName eq 'bf:param')   {endParam();}
    #else                            {die "Unrecognized end tag: $elName";}
    
    return;
}

#######################################################################
# Handle a characters event
sub characters {
    my ($self, $properties) = @_;
    my $data = $properties->{Data};
}

#######################################################################
# Subs to handle specific XML elements
#######################################################################
#######################################################################
# Handle bf:log start tag
sub startLog {
    my ($self, %attributes) = @_;
    print "Log tag, version is: ", $attributes{version}, "\n";
}
#######################################################################
# Handle bf:log end tag
sub endLog {
}
#######################################################################
#######################################################################
# Handle bf:round start tag
sub startRound {
    my ($self, %attributes) = @_;
    print "Round tag, timestamp is: ", $attributes{timestamp}, "\n";
}
#######################################################################
# Handle bf:round end tag
sub endRound {
}
#######################################################################
#######################################################################
# Handle bf:server start tag
sub startServer {
    my ($self, %attributes) = @_;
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
    my ($self, %attributes) = @_;
    print "Setting tag, name: ", $attributes{name}, "\n";
}
#######################################################################
# Handle bf:setting end tag
sub endSetting {
}
#######################################################################
#######################################################################
# Handle bf:event start tag
sub startEvent {
    my ($self, %attributes) = @_;
    print "Event tag, name: ", $attributes{name}, "timestamp: ", $attributes{timestamp}, "\n";
}
#######################################################################
# Handle bf:event end tag
sub endEvent {
}
#######################################################################
#######################################################################
# Handle bf:param start tag
sub startParam {
    my ($self, %attributes) = @_;
    print "Param tag, name: ", $attributes{name}, "\n";
}
#######################################################################
# Handle bf:param end tag
sub endParam {
}
#######################################################################
#######################################################################
