#!/usr/bin/perl -w
use strict;

use Win32::API;

Win32::API->Import("user32", 'BOOL BlockInput(BOOL in)' );

my $block = BlockInput(1);
print "Keyboard/mouse locked (block returned $block)\n";

sleep 10;

my $unblock = BlockInput(0);

print "Keyboard and mouse unlocked (block returned $unblock)\n";

 
