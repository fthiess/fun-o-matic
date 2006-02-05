#!/usr/bin/perl
#/usr/local/ActivePerl-5.8/bin/perl

use strict;
use Data::Dumper;
use Getopt::Std;
use vars qw($VERSION $opt_v $opt_h $opt_i $opt_p $opt_f);
use URI::Escape;
use CGI qw/:standard/;
use LWP::UserAgent;
use Net::Ping;
use Config::Properties;

# set autoflush to watch progress via output files
$|++;

my $clientPort = 8012;

our $ua;

my %labels = ('cyber-01' => 'Station 1',
              'cyber-02' => 'Station 2',
              'cyber-03' => 'Station 3',
              'cyber-04' => 'Station 4',
              'cyber-05' => 'Station 5',
              'cyber-06' => 'Station 6',
              'cyber-07' => 'Station 7',
              'cyber-08' => 'Station 8',
              'cyber-09' => 'Station 9',
              'cyber-10' => 'Station 10',
              'cyber-11' => 'Station 11',
              'cyber-12' => 'Station 12',
              'cyber-13' => 'Station 13',
              'cyber-14' => 'Station 14',
              'cyber-15' => 'Station 15',
              'cyber-16' => 'Station 16',
              'cyber-17' => 'Station 17',
              'cyber-18' => 'Station 18',
              'cyber-19' => 'Station 19',
              'cyber-20' => 'Station 20',
              'cyber-21' => 'Station 21',
              'cyber-22' => 'Station 22',
              'cyber-23' => 'Station 23',
              'cyber-24' => 'Station 24',
              'cyber-25' => 'Station 25',
              'cyber-26' => 'Station 26',
              'cyber-27' => 'Station 27',
              'All' => 'All');

my $stationIpList = ['cyber-01',
                     'cyber-02',
                     'cyber-03',
                     'cyber-04',
                     'cyber-05',
                     'cyber-06',
                     'cyber-07',
                     'cyber-08',
                     'cyber-09',
                     'cyber-10',
                     'cyber-11',
                     'cyber-12',
                     'cyber-13',
                     'cyber-14',
                     'cyber-15',
                     'cyber-16',
                     'cyber-17',
                     'cyber-18',
                     'cyber-19',
                     'cyber-20',
                     'cyber-21',
                     'cyber-22',
                     'cyber-23',
                     'cyber-24',
                     'cyber-25',
                     'cyber-26',
                     'cyber-27',
                     ];

my %defaultProcesses = 
(
    'c:\windows\system32\smss.exe' => 1,
    'c:\windows\system32\csrss.exe' => 1,
    'c:\windows\system32\winlogon.exe' => 1,
    'c:\windows\system32\services.exe' => 1,
    'c:\windows\system32\lsass.exe' => 1,
    'c:\program files\hypertechnologies\deep freeze\dfservex.exe' => 1,
    'c:\windows\system32\svchost.exe' => 1,
    'c:\windows\system32\spoolsv.exe' => 1,
    'c:\windows\system32\ati2evxx.exe' => 1,
    'c:\program files\csa client\csaclient.exe' => 1,
    'c:\program files\csaagent\csaagent.exe' => 1,
    'c:\windows\system32\snmp.exe' => 1,
    'c:\program files\hypertechnologies\deep freeze\_$df\frzstate.exe' => 1,
    'c:\program files\faronics\deep freeze\install c-0\df5serv.exe' => 1,
    'c:\program files\faronics\deep freeze\install c-0\_$df\frzstate2k.exe' => 1,
    'c:\windows\soundman.exe' => 1,
    'c:\program files\motherboard monitor 5\mbm5.exe' => 1,
    'c:\program files\d-tools\daemon.exe' => 1,
    'c:\program files\messenger\msmsgs.exe' => 1,
    'c:\program files\openoffice.org1.0.3\program\soffice.exe' => 1,
    'c:\program files\openoffice.org1.1.0\program\soffice.exe' => 1,
    'c:\windows\system32\wbem\wmiprvse.exe' => 1,
    'c:\windows\system32\matrix~1.scr' => 1,
    'c:\windows\system32\cmd.exe' => 1,
    'c:\program files\steam\steam.exe' => 1,
    'c:\windows\system32\ati2evxx.exe' => 1,
    'c:\program files\ati technologies\ati control panel\atiptaxx.exe' => 1,
    'c:\windows\pchealth\helpctr\binaries\helpsvc.exe' => 1,
    'c:\cygwin\bin\cygrunsrv.exe' => 1,
    'c:\perl\bin\pdkdebug.exe' => 1,
    'c:\cygwin\usr\sbin\inetd.exe' => 1,
    'c:\cygwin\bin\cygrunsrv.exe' => 1,
    'c:\cygwin\usr\sbin\sshd.exe' => 1, 
    'c:\windows\system32\aticav~1.scr' => 1,
    'c:\program files\java\j2re1.4.2_04\bin\jusched.exe' => 1,
    'c:\program files\java\jre1.5.0_05\bin\jucheck.exe' => 1,
    'c:\windows\system32\wisptis.exe' => 1,
    'c:\program files\steam\lsclient.exe' => 1,
    'c:\program files\microsoft games\rise of nations\rise.exe' => 1,
    'c:\program files\microsoft games\rise of nations\thrones.exe' => 1,
    'c:\program files\ea games\battlefield 1942\blackscreen.exe' => 1,
    'c:\program files\ea games\command and conquer generals\game.dat' => 1,
    'c:\windows\system32\alg.exe' => 1,
    'c:\windows\system32\wdfmgr.exe' => 1,
    'c:\windows\system32\wuauclt.exe' => 1,
    'c:\windows\system32\dwwin.exe' => 1,        # Do we really want to hide this one?
    'c:\windows\lycos-~1.exe' => 1,
    'c:\windows\lycos-~1.scr' => 1,
    'c:\program files\java\j2re1.4.2_04\bin\jucheck.exe' => 1,
    'c:\program files\java\jre1.5.0_05\bin\jucheck.exe' => 1,
    'c:\program files\java\jre1.5.0_05\bin\jusched.exe' => 1,
    'c:\program files\alcohol soft\alcohol 120\starwind\starwindservice.exe' => 1,
    'c:\windows\system32\macromed\flash\getflash.exe' => 1,
    'c:\windows\system32\savedump.exe' => 1,
    'c:\program files\ati technologies\ati.ace\cli.exe' => 1,

);

# read current station availability status
open PROPS, "</var/www/html/ShowGames/StationAvailability.conf"
    or die "unable to open configuration file";

my $statAvail = new Config::Properties();
$statAvail->load(*PROPS);

close(PROPS);

my $availHash = $statAvail->{'properties'};


# try to contact CsaClient port 8012 on each station to determine up/down status
my %isUp;
my $p = Net::Ping->new("tcp");
$p->{port_num} = 8012;
foreach my $host (@$stationIpList)
{
    if ($p->ping($host, 1))
    {
        $isUp{$host}++;
    }
}
$p->close();


chdir ("/var/www/html/ShowGames");
open (INDEX, ">index.html.$$");
#open (INDEX, ">-");

my ($sec,$min,$hour,$mday,$mon,$year,$wday,$yday,$isdst) =
                                                localtime(time);

$mon++;
$year += 1900;

open (LOG, ">>usage$$.csv");

my $expTime = localtime(int(time() / 900) * 900 + 900); 

print INDEX <<EOF;
<?xml version="1.0" encoding="iso-8859-1"?>
<!DOCTYPE html
	PUBLIC "-//W3C//DTD XHTML 1.0 Transitional//EN"
	 "http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd">
<html xmlns="http://www.w3.org/1999/xhtml" lang="en-US"><head><title>Show Games
</title>
<META HTTP-EQUIV="expires" CONTENT="$expTime">
</head>

<style type="text/css">
<!--
.coltop {background: #AABBFF}
.heading {background: #FF88FF}
.active {background: #88FFFF}
.maintenance {background: #FFFF88}
.nocharge {background: #AAFFAA}
TD {background: #CCCCCC}
-->
</style>


<body>
<table align=center>
<tr><td align=center> <h1>Processes Running</h1></td></tr>
<tr><td align=center><h2>as of 
EOF
print INDEX localtime(time())."</h2></td></tr>
<tr><td><hr width=66%></td></tr>\n";

$ua = LWP::UserAgent->new;
$ua->agent("ShowGames/0.1 ");


print INDEX "<tr><td><table border=0 cellspacing=6><tr><td class=coltop><h2>Station</h2></td>".
            "<td class=coltop><h2>Running</h2></td></tr>\n";

my $nothingWasLogged = 1;

# poll all powered-up stations (where CsaClient ping was successful)
# else log as "Off"
foreach my $targetStation (@$stationIpList)
{
    my $output = "";

    if (exists $isUp{$targetStation})
    {
        # only bother to query stations that are designated as "Available"
        if ($availHash->{$targetStation} eq "Available")
        {
            my $url = "http://$targetStation:".$clientPort."/ps";
            my $req = HTTP::Request->new(GET => $url);
            my $res = $ua->request($req);
            my $content = $res->content();



            while ($content =~ m{\<tr\>\<td\>[0-9]*\</td\>\<td\>([^\<]*)}sg)
            {
                my $thisProcess = $1;
                my $lowerCaseProcess = $thisProcess;
                $lowerCaseProcess =~ tr/A-Z/a-z/;

                if (!exists $defaultProcesses{$lowerCaseProcess})
                {
                    if ($lowerCaseProcess !~ m{c:\\windows\\explorer.exe})
                    {
                        $output .= "$thisProcess<br>\n";
                    }
                    print LOG "$year, $yday, $mon, $mday, $hour, $min, ".
                              "$labels{$targetStation}, $thisProcess\n";

                    $nothingWasLogged = 0;
                }
            }
        }

        # if targetStation is marked as being in Maintenance or No Charge mode, 
        # log only that
        else
        {
            print LOG "$year, $yday, $mon, $mday, $hour, $min, ".
                      "$labels{$targetStation}, $availHash->{$targetStation}\n";

        }
            

        if ($output ne "")
        {
           print INDEX "<tr><td class=heading><h3>$labels{$targetStation}</h3>".
                        "</td><td class=active>$output</td></tr>\n";
        }
        elsif ($availHash->{$targetStation} eq "Maintenance")
        {
            print INDEX "<tr><td class=heading><h3>".
                            "$labels{$targetStation}</h3>".
                           "</td><td class=maintenance>Maintenance</td></tr>\n";
        }
        elsif ($availHash->{$targetStation} eq "No Charge")
        {
            print INDEX "<tr><td class=heading><h3>".
                            "$labels{$targetStation}</h3>".
                            "</td><td class=nocharge>No Charge</td></tr>\n";
        }
    }

    # else log as powered-down
    else
    {
        print LOG "$year, $yday, $mon, $mday, $hour, $min, ".
                  "$labels{$targetStation}, Off\n";
    }
}


print INDEX "</table></td></tr>".
            "<tr><td><hr width=66%></td></tr></body></html>\n";
close (INDEX);

if ($nothingWasLogged)
{
    print LOG  "$year, $yday, $mon, $mday, $hour, $min, ".
               "Inactive, Inactive\n";
}

close(LOG);
unlink("index.html");
rename("index.html.$$", "index.html");

unlink("usage.csv");
rename("usage$$.csv", "usage.csv");

qx/cat usage.csv >> usage_${year}_$mon.csv/;

