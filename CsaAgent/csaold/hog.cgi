#!/usr/local/ActivePerl-5.8/bin/perl

use strict;
use Socket;
use Data::Dumper;
use Getopt::Std;
use vars qw($VERSION $opt_v $opt_h $opt_i $opt_p $opt_f);
use URI::Escape;
use CGI qw/:standard/;
use LWP::UserAgent;

my $clientPort = 8012;

our $ua;
my %macAddress = ("192.168.1.101" => "00:20:ED:71:15:E7",
                  "192.168.1.102" => "00:20:ED:67:3F:CC",
                  "192.168.1.103" => "00:20:ED:71:21:57",
                  "192.168.1.104" => "00:20:ED:6F:55:FF",
                  "192.168.1.105" => "00:20:ED:75:DA:55",
                  "192.168.1.106" => "00:20:ED:71:21:56",
                  "192.168.1.107" => "00:20:ED:71:15:E5",
                  "192.168.1.108" => "00:20:ED:77:0A:33",
                  "192.168.1.109" => "00:20:ED:72:64:85",
                  "192.168.1.110" => "00:20:ED:6F:CF:A9",
                  "192.168.1.111" => "00:20:ED:77:0A:48",
                  "192.168.1.112" => "00:20:ED:6F:6A:21",
                  "192.168.1.113" => "00:20:ED:77:05:E3",
                  "192.168.1.114" => "00:20:ED:71:15:F2",
                  "192.168.1.115" => "00:20:ED:71:21:55",
                  "192.168.1.116" => "00:20:ED:6F:CF:A8",
                  "192.168.1.117" => "00:20:ED:71:21:5C",
                  "192.168.1.118" => "00:04:5A:8D:05:8F",
                  "192.168.1.119" => "00:20:ED:75:DA:4B",
                  "192.168.1.120" => "00:20:ED:71:21:5E",
                  "192.168.1.121" => "00:20:ED:75:DA:45",
                  "192.168.1.122" => "00:20:ED:6A:1A:DA",
                  "192.168.1.123" => "00:20:ED:77:0A:2B",
                  "192.168.1.124" => "00:20:ED:6F:56:01",
                  "192.168.1.125" => "00:20:ED:71:21:4D",
                  "192.168.1.126" => "00:20:ED:71:15:E6",
                  "192.168.1.127" => "00:20:ED:71:15:E8");

my %labels = ('192.168.1.101' => 'Station 1',
              '192.168.1.102' => 'Station 2',
              '192.168.1.103' => 'Station 3',
              '192.168.1.104' => 'Station 4',
              '192.168.1.105' => 'Station 5',
              '192.168.1.106' => 'Station 6',
              '192.168.1.107' => 'Station 7',
              '192.168.1.108' => 'Station 8',
              '192.168.1.109' => 'Station 9',
              '192.168.1.110' => 'Station 10',
              '192.168.1.111' => 'Station 11',
              '192.168.1.112' => 'Station 12',
              '192.168.1.113' => 'Station 13',
              '192.168.1.114' => 'Station 14',
              '192.168.1.115' => 'Station 15',
              '192.168.1.116' => 'Station 16',
              '192.168.1.117' => 'Station 17',
              '192.168.1.118' => 'Station 18',
              '192.168.1.119' => 'Station 19',
              '192.168.1.120' => 'Station 20',
              '192.168.1.121' => 'Station 21',
              '192.168.1.122' => 'Station 22',
              '192.168.1.123' => 'Station 23',
              '192.168.1.124' => 'Station 24',
              '192.168.1.125' => 'Station 25',
              '192.168.1.126' => 'Station 26',
              '192.168.1.127' => 'Station 27',
              'All' => 'All');

my $stationIpList = ['192.168.1.101',
                     '192.168.1.102',
                     '192.168.1.103',
                     '192.168.1.104',
                     '192.168.1.105',
                     '192.168.1.106',
                     '192.168.1.107',
                     '192.168.1.108',
                     '192.168.1.109',
                     '192.168.1.110',
                     '192.168.1.111',
                     '192.168.1.112',
                     '192.168.1.113',
                     '192.168.1.114',
                     '192.168.1.115',
                     '192.168.1.116',
                     '192.168.1.117',
                     '192.168.1.118',
                     '192.168.1.119',
                     '192.168.1.120',
                     '192.168.1.121',
                     '192.168.1.122',
                     '192.168.1.123',
                     '192.168.1.124',
                     '192.168.1.125',
                     '192.168.1.126',
                     '192.168.1.127',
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

print header,
      start_html("Hand O' God\n"),
      h1("Hand O' God\n"),
      start_form,
      "Unit: \n",
      popup_menu("selectunit",
                 $stationIpList,
                 'Station 1',
                 \%labels),p,
      "Action: \n",br,
      radio_group(-name=>'action',
                     -values=>['Set/Show Volume', 
                               'Play Sound', 
                               'Reboot', 
                               'Shutdown', 
                               'Wake Up',
                               'Launch Process',
                               'Kill Processes'],
                     -defaults=>['']), p,
      radio_group(-name=>'action',
                     -values=>['Show All Processes',
                               'Show New Processes',
                               'Ping',
                               'Execute Command',
                               'View/Modify Registry'],
                     -defaults=>['Ping']), p,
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





sub takeAction
{
    my $url = "http://".param('selectunit').":".$clientPort;

    if (param('action') eq 'Set/Show Volume')
    {
        $url .= "/volume";
        if (param('argument1'))
        {
            $url .= "?level=".param('argument1');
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


    elsif (param('action') eq 'View/Modify Registry')
    {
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

        my $regHelp = "View/Modify Registry<br>Arguments:<ol><li>Registry Key</li><li>Item Name</li><li>Item Value</li></ol>If no value is supplied, the current value will be shown.<br>If a value is supplied, then it will be set or added to the registry.";

        print "Select station to apply Hand O' God to.",br,
              "Then select desired action for that station:",p,
              ul(
               li({-type=>'disc'},
                [$volumeHelp, 
                 $rebootHelp, 
                 $launchHelp, 
                 $showProcessesHelp,
                 $regHelp
                 ])
              ),hr;
}



