#!/usr/local/ActivePerl-5.8/bin/perl -w

use SOAP::Lite;

my $soap = SOAP::Lite
    -> uri('http://xxx.net/Temperatures')
    -> proxy('http://louie:8012');

#my $param = SOAP::Data->name('cTemp' => 37.5);
#my $result = $soap->c2f($param)->result;
#print $result;

#print $soap
#    -> c2f(37.5)
#    -> result;

#my $result = $soap->c2f({cTemp => 22.1},{xyz => 5.2})->result;
#print $result;

#print $soap->c2f(SOAP::Data->name('one' => 20)->type('float'),
#                 SOAP::Data->name('two' => 30))
#            ->result;

  my $a = 10;
  my $b = SOAP::Data->name('xyz' => 12);
  $result = $soap->mymethod($a, $b);
  print "a=$a, b=$b\n";
print $result;
