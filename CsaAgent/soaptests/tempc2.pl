#!/usr/local/ActivePerl-5.8/bin/perl -w

use SOAP::Lite;

my $soap = SOAP::Lite
    -> uri('http://xxx.net/Temperatures')
    -> proxy('http://localhost:8012');

#print $soap
#    -> c2f(37.5)
#    -> result;

my %answer = $soap -> complex() -> paramsout;

my $first = $answer{"first"};
my $second = $answer{"second"};

print "first: $first\n";
print "second: $second\n";
