#!/usr/local/ActivePerl-5.8/bin/perl -w

# The purpose of this test client and its accompanying test server
# is to illustrate how to pass and return RPC parameters via SOAP
# in the ways that are most useful to implementing csaAgent.
# FJT 11 Jan 2004

use SOAP::Lite;
use Data::Dumper;

my $response;

my $soap = SOAP::Lite
    -> uri('http://cyberscapearena.com/TestClass')
    -> proxy('http://louie:8012');
    
# Test 1: Send a several named/typed parameters to server
# Test 2: Receive several named/typed parameters from the server

if ($ARGV[0]==1) {
    print "*** Starting Test Group 1\n";
    
    $response = $soap->testMethod1(
                            SOAP::Data->type('float') ->name('one'   => 20),
                            SOAP::Data->type('float') ->name('two'   => 30),
                            SOAP::Data->type('string')->name('three' => "This is a test")
                            );
    
    my $arghash = $response->method;
    my $alpha = $arghash->{'alpha'};
    my $beta  = $arghash->{'beta'};
    my $gamma = $arghash->{'gamma'};
    # Alternative, short-form to receive named arguments
    #my ($alpha, $beta, $gamma) = @{$response->method}{qw(alpha beta gamma)};
    
    print "alpha=$alpha, beta=$beta, gamma=$gamma\n";
    
    print "*** Test Group 1 finished\n";
}


# Test 3: Send a named list of items to the server
# Test 4: Receive a named list of items from the server

elsif ($ARGV[0]==2) {
    print "*** Starting Test Group 2\n";
    
# Send an unnamed array of intuitively-typed items
#    $response = $soap->testMethod2( [1, 2, 3] );
# Send a named array of intuitively-typed items
#    $response = $soap->testMethod2(SOAP::Data->name('blurb' => [1, 2.1, 'Hi there']));
# Send a named array of explicitly-typed items
    $response = $soap->testMethod2(SOAP::Data->name('blurb' =>
                        [
                        SOAP::Data->type('string'=> '12'),
                        SOAP::Data->type('string'=> 'Hi there'),
                        SOAP::Data->type('string'=> '2.4')
                        ]
                        ));
    my $array = @{$response->method}{fred};
    
    print "Value of array received from server:\n";
    print Dumper($array);
    
    print "*** Test Group 2 finished\n";
}


# Test 5: Receive a hash as a named list from the server, with the keys being
# the names of elements in the list

elsif ($ARGV[0]==3) {
    print "*** Starting Test Group 3\n";

    $response = $soap->testMethod3;
    
    print "Value of hash received from server:\n";
    print Dumper($response);
    
    print "*** Test Group 3 finished\n";
}

# Test 6: Receive a hash as a named list from the server, with the keys being
# the names of elements in the list

elsif ($ARGV[0]==4) {
    print "*** Starting Test Group 4\n";

    $response = $soap->testMethod4($ARGV[1]);

    if ($response->fault) {
        print "Received SOAP Fault from server: ", $response->faultstring, "\n";
    }
    else {print "No SOAP fault received.\n";}

    print "*** Test Group 4 finished\n";
}

# No more tests

else {
    print "Didn't recognize number of Test Group to execute.\n";
}






