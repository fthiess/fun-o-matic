#!/usr/bin/perl -w
use strict;

use Time::Local;

my $parameter = shift;

if (-f $parameter) {
    parseFile($parameter);
}
elsif (-d $parameter) {
    opendir(DIR, $parameter) or die "Can't open directory $parameter";
    while (defined (my $file = readdir(DIR))) {
        next if $file =~ /^\.\.?$/;
        parseFile($parameter.'/'.$file);  # Note: no recursion yet!
    }
}
else { die "Usage: pbScan <file or directory>"; }

exit;


sub parseFile {
    my $pbLogFile = shift;

    open PBFILE, $pbLogFile or die "Can't read file $pbLogFile";
    
    while (<PBFILE>) {
        next if not /\[(\d{2})\.(\d{2})\.(\d{4}) (\d{2}):(\d{2}):(\d{2})\] Player GUID Computed (\w{32})\(.+\) (\d+.\d+.\d+.\d+):\d+ (\S+)/;
        my $timestamp = timelocal($6, $5, $4, $2, $1-1, $3-1900);
        my $guid      = $7;
        my $ip        = $8;
        my $name      = $9;
        if (not $ip =~ /^67.154.136./) {   # Only process non-local players
            printf "%32s  %-15s  %-23s\n", $guid, $ip, $name;
        }
    }
    
    close PBFILE;
    
    return;
}
