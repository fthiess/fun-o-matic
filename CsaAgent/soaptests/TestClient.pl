#!/usr/local/ActivePerl-5.8/bin/perl -w

use SOAP::Lite;

my $soap = SOAP::Lite
    -> uri('http://cyberscapearena.com/TestObject')
    -> proxy('http://louie:8012');

# Test 1: Send a several named parameters to server

print "start\n";
print $soap->testMethod1(
                        SOAP::Data->type('float') ->name('one'   => 20),
                        SOAP::Data->type('float') ->name('two'   => 30),
                        SOAP::Data->type('string')->name('three' => "This is a test")
                        )->result;
print "done\n";

# Test 2: Receive several named parameters from the server


# Test 3: Send a named list of items to the server


# Test 4: Receive a named list of items from the server


# Test 5: Receive a hash as a named list from the server, with the keys being
# the names of elements in the list

