#!/usr/bin/perl -w
use strict;

use SOAP::Lite;

$ENV{HTTP_proxy} = "http://localhost:5049/";   # SOAPscope proxy

my $soap = SOAP::Lite
    -> uri('http://cyberscapearena.com/TestObject')
    -> proxy('http://localhost:8012',
             options => {compress_threshold => 5000}
             );
    
my $response = $soap->test(
                           SOAP::Header->name("testHeader" => "hi"),
                           SOAP::Data->name("testValue" => "cool")
                          );

