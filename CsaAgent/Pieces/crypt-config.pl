#!/usr/bin/perl -w
use strict;

use Crypt::CBCeasy qw(Rijndael);
use Crypt::Rijndael;
use MIME::Base64;

my (%config, %newConfig, $param, $value);

my $key = "some arbitrary key";

#######################################################################
# Read a plain-text config file into %config
#######################################################################
my $myDir = qx/cd/;
chop $myDir;
my $fileBase = $myDir."/csa.cfg";

open CONFIG, $fileBase;

while (<CONFIG>) {
    chomp;
    s/#.*//; s/^\s+//; s/\s+$//;  # clear whitespace & comments
    next unless length;
    ($param, $value) = split(/\s*=\s*/, $_, 2);
    $config{$param} = $value;
}

print "We've read the following configuration:\n";
while (($param, $value) = each(%config)) {
    print "$param = $value\n";
}

close CONFIG;

#######################################################################
# Change some parameters
#######################################################################
$config{'newParam'} = 50;
$config{'newParam2'} = "Some meaningless string";

#######################################################################
# Write encrypted config file
#######################################################################
my $plainText ="";
while (($param, $value) = each(%config)) {
    $plainText .= $plainText."$param = $value\n";
}

my $cypherText = encode_base64( Rijndael::encipher($key, $plainText) );

open CRYPT, ">".$fileBase.".crypt";
print CRYPT $cypherText;
close CRYPT;

#######################################################################
# Read encrypted file into new hash
#######################################################################
open CRYPT, $fileBase.".crypt";
#my $cryptText ="";
#while (<CRYPT>) {
#    $cryptText .= $cryptText.$_;
#}
#close CRYPT;

local($/)

#my $newPlainText = Rijndael::decipher( $key, decode_base64($cryptText) );

my $newPlainText = Rijndael::decipher( $key, decode_base64(<CRYPT>) );
print "NEW ENCRYPTED FILE CONTENTS:\n$newPlainText";

#while (<CONFIG>) {
#    chomp;
#    s/#.*//; s/^\s+//; s/\s+$//;  # clear whitespace & comments
#    next unless length;
#    ($param, $value) = split(/\s*=\s*/, $_, 2);
#    $newConfig{$param} = $value;
#}
#
#print "We've read the following NEW configuration from the ENCRYPTED file:\n";
#while (($param, $value) = each(%newConfig)) {
#    print "$param = $value\n";
#}
