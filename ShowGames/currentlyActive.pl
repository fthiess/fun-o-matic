#!/usr/local/ActivePerl-5.8/bin/perl

use strict;
use FindBin;

my ($sec,$min,$hour,$mday,$mon,$year,$wday,$yday,$isdst) =
                                                    localtime(time);
++$mon;
$year += 1900;

my $repositoryDir = $FindBin::Bin;
my $csvFileName = sprintf("%s/usage_%4d_%d.csv", $repositoryDir, $year, $mon);


my $infile = open(INFILE, "<$csvFileName");

# only read the last 8K to avoid wading needlessly through long file
seek(INFILE, -8192, 2);
# toss partial line
<INFILE>;

my $unitsActiveToday;
my $unitIsActive = 0;
my ($lastDate, $lastStation);
my $station;

while (<INFILE>)
{
    ($station) = m{(Station [^,]*)};

    # new station? count availability for previous station
    if ($station ne $lastStation)
    {
        $unitsActiveToday += $unitIsActive;

        $lastStation = $station;
        $unitIsActive = 0;
    }

    m{[^,]*,[^,]*,([^,]*),([^,]*),([^,]*),([^,]*),};
    my ($umon, $umday, $uhour, $umin) = ($1, $2, $3, $4);
    my $udate = sprintf "%02d/%02d %02d:%02d", $umon, $umday, $uhour, $umin;

    if ($udate ne $lastDate)
    {
        $unitsActiveToday = 0;
        $lastDate = $udate;
    }

    # exclude the usual non-standard apps
    if ($_ !~ m{Inactive|Maintenance|helpsvc|cygrunsrv|pdkdebug|inetd|UMGR32|ctfmon}i)
    {
        if ($_ !~ m{explorer.exe}i)
        {
            $unitIsActive = 1;
        }
    }
}

# end of file, add last station, if available
$unitsActiveToday += $unitIsActive;

print "$unitsActiveToday";

# Save the count information to a log file

open(LOG, ">>/var/log/spy/spyCS.log");
print LOG time(),":$unitsActiveToday\n";
close(LOG);
