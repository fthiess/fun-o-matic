#!/usr/bin/perl -w
use strict;

# Piece to scan a directory, processing new files as they are found

my $directory = 'samples/Sun'; # Directory to be scanned
my $historyFile = 'bfXML-history.log';

my %history;
my @readyFiles;

my $file;
 
opendir(DIR, $directory) or die "Can't open $directory: $!";

if (-f "$directory/$historyFile") {
    open HIST, "+<$directory/$historyFile" or die "Can't open $directory/$historyFile: $!";
    while ($file = <HIST>) {
        chomp $file;
        $history{$file} = 1;
    }
}
else {
    open HIST, ">$directory/$historyFile" or die "Can't open $directory/$historyFile: $!";
}

HIST->autoflush(1);  # To prevent re-parsing files if we crash while working

while (defined($file = readdir(DIR))) {
    next if not $file =~ /ev_\d+-\d{4}\d{2}\d{2}_\d{2}\d{2}\.(z?xml)/;
    next if $history{$file};
    push @readyFiles, $file;
}

    #print "Processing $file\n";
    #$history{$file} = 1;
    #print HIST "$file\n";

close HIST;
closedir(DIR);
