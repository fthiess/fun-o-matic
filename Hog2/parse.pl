#!/usr/bin/perl -w
use strict;

# Read the usage.csv file created by ShowGames and parse it



my $sgFile = shift @ARGV;

open USAGE, $sgFile;

while (<USAGE>) {
    my @items = split /, /;
    print $items[6], "\n";
    next if $items[8] eq 'C:\WINDOWS\Explorer.EXE';
    
}

close USAGE;

#    if ($_ !~ 
#    m{Off|Inactive|Maintenance|No Charge|helpsvc|cygrunsrv|pdkdebug|mdm|sshd|inetd|UMGR32|ctfmon}i)
#    
#my %defaultProcesses = 
#(
#    'c:\windows\system32\smss.exe' => 1,
#    'c:\windows\system32\csrss.exe' => 1,
#    'c:\windows\system32\winlogon.exe' => 1,
#    'c:\windows\system32\services.exe' => 1,
#    'c:\windows\system32\lsass.exe' => 1,
#    'c:\program files\hypertechnologies\deep freeze\dfservex.exe' => 1,
#    'c:\windows\system32\svchost.exe' => 1,
#    'c:\windows\system32\spoolsv.exe' => 1,
#    'c:\windows\system32\ati2evxx.exe' => 1,
#    'c:\program files\csa client\csaclient.exe' => 1,
#    'c:\program files\csaagent\csaagent.exe' => 1,
#    'c:\windows\system32\snmp.exe' => 1,
#    'c:\program files\hypertechnologies\deep freeze\_$df\frzstate.exe' => 1,
#    'c:\windows\soundman.exe' => 1,
#    'c:\program files\motherboard monitor 5\mbm5.exe' => 1,
#    'c:\program files\d-tools\daemon.exe' => 1,
#    'c:\program files\messenger\msmsgs.exe' => 1,
#    'c:\program files\openoffice.org1.0.3\program\soffice.exe' => 1,
#    'c:\program files\openoffice.org1.1.0\program\soffice.exe' => 1,
#    'c:\windows\system32\wbem\wmiprvse.exe' => 1,
#    'c:\windows\system32\matrix~1.scr' => 1,
#    'c:\windows\system32\cmd.exe' => 1,
#    'c:\program files\steam\steam.exe' => 1,
#    'c:\windows\system32\ati2evxx.exe' => 1,
#    'c:\program files\ati technologies\ati control panel\atiptaxx.exe' => 1,
#    'c:\windows\pchealth\helpctr\binaries\helpsvc.exe' => 1,
#);

        #    while ($content =~ m{\<tr\>\<td\>[0-9]*\</td\>\<td\>([^\<]*)}sg)
        #    {
        #        my $thisProcess = $1;
        #        my $lowerCaseProcess = $thisProcess;
        #        $lowerCaseProcess =~ tr/A-Z/a-z/;
        #
        #        if (!exists $defaultProcesses{$lowerCaseProcess})
        #        {
        #            if ($lowerCaseProcess !~ m{c:\\windows\\explorer.exe})
        #            {
        #                $output .= "$thisProcess<br>\n";
        #            }
        #            print LOG "$year, $yday, $mon, $mday, $hour, $min, ".
        #                      "$labels{$targetStation}, $thisProcess\n";
        #
        #            $nothingWasLogged = 0;
        #        }
        #    }
        #}