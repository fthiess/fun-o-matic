#!/usr/bin/perl -w
use strict;

use Crypt::CBCeasy qw(Rijndael);
use Crypt::Rijndael;
use MIME::Base64;

my ($plain, $encrypted, $decrypted, $key, $b64);


$key = $ARGV[0];
print "Key = $key\n\n";

$plain = $ARGV[1];
print "Plain text:\n-----\n$plain\n-----\n\n";

$b64 = encode_base64(Rijndael::encipher($key, $plain));
print "Encrypted text:\n-----\n$b64-----\n\n";

$decrypted = Rijndael::decipher($key, decode_base64($b64));
print "Decrypted text:\n-----\n$decrypted\n-----\n";
