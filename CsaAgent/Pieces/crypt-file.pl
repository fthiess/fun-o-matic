#!/usr/bin/perl -w
use strict;

use Crypt::CBCeasy qw(Rijndael);
use Crypt::Rijndael;
use MIME::Base64;

my $key;
my ($filePlain, $fileCrypt, $fileOut);

$key = $ARGV[0];
$filePlain = $ARGV[1];
$fileCrypt = $ARGV[1].".crypt";
$fileOut = $ARGV[1].".out";

open (IN, $filePlain);
open (CRYPT, ">".$fileCrypt);

local($/) = undef;  # slurp so we evenly fill base64 lines

print CRYPT encode_base64(Rijndael::encipher($key, <IN>));

close IN;
close CRYPT;


open (CRYPT, $fileCrypt);
open (OUT, ">".$fileOut);

print OUT Rijndael::decipher($key, decode_base64(<CRYPT>));

close CRYPT;
close OUT;
