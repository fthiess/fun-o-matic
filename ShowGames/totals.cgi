#!/usr/bin/perl
#/usr/local/ActivePerl-5.8/bin/perl

use strict;
use CGI qw/:standard/;
use FindBin;
use POSIX qw(mktime);

my $query = new CGI;

# set sutoflush
$| = 1;

my ($sec,$min,$hour,$mday,$mon,$year,$wday,$yday,$isdst) =
                                                    localtime(time);

++$mon;
$year += 1900;

my $csvFileName = $query->param('csv');

if ($csvFileName eq "")
{
    $csvFileName = sprintf("usage_%4d_%d.csv", $year, $mon);
}
else
{
    $csvFileName =~ m{([0-9]{4})_([0-9]{1,2})};
    ($year, $mon) = ($1, $2);
}

print header,
      start_html('Capacity Utilization'),
        h1("Capacity Utilization for $mon/$year");

my $repositoryDir = $FindBin::Bin;
opendir(CSVDIR, $repositoryDir) or die "Unable to open $repositoryDir\n";
my @csvList = sort grep (/[0-9].csv$/, (readdir(CSVDIR)));
close(CSVDIR);

print "<hr width=33% align=left>";
print "<font size=+1>Available Reports:</font><br>\n";

foreach (@csvList)
{
    print "<a href='".$query->url(-full => 1)."?csv=$_'>$_</a>".
          "\&nbsp;\&nbsp;\&nbsp;\n";
}




my $infile = open(INFILE, "<$csvFileName");

my ($minutesUsed, $minutesAvailable, $minutesMaintenance, 
    $minutesNoCharge, $lastStation, $lastDate) = (0, 0, 0, 0, 0, 0);

my (%dayUse, $minutesUsedToday, $minutesAvailableToday);
my (%stationAvailable, %stationUsed);

my ($unitIsUsed, $unitIsAvailable, $unitIsMaintenance, $unitIsNoCharge) = 
    (0, 0, 0, 0);

my $station;
my ($firstSampleTime, $lastSampleTime, $defaultInterval);

# infer first sample duration by setting lastSampleTime to one interval
# earlier than the first, where interval is time between first and second sample
while (<INFILE>)
{
    my ($uyear, $umon, $umday, $uhour, $umin) = 
        m{([^,]*),[^,]*,([^,]*),([^,]*),([^,]*),([^,]*),};

    # project sample time into UNIX epoch minute
    my $thisSampleTime = 
        int(mktime(0, $umin, $uhour, $umday, $umon - 1, $uyear - 1900) / 60); 

    if ($lastSampleTime == 0)
    {
        $lastSampleTime = $thisSampleTime;
    }

    # found second sample time - set default interval
    if ($thisSampleTime != $lastSampleTime)
    {
        $defaultInterval = $thisSampleTime - $lastSampleTime;
        $lastSampleTime = 0;
        last;
    }
}

# rewind INFILE
seek(INFILE, 0, 0);

my $minutesForThisSample;
my %processTotal;


# main loop
while (<INFILE>)
{
    # only process lines having a station (skip inactive marks)
    if (($station) = m{Station ([^,]*)})
    {
        my ($uyear, $umon, $umday, $uhour, $umin) = 
            m{([^,]*),[^,]*,([^,]*),([^,]*),([^,]*),([^,]*),};

        # project sample time into UNIX epoch minute
        my $thisSampleTime = 
           int(mktime(0, $umin, $uhour, $umday, $umon - 1, $uyear - 1900) / 60); 

        my $udate = sprintf "%02d/%02d", $umon, $umday;

        # fake lastSampleTime if we haven't got one yet
        if ($lastSampleTime == 0)
        {
            $minutesForThisSample = $defaultInterval;
            $lastSampleTime = $thisSampleTime - $defaultInterval;
        }

        # calc minutes represented by this sample
        elsif ($thisSampleTime != $lastSampleTime)
        {
            if ($thisSampleTime - $lastSampleTime < 60)
            {
                $minutesForThisSample = $thisSampleTime - $lastSampleTime;
            }
            $lastSampleTime = $thisSampleTime;
        }


        # track process run time
        if (m{\\})
        {
            $_ =~ s/.*://;
            my @input = split /\\/, $_;
            my $processName = "$input[@input - 2]\\$input[@input - 1]";
            $processName =~ tr [A-Z] [a-z];
            if ($processName)
            {
                $processTotal{$processName} += $minutesForThisSample;
            }
        }



        # new station? count used/availability for previous station
        if ($station ne $lastStation)
        {
            if ($unitIsAvailable)
            {
                $minutesAvailable += $minutesForThisSample;
                $minutesAvailableToday += $minutesForThisSample;
                $stationAvailable{$lastStation} += $minutesForThisSample;
            }
            if ($unitIsUsed)
            {
                $minutesUsed += $minutesForThisSample;
                $minutesUsedToday += $minutesForThisSample;
                $stationUsed{$lastStation} += $minutesForThisSample;
            }
            if ($unitIsMaintenance)
            {
                $minutesMaintenance += $minutesForThisSample;
            }
            if ($unitIsNoCharge)
            {
                $minutesNoCharge += $minutesForThisSample;
            }

            $lastStation = $station;
            $station = "";
            ($unitIsUsed, 
             $unitIsAvailable, 
             $unitIsMaintenance, 
             $unitIsNoCharge) = (0, 0, 0, 0);
        }

        if ($udate ne $lastDate)
        {
            if ($lastDate)
            {
                $dayUse{$lastDate} = 
                    [$minutesUsedToday, $minutesAvailableToday];
            }

            $minutesUsedToday = 0;
            $minutesAvailableToday = 0;
            $lastDate = $udate;
        }

        # exclude stations down for maintenance and the usual non-standard apps
        if ($_ !~ 
            m{Off|Maintenance|helpsvc|cygrunsrv|pdkdebug|mdm|sshd|inetd|UMGR32|ctfmon}i)
        {
            if ($_ =~ m{explorer.exe}i)
            {
                $unitIsAvailable = 1;
            }
            elsif ($_ !~ m{No Charge}i)
            {
                $unitIsUsed = 1;
            }
        }

        # track units in maintenance state
        if ($_ =~ m{Maintenance})
        {
            $unitIsMaintenance = 1;
        }
        elsif ($_ =~ m{No Charge})
        {
            $unitIsNoCharge = 1;
            $unitIsAvailable = 1;
        }

    }
}

if ($lastDate)
{
    $dayUse{$lastDate} = [$minutesUsedToday, $minutesAvailableToday];
}


my @processTable;

foreach my $processName (keys %processTotal)
{
    if ($processName !~ m{helpsvc|cygrunsrv|pdkdebug|mdm|sshd|inetd|ctfmon})
    {
        push @processTable, 
             sprintf("<tr><td align=right>%d</td><td>%s</td></tr>\n",
                     $processTotal{$processName}, $processName);
    }
}

##################### Monthly Totals ############################
print "<hr width=33% align=left>";

print "<font size=+1>Totals for the month</font><br>\n";
print "Total minutes available: $minutesAvailable<br>\n";
print "Total minutes used: $minutesUsed<br>\n";
print "Total minutes maintenance: $minutesMaintenance<br>\n";
print "Total minutes no charge: $minutesNoCharge<br>\n";
printf "Capacity utilization: %0.2f%%<br>\n", 
       $minutesUsed / ($minutesAvailable + !$minutesAvailable) * 100.0;

print "<hr width=33% align=left>";

print "<font size=+1>Minutes used by date:</font><br>\n";

print "<table border=0>\n";
print "<tr><td align=right>Date<td align=right>Used".
      "<td align=right>Avail<td align=right>Percent</tr><br>\n";
foreach (sort keys %dayUse)
{
    printf "<tr><td align=right>%-6s<td align=right>%5d",
                          $_, $dayUse{$_}->[0];

    printf "<td align=right>%5d<td align=right>%0.2f%%</tr>\n", 
                $dayUse{$_}->[1], 
                100.0 * $dayUse{$_}->[0] / ($dayUse{$_}->[1] + 
                                            !$dayUse{$_}->[1]);

}
print "</table>\n";


##################### Minutes by Station ############################
print "<hr width=33% align=left>";

print "<font size=+1>Minutes used by station:</font><br>\n";

print "<table border=0>\n";
print "<tr><td align=right>Station<td align=right>Used".
      "<td align=right>Avail<td align=right>Percent</tr><br>\n";
my ($stationUsedTotal, $stationAvailableTotal);
foreach (sort {$a <=> $b} keys %stationAvailable)
{
    printf "<tr><td align=right>%-2s<td align=right>%5d",
                          $_, $stationUsed{$_};

    printf "<td align=right>%5d<td align=right>%0.2f%%</tr>\n", 
                $stationAvailable{$_}, 
                100.0 * $stationUsed{$_} / ($stationAvailable{$_} + 
                                            !$stationAvailable{$_});

    $stationUsedTotal += $stationUsed{$_};
    $stationAvailableTotal += $stationAvailable{$_};
}
printf "<tr><td align=right>%-2s<td align=right>%5d",
                      "Total", $stationUsedTotal;

printf "<td align=right>%5d<td align=right>%0.2f%%</tr>\n", 
            $stationAvailableTotal, 
            100.0 * $stationUsedTotal / ($stationAvailableTotal + 
                                        !$stationAvailableTotal);
print "</table>\n";




##################### Totals by Process ############################
print "<hr width=33% align=left>";
print "<font size=+1>Totals by process</font><br>\n";

print "<table border=0>\n";
print "<tr><td>Minutes<td>Process</td></tr>\n";

my @totals = sort 
             {
                my ($av) = ($a =~ m/\<td[^0-9]*([0-9]*)/); 
                my ($bv) = ($b =~ m/\<td[^0-9]*([0-9]*)/); 
                $bv <=> $av
             } @processTable;

print @totals;

print "</table></body></html>\n";

