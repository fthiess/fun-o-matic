#!/usr/local/ActivePerl-5.8/bin/perl

use strict;
use Socket;
use Data::Dumper;
use Getopt::Std;
use vars qw($VERSION $opt_v $opt_h $opt_i $opt_p $opt_f);
use URI::Escape;
use CGI qw/:standard/;
use LWP::UserAgent;
use Config::Properties;

my $query = new CGI;

my $clientPort = 8012;

our $ua;
my %macAddress = ("cyber-01" => "00:20:ED:71:15:E7",
                  "cyber-02" => "00:20:ED:67:3F:CC",
                  "cyber-03" => "00:20:ED:71:21:57",
                  "cyber-04" => "00:20:ED:6F:55:FF",
                  "cyber-05" => "00:20:ED:75:DA:55",
                  "cyber-06" => "00:20:ED:71:21:56",
                  "cyber-07" => "00:20:ED:71:15:E5",
                  "cyber-08" => "00:20:ED:77:0A:33",
                  "cyber-09" => "00:20:ED:72:64:85",
                  "cyber-10" => "00:20:ED:6F:CF:A9",
                  "cyber-11" => "00:20:ED:77:0A:48",
                  "cyber-12" => "00:20:ED:6F:6A:21",
                  "cyber-13" => "00:20:ED:77:05:E3",
                  "cyber-14" => "00:20:ED:71:15:F2",
                  "cyber-15" => "00:20:ED:71:21:55",
                  "cyber-16" => "00:20:ED:6F:CF:A8",
                  "cyber-17" => "00:20:ED:71:21:5C",
                  "cyber-18" => "00:04:5A:8D:05:8F",
                  "cyber-19" => "00:20:ED:75:DA:4B",
                  "cyber-20" => "00:20:ED:71:21:5E",
                  "cyber-21" => "00:20:ED:75:DA:45",
                  "cyber-22" => "00:20:ED:6A:1A:DA",
                  "cyber-23" => "00:20:ED:77:0A:2B",
                  "cyber-24" => "00:20:ED:6F:56:01",
                  "cyber-25" => "00:20:ED:71:21:4D",
                  "cyber-26" => "00:20:ED:71:15:E6",
                  "cyber-27" => "00:20:ED:71:15:E8");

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
                     'All'];

my %defaultProcesses = 
(
    'C:\WINDOWS\System32\smss.exe' => 1,
    'C:\WINDOWS\system32\csrss.exe' => 1,
    'C:\WINDOWS\system32\winlogon.exe' => 1,
    'C:\WINDOWS\system32\services.exe' => 1,
    'C:\WINDOWS\system32\lsass.exe' => 1,
    'C:\Program Files\HyperTechnologies\Deep Freeze\DfServEx.exe' => 1,
    'C:\WINDOWS\system32\svchost.exe' => 1,
    'C:\WINDOWS\System32\svchost.exe' => 1,
    'C:\WINDOWS\System32\svchost.exe' => 1,
    'C:\WINDOWS\System32\svchost.exe' => 1,
    'C:\WINDOWS\Explorer.EXE' => 1,
    'C:\WINDOWS\system32\spoolsv.exe' => 1,
    'C:\WINDOWS\System32\Ati2evxx.exe' => 1,
    'C:\Program Files\CSA CLient\CsaClient.exe' => 1,
    'C:\WINDOWS\System32\snmp.exe' => 1,
    'C:\Program Files\HyperTechnologies\Deep Freeze\_$Df\FrzState.exe' => 1,
    'C:\WINDOWS\SOUNDMAN.EXE' => 1,
    'C:\Program Files\Motherboard Monitor 5\MBM5.EXE' => 1,
    'C:\Program Files\D-Tools\daemon.exe' => 1,
    'C:\Program Files\Messenger\MSMSGS.EXE' => 1,
    'C:\Program Files\OpenOffice.org1.0.3\program\soffice.exe' => 1,
    'C:\WINDOWS\System32\wbem\wmiprvse.exe' => 1,
    'C:\WINDOWS\System32\MATRIX~1.SCR' => 1,
    'C:\WINDOWS\System32\cmd.exe' => 1,
);

# establish desired station availability status
open PROPS, "< ../ShowGames/StationAvailability.conf"
    or die "unable to open configuration file";

my $statAvail = new Config::Properties();
$statAvail->load(*PROPS);

close(PROPS);

print header, start_html("Hand O' God\n");

#if (param()) 
#{
#    
#    print "Unit selected:",em(param('selectunit')),p,
#          "Action:",em(param('action')),p,
#          "Argument1 ",param('argument1'),p,
#          "Argument2 ",param('argument2'),p,
#          "Argument3 ",param('argument3'),p,
#          "Help ",param('help'),p,
#          hr;
#}

if (param())
{
    help() if (param('help') eq 'HELP');
    my $target;

    if (param('selectunit') eq 'All')
    {
        $target = $stationIpList;
    }
    else
    {
        $target = [param('selectunit')];
    }

    $ua = LWP::UserAgent->new;
    $ua->agent("Hand O' God/0.1 ");
    foreach my $targetStation (@$target)
    {
        last if $targetStation eq 'All';

        print param('action')." for \n".$labels{$targetStation}.":<br>\n";
        param(-name => 'selectunit', -value => $targetStation);
        takeAction();
        print hr;
    }
}

# mark current status in dropdown labels
my $availHash = $statAvail->{'properties'};
foreach my $key (keys %$availHash)
{
    $labels{$key} .= " ".$availHash->{$key};
}


print h1("Hand O' God\n"),
      start_form,
      "Unit: \n",
      popup_menu("selectunit",
                 $stationIpList,
                 'Station 1',
                 \%labels),p,
      "Action: \n",br,
      radio_group(-name=>'action',
                     -values=>['Set/Show Volume', 
                               'Say', 
                               'Play Sound', 
                               'Reboot', 
                               'Shutdown', 
                               'Wake Up',
                               'Launch Process',
                               'Kill Processes'],
                     -override=>1,
                     -default=>'-'), p,
      radio_group(-name=>'action',
                     -values=>['Show All Processes',
                               'Show New Processes',
                               'Ping',
                               'Execute Command',
                               'CSA Version'],
                     -override=>1,
                     -default=>'CSA Version'), p,
      radio_group(-name=>'action',
                     -values=>['Put Files',
                               'Get Files',
                               'Maintenance',
                               'No Charge',
                               'Available'],
                     -override=>1,
                     -default=>'-'), p,
      "Argument1: \n",textfield('argument1'),p,
      "Argument2: \n",textfield('argument2'),p,
      "Argument3: \n",textfield('argument3'),p,p,
      checkbox(-name=>'help',
                       -checked=>0,
                       -value=>'HELP',
                       -label=>'See Help'),p,
      submit,
      end_form,
      hr;   




sub takeAction
{
    my $url = "http://".param('selectunit').":".$clientPort;

    if (param('action') eq 'Set/Show Volume')
    {
        $url .= "/volume";
        if (param('argument1') ne '')
        {
            $url .= "?level=".param('argument1');
        }
        my $req = HTTP::Request->new(GET => $url);
#        print "Fetching $url",p;
        my $res = $ua->request($req);
        print $res->content();
    }


    elsif (param('action') eq 'Say')
    {
        $url .= "/say";
        if (param('argument1'))
        {
            $url .= "?message=".param('argument1');
        }
        my $req = HTTP::Request->new(GET => $url);
#        print "Fetching $url",p;
        my $res = $ua->request($req);
        print $res->content();
    }

    elsif (param('action') eq 'Play Sound')
    {
        $url .= "/play";
        if (param('argument1'))
        {
            $url .= "?whichsound=".param('argument1');
        }
        my $req = HTTP::Request->new(GET => $url);
#        print "Fetching $url",p;
        my $res = $ua->request($req);
        print $res->content();
    }


    elsif (param('action') eq 'Reboot' || param('action') eq 'Shutdown')
    {
        my $type = param('action') eq 'Reboot' ? 1 : 0;
        $url .= "/reboot?reboot=$type";

        if (param('argument1'))
        {
            $url .= "&message=".param('argument1');
        }
        if (param('argument2'))
        {
            $url .= "&delay=".param('argument2');
        }
        if (param('argument3'))
        {
            $url .= "&force=".param('argument3');
        }

        my $req = HTTP::Request->new(GET => $url);
#        print "Fetching $url",p;
        my $res = $ua->request($req);
        print $res->content();
    }


    elsif (param('action') eq 'Launch Process')
    {
        $url .= "/launch";
        if (param('argument1'))
        {
            $url .= "?process=".uri_escape(param('argument1'));
            if (param('argument2'))
            {
                $url .= "&arguments=".uri_escape(param('argument2'));
            }
            if (param('argument3'))
            {
                $url .= "&dir=".uri_escape(param('argument3'));
            }
            my $req = HTTP::Request->new(GET => $url);
            print "Fetching $url",p;
            my $res = $ua->request($req);
            print $res->content();
        }
        else
        {
            print "<h1><font color=red>No process specified!</font></h1>\n";
        }
            
    }


    elsif (param('action') eq 'Show All Processes')
    {
        $url .= "/ps";
        my $req = HTTP::Request->new(GET => $url);
        my $res = $ua->request($req);
        print $res->content();
    }

    elsif (param('action') eq 'Show New Processes')
    {
        $url .= "/ps";
        my $req = HTTP::Request->new(GET => $url);
        my $res = $ua->request($req);
        my $content = $res->content();


        while ($content =~ m{\<tr\>\<td\>[0-9]*\</td\>\<td\>([^\<]*)}sg)
        {
            my $thisProcess = $1;

            if (!exists $defaultProcesses{$thisProcess})
            {
                print "$thisProcess<br>\n";
            }
        }
    }


    elsif (param('action') eq 'Kill Processes')
    {
        $url .= "/kill?proclist=".param('argument1');
        my $req = HTTP::Request->new(GET => $url);
#        print "Fetching $url",p;
        my $res = $ua->request($req);
        print $res->content();
    }


    elsif (param('action') eq 'Ping')
    {
        print "Pinging ".param('selectunit')."<pre>\n";
        print system("ping -c 5 ".param('selectunit'));
        print "\nDone\n</pre>\n";
    }


    elsif (param('action') eq 'Wake Up')
    {
        print "Waking ".param('selectunit')." using MAC ".
              $macAddress{param('selectunit')}."<pre>\n";

        WakeUp($macAddress{param('selectunit')});
        print "\nDone\n</pre>\n";
    }


    elsif (param('action') eq 'Execute Command')
    {
        $url .= "/cmd?line=".param('argument1');
        if (param('argument2'))
        {
            $url .= "&dir=".param('argument2');
        }
        my $req = HTTP::Request->new(GET => $url);
#        print "Fetching $url",p;
        my $res = $ua->request($req);
        print uri_unescape($res->content());
    }


    elsif (param('action') eq 'CSA Version')
    {
        $url .= "/version";
        my $req = HTTP::Request->new(GET => $url);
        my $res = $ua->request($req);
        print $res->content();
    }

    elsif (param('action') eq 'Put Files')
    {
        $url .= "/putfiles?ftpserver=".param('argument1').
                "&sourcepath=".param('argument2').
                "&targetpath=".param('argument3');

        my $req = HTTP::Request->new(GET => $url);
        print "Fetching $url",p;
        my $res = $ua->request($req);
        print $res->content();
    }


    elsif (param('action') eq 'Maintenance' ||
           param('action') eq 'No Charge' ||
           param('action') eq 'Available')
    {

        open PROPS, "> ../ShowGames/StationAvailability.conf"
            or die "unable to open configuration file for writing";

        $statAvail->setProperty(param('selectunit'), param('action'));
        $statAvail->format( '%s = %s' );
        $statAvail->store(*PROPS, 
                          "Station availability as set ".
                          "by HOG to ".
                          "'Available', 'No Charge' or 'Maintenance'");
        close(PROPS);

        print "<font size =+1>".param('selectunit')." now set to ".
              param('action')."</font><br>\n";
    }

    else
    {
        print "Unknown action: ".param('action')."<p>\n";
    }
}


sub WakeUp
{
    my ($macAddress) = @_;
    my ($raddr, $them, $proto);
    my $ipAddress = '255.255.255.255';
    my $port = getservbyname('discard', 'udp');
    my $packet;

    foreach (split /:/, $macAddress) 
    {
        $packet .= chr(hex($_));
    }
    $packet = chr(0xFF) x 6 . $packet x 16;

    # Alocate socket and send packet
    $raddr = gethostbyname($ipAddress);
    $them = pack_sockaddr_in($port, $raddr);
    $proto = getprotobyname('udp');

    socket(S, AF_INET, SOCK_DGRAM, $proto) or die "socket : $!";
    setsockopt(S, SOL_SOCKET, SO_BROADCAST, 1) or die "setsockopt: $!";

    print "Sending magic packet to $ipAddress:$port with $macAddress\n";

    send(S, $packet, 0, $them) or die "send : $!";
    close S;
}





sub help
{
        my $volumeHelp = "Set/Show Volume<br>With no argument, this action reveals current left and right volume settings for the wave volume on the selected station.<br>With a single argument value from 0 to 655535, this action sets the volume to the selected value, with 65535 being the maximum value.";

        my $rebootHelp = "Reboot<br>Will cause the station to reboot.<br>Arguments:<ol><li>Message explaining reboot</li><li>Number of seconds until reboot</li><li>Forced reboot (no value or 0 will allow graceful reboot)</li></ol>";

        my $launchHelp = "Launch Processes<br>Arguments:<ol><li>Full path to executable, i.e.: C:/Program Files/EA Games/Battlefield 1942/BF1942.exe</li><li>Arguments to the process, i.e.: +game XPack1 +restart 1</li><li>Dir to run in, i.e.:C:/Program Files/EA Games/Battlefield 1942</li></ol>";

        my $showProcessesHelp = "Show All Processes<br>Will show a list of processes running on the selected station, showing the process id (PID), the name and path to the executable for the process and the number of user seconds used by the process so far.";


        print "Select station to apply Hand O' God to.",br,
              "Then select desired action for that station:",p,
              ul(
               li({-type=>'disc'},
                [$volumeHelp, 
                 $rebootHelp, 
                 $launchHelp, 
                 $showProcessesHelp,
                 ])
              ),hr;
}



