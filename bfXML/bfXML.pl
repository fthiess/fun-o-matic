#!/usr/bin/perl -w
use strict;

use XML::Parser::PerlSAX;

my @elementStack;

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
# Handle a start-of-element event
sub start_element {
    my ($self, $properties) = @_;
    my $elName = $properties->{Name};
    my %elAttr = $properties->{Attributes};
    print "Start of $elName\n";
}

#######################################################################
# Handle an end-of-element event
sub end_element {
    my ($self, $properties) = @_;
    my $elName = $properties->{Name};
}

#######################################################################
# Handle a characters event
sub characters {
    my ($self, $properties) = @_;
    my $data = $properties->{Data};
}
