#!/usr/local/ActivePerl-5.8/bin/perl -w

# The purpose of this test server and its accompanying test client
# is to illustrate how to pass and return RPC parameters via SOAP
# in the ways that are most useful to implementing csaAgent.
# FJT 11 Jan 2004


use SOAP::Transport::HTTP;


my $daemon = SOAP::Transport::HTTP::Daemon
  -> new (LocalPort => 8012)
  -> dispatch_to('TestClass')
  -> handle;



package TestClass;

use base qw(SOAP::Server::Parameters);

use Data::Dumper;

my ($envelope, $argshash);


# Test 1: Receive several named parameters from client
# Test 2: Return several named parameters to client

sub testMethod1 {

    print "*** testMethod1 invoked.\n";

    $envelope = pop;
    $argshash = $envelope->method;
    my $one   = $argshash->{'one'};
    my $two   = $argshash->{'two'};
    my $three = $argshash->{'three'};
#    my($one, $two, $three) = @{pop->method}{qw(one two three)};

    print "one=$one, two=$two, three=$three\n";

    return SOAP::Data->type('int')   ->name('alpha' => 100),
           SOAP::Data->type('string')->name('beta'  => 'The rain in Spain'),
           SOAP::Data->type('int')   ->name('gamma' => 100)
           ;
}


# Test 3: Receive a named list of items from client
# Test 4: Return a named list of items to client

sub testMethod2 {
    print "*** testMethod2 invoked.\n";

    $envelope = pop;
    $argshash = $envelope->method;
    my $array = $argshash->{'blurb'};
    print "Value of array received from client:\n";
    print Dumper($array);

    return SOAP::Data->name('fred' => [
                 SOAP::Data->type('float' => 10),
                 SOAP::Data->type('int' => 20),
                 SOAP::Data->type('string' => 'Greetings'),
                 ]);
}


# Test 5: Send a hash to the client as a named list, with the keys being
# the names of elements in the list

sub testMethod3 {
    print "*** testMethod3 invoked.\n";
    my %testHash = (
		    "myKey1" => "value1",
		    "myKey2" => "value2",
		    "myKey3" => "value3"
		    );

    return SOAP::Data->name('myNamedHash' => \%testHash);
#    return \%testHash;
}


# Test 6: Return a SOAP fault to the client

sub testMethod4 {
    print "*** testMethod4 invoked.\n";

    my ($class, $action) =@_;
    if ($action) {die "Custom SOAP Fault";}
    return 1;
}

