#!/usr/bin/perl
#/usr/local/ActivePerl-5.8/bin/perl

use strict;
use FindBin;

my $repositoryDir = $FindBin::Bin;
my $csvFileName = sprintf("%s/usage.csv", $repositoryDir);


my $infile = open(INFILE, "<$csvFileName");

my $unitsAvailableToday;
my $unitIsAvailable = 0;
my ($lastDate, $lastStation);

while (<INFILE>)
{
    my ($station) = m{(Station [^,]*)};

    # new station? count availability for previous station
    if ($station ne $lastStation)
    {
        $unitsAvailableToday += $unitIsAvailable;

        $lastStation = $station;
        $unitIsAvailable = 0;
    }

    my ($umon, $umday, $uhour, $umin) = 
        m{[^,]*,[^,]*,([^,]*),([^,]*),([^,]*),([^,]*),};

    my $udate = sprintf "%02d/%02d %02d:%02d", $umon, $umday, $uhour, $umin;

    if ($udate ne $lastDate)
    {
        $unitsAvailableToday = 0;
        $lastDate = $udate;
    }

    # exclude the usual non-standard apps
    if ($_ !~ 
        m{Off|Maintenance|helpsvc|cygrunsrv|pdkdebug|mdm|sshd|inetd|UMGR32|ctfmon}i)
    {
        if ($_ =~ m{explorer.exe}i)
        {
            $unitIsAvailable = 1;
        }
    }
}

# end of file, add last station, if available
$unitsAvailableToday += $unitIsAvailable;

print "$unitsAvailableToday\n";
