#!/usr/bin/perl -w
use strict;

use Win32::API;

Win32::API->Import("kernel32", "LONG Beep (LONG freq, LONG duration)")
    or die "Failed to import beep";
    
Beep($ARGV[0],$ARGV[1]);

exit;

