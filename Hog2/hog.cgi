#!/usr/local/ActivePerl-5.8/bin/perl
use strict;

# First cut at Hog2


use CGI qw( :standard *table *Tr );
use lib qw(.);                          # Must have a copy of CsaAgent.pm in the same directory
use CsaAgent;


#######################################################################
# Initialize data
#######################################################################

# The file where ShowGames saves PC status for the current scan cycle
my $showGamesFile = '../ShowGames/usage.csv';
#my $showGamesFile = shift @ARGV;

# CsaAgent parameters
my $csaPort = 8103;
my $csaPassword = 'CHANGE_ME';

# Hash containing mapping between process "signatures" and the plain-English
# names of programs
my %gameSignatures = (
    'system\armyops.exe'                                => "America's Army",
    'battlefield 1942\bf1942.exe'                       => 'BF: 1942',
    'battlefield vietnam\bfvietnam.exe'                 => 'BF: Vietnam',
    'command and conquer generals\generals.exe'         => 'C&C: Generals',
    'command & conquer generals zero hour\generals.exe' => 'Gen: Zero Hour',
    'command and conquer generals\blitzkrieg2.exe'      => 'Blitzkreig2',
    'diablo ii\game.exe'                                => 'Diablo II',
    'everquest\eqgame.exe'                              => 'EverQuest',
    'everquest\_verquest.exe'                           => 'EverQuest',
    'halo\halo.exe'                                     => 'Halo',
    'halo custom edition\haloce.exe'                    => 'Halo',
    'counter-strike\hl.exe'                             => 'Counter-Strike',
    'counter-strike\cstrike.exe'                        => 'Counter-Strike',
    'day of defeat\hl.exe'                              => 'Day of Defeat',
    'deathmatch classic\hl.exe'                         => 'Deathmatch',
    'half-life\hl.exe'                                  => 'Half Life Engine',
    'opposing force\hl.exe'                             => 'Opposing Force',
    'ricochet\hl.exe'                                   => 'Ricochet',
    'team fortress classic\hl.exe'                      => 'TFC',
    'planetside\planetside.exe'                         => 'PlanetSide',
    'starcraft\starcraft.exe'                           => 'StarCraft',
    'starwarsgalaxies\swgclient_r.exe'                  => 'Star Wars Gal',
    'launchpad\_aunchpad.exe'                           => 'SOE Launchpad',
    'launchpad\launchpad.exe'                           => 'SOE Launchpad',
    'system\ut2003.exe'                                 => 'UT2003',
    'warcraft iii\war3.exe'                             => 'Warcraft III',
    'warcraft iii\frozen throne.exe'                    => 'Warcraft III',
    'bearshare\bearshare.exe'                           => 'BearShare',
    'desktop\morpheus.exe'                              => 'Morepheus',
    'kazaa k++\kazaa.kpp'                               => 'Kazaa',
    'kazaa lite k++\kazaa.kpp'                          => 'Kazaa',
    'kazaa lite k++\kazaalite.kpp'                      => 'Kazaa',
    'kazaa\kazaa.exe'                                   => 'Kazaa',
    'limeshop\limeshop.exe'                             => 'Limewire',
    'morpheus\morpheus.exe'                             => 'Morepheus',
    'winmx\winmx.exe'                                   => 'WinMX',
    'aim\aimwdi~1.exe'                                  => 'AIM',
    'aim\aim.exe'                                       => 'AIM',
    'internet explorer\iexplore.exe'                    => 'Internet Expl',
    'system32\notepad.exe'                              => 'Notepad',
    'accessories\wordpad.exe'                           => 'Wordpad',
    'ventrilo\ventrilo.exe'                             => 'Ventrilo',
    'teamspeak2_rc2\teamspeak.exe'                      => 'TeamSpeak',
    'mirc\mirc.exe'                                     => 'MIRC',
    'windows media player\wmplayer.exe'                 => 'Win Media Player',
    'quickt~1\quicktimeplayer.exe'                      => 'QuickTime Player',
    'hyperbowl\hyperbowl.exe'                           => 'Hyperbowl',
    'the labyrinth plus! edition\thelabyrinth.exe'      => 'Labyrinth',
    'reader\acrord32.exe'                               => 'Acrobat Reader',
);

# Hash containing process "signatures" that should be ignored
my %ignoreSignatures = (
    'windows\explorer.exe'                => 1,
    'system32\userinit.exe'               => 1,
    'system32\ati2sgag.exe'               => 1,
    'bin\cygrunsrv.exe'                   => 1,
    'bin\pdkdebug.exe'                    => 1,
    'sbin\inetd.exe'                      => 1,
    'bin\cygrunsrv.exe'                   => 1,
    'sbin\sshd.exe'                       => 1,
    'battlefield 1942\blackscreen.exe'    => 1,
    'battlefield vietnam\blackscreen.exe' => 1,
    'steam\steam.exe'                     => 1,
    'system32\rundll32.exe'               => 1,
    'system32\defrag.exe'                 => 1,
    'updater\wcmdmgr.exe'                 => 1,
    'system32\taskmgr.exe'                => 1,
    'bin\bash.exe'                        => 1,
    'bin\ssh.exe'                         => 1,
    'windows\sysupd.exe'                  => 1,
    'system32\logonui.exe'                => 1,
    'system32\dfrgntfs.exe'               => 1,
    'system32\umgr32.exe'                 => 1,
    'system32\ctfmon.exe'                 => 1,
    'system32\ntvdm.exe'                  => 1,
    'system32\dpnsvr.exe'                 => 1,
);

# Hash mapping machine states to icon files to display representing those states
my $iconDir = 'images';
my %icons = (
    'off'                     => 'icon0.gif',
    'inactive'                => 'icon0.gif',
    'maintenance'             => 'icon0.gif',
    'no charge'               => 'icon0.gif',
    'c:\windows\explorer.exe' => 'icon1.gif',   # A hack: all active machines run this process
    'in use'                  => 'icon2.gif',   # Another hack: this entry only used internally
    'no data'                 => 'icon0.gif',   # Also only used internally
);

# 2D array giving layout of game stations in the grid that will be displayed
my @grid = (
    [ 1,  0,  0,  0],
    [ 2,  9, 16, 23],
    [ 3, 10, 17, 24],
    [ 4, 11, 18,  0],
    [ 5, 12, 19, 25],
    [ 6, 13, 20, 26],
    [ 7, 14, 21,  0],
    [ 8, 15, 22, 27],
);

# Station IP addresses
my @stationIP = (
    '',                  # No station 0
    '67.154.136.201',
    '67.154.136.202',
    '67.154.136.203',
    '67.154.136.204',
    '67.154.136.205',
    '67.154.136.206',
    '67.154.136.207',
    '67.154.136.208',
    '67.154.136.209',
    '67.154.136.210',
    '67.154.136.211',
    '67.154.136.212',
    '67.154.136.213',
    '67.154.136.214',
    '67.154.136.215',
    '67.154.136.216',
    '67.154.136.217',
    '67.154.136.218',
    '67.154.136.219',
    '67.154.136.220',
    '67.154.136.221',
    '67.154.136.222',
    '67.154.136.223',
    '67.154.136.224',
    '67.154.136.225',
    '67.154.136.226',
    '67.154.136.227',
);




my (@items, $signature, $station, $state, $name, $icon);
my (@stationIcon, @stationProc);

#######################################################################
# Read the usage.csv file created by ShowGames and parse it
#######################################################################

# Initialize the status arrays, because sometimes ShowGames misses stations
for (my $i=1; $i<=27; $i++) {
    $stationIcon[$i] = $icons{'no data'};
    $stationProc[$i] = '';
}

open USAGE, $showGamesFile or die "Can't open data file $showGamesFile";

while (<USAGE>) {
    chomp; @items = split /, /;
    
    $signature = $items[7];
    $signature =~ tr/A-Z/a-z/;   # Convert process path (not a "signature" yet) to lower case
    
    my $station = $items[6];
    $station =~ s/Station //;    # Gives us a numeric station number (1-27)

    if ($icon = $icons{$signature}) {
	$stationIcon[$station] = $icon;
    }
    else {
        next if $signature =~ /.*\.(tmp)|(dat)$/;    # Some general processes to ignore
        $signature =~ s/.*\\(.*\\.*$)/$1/;           # Convert process path to "signature"
        next if $ignoreSignatures{$signature};
        $stationIcon[$station] = $icons{'in use'};
        if ($name = $gameSignatures{$signature}) {
            $stationProc[$station] .= "$name<br>";   # Append in case there's more than one game running
        }
        else {
	    $signature =~ s/.*\\(.*)$/$1/;           # Strip unknowns down to filename
            $stationProc[$station] = $signature;
        }
    }
}

close USAGE;


#######################################################################
# Preliminaries for setting up the web display
#######################################################################

print header, "\n";

print <<EOF;
<SCRIPT LANGUAGE="JavaScript">

<!-- Begin
function checkAll(field) {
    for (i = 0; i < field.length; i++)
	field[i].checked = true ;
}

function clearAll(field) {
    for (i = 0; i < field.length; i++)
	field[i].checked = false ;
}
//  End -->
</script>
EOF

print start_html("Hand o' God II"),
    h1("Hand o' God II"),
    start_form({name=>'cmdEntry'}),
    popup_menu({name=>'command',
	        values=>[qw(version ps kill idle volume play say beep msgBox
			    cmd launch shutdown restart blockInput unBlockInput
			    drives putFiles getFiles config)]}), '  ',
    textfield('arg1'), '  ', textfield('arg2'), '  ', textfield('arg3'), p,
    start_table({border=>'1', style=>"border-collapse: collapse", width=>'800'}), "\n";

#######################################################################
# Now print the game station grid
#######################################################################

for (my $row=0; $row < scalar @grid; $row++) {
    print start_Tr, "\n";
    for (my $col=0; $col < scalar @{$grid[$row]}; $col++) {
        $station = $grid[$row][$col];
	if ($station) {
	    my $pcName = sprintf("Cyber-%02d", $station);
	    print td( {width=>'25%'},          # This really ought to be a computed width
		      checkbox({name=>'actOn', checked=>0,
                                value=>"$station,", label=>$pcName}), br,
		      img({src=>"$iconDir/".$stationIcon[$station]}),
		      span({style=>'vertical-align: top'},
                           font({size=>'+1'}, i($stationProc[$station]))) ), "\n";
	}
	else {
	    print td;   # Blank cell in grid
	}
    }
    print end_Tr, "\n";
}

print end_table;

#######################################################################
# Action buttons at the bottom of the display
#######################################################################

print p, submit(name=>'Execute'), " ",
      button({name=>'Check All', onClick=>'checkAll(document.cmdEntry.actOn)'}), " ",
      button({name=>'Clear All', onClick=>'clearAll(document.cmdEntry.actOn)'}),
      end_form;

#######################################################################
# And here's where we execute the commands that we've been given
#######################################################################

if (param()) {
    my $command = param('command');
    my $arg1    = param('arg1');
    my $arg2    = param('arg2');
    my $arg3    = param('arg3');
    my @actOn   = split /,/, param('actOn');
    
    print hr;

    my $csa;
    foreach my $stn (@actOn) {
        my $pcName = sprintf("Cyber-%02d", $stn);
        print h1("Result from $pcName:");

        $csa = CsaAgent->new($stationIP[$stn], $csaPort, $csaPassword);

        if ($command eq 'version') {
            my ($success, $result) = $csa->version;
	    print "Success=$success, Result:\n$result";
        }
	else {
	    print "Command not recognized or not implemented\n";
	}
        print hr;
    }
    
}



print end_html;
