#!/usr/bin/perl -w
use strict;

use Win32;
use Win32::API;

Win32::API::Struct->typedef('LASTINPUTINFO', qw(
                                UINT cbSize;
                                DWORD dwTime;
                            ));

Win32::API->Import('user32', 'BOOL GetLastInputInfo (LASTINPUTINFO plii)')
    or die "Failed to import GetLastInputInfo";

my $inputInfo = Win32::API::Struct->new('LASTINPUTINFO');
$inputInfo->{cbSize} = $inputInfo->sizeof;

GetLastInputInfo($inputInfo);
my $lastInput = $inputInfo->{dwTime};

print "lastInput was at $lastInput\n";

my $timeNow = Win32::GetTickCount();

print "timeNow is $timeNow\n";

print "Seconds since last input: ", ($timeNow - $lastInput)/1000, "\n";
