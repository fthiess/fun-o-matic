#!/usr/bin/perl -w
use strict;

# First cut at Hog2


use CGI qw/:standard *table *Tr/;

#######################################################################
# Initialize data
#######################################################################

# Hash containing mapping between process "signatures" and the plain-English
# names of programs
my %gameSignatures = (
    'system\armyops.exe'                                => "America's Army",
    'battlefield 1942\bf1942.exe'                       => 'BF1942',
    'battlefield vietnam\bfvietnam.exe'                 => 'BFV',
    'command and conquer generals\generals.exe'         => 'C&C: Generals',
    'command & conquer generals zero hour\generals.exe' => 'Generals: Zero Hour',
    'command and conquer generals\blitzkrieg2.exe'      => 'Blitzkreig2',
    'diablo ii\game.exe'                                => 'Diablo II',
    'everquest\eqgame.exe'                              => 'EverQuest',
    'everquest\_verquest.exe'                           => 'EverQuest',
    'halo\halo.exe'                                     => 'Halo',
    'halo custom edition\haloce.exe'                    => 'Halo',
    'counter-strike\hl.exe'                             => 'Counter-Strike',
    'counter-strike\cstrike.exe'                        => 'Counter-Strike',
    'day of defeat\hl.exe'                              => 'Day of Defeat',
    'deathmatch classic\hl.exe'                         => 'Deathmatch Classic',
    'half-life\hl.exe'                                  => 'Half Life Engine',
    'opposing force\hl.exe'                             => 'Opposing Force',
    'ricochet\hl.exe'                                   => 'Ricochet',
    'team fortress classic\hl.exe'                      => 'TFC',
    'planetside\planetside.exe'                         => 'PlanetSide',
    'starcraft\starcraft.exe'                           => 'StarCraft',
    'starwarsgalaxies\swgclient_r.exe'                  => 'Star Wars Galaxies',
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
    'internet explorer\iexplore.exe'                    => 'Internet Explorer',
    'system32\notepad.exe'                              => 'Notepad',
    'accessories\wordpad.exe'                           => 'Wordpad',
    'ventrilo\ventrilo.exe'                             => 'Ventrilo',
    'teamspeak2_rc2\teamspeak.exe'                      => 'TeamSpeak',
    'mirc\mirc.exe'                                     => 'MIRC',
    'windows media player\wmplayer.exe'                 => 'Windows Media Player',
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
);

# Hash mapping machine states to icon files to display representing those states
my %icons = (
    'off'                  => 'icon0.gif',
    'inactive'             => 'icon1.gif',
    'maintenance'          => 'icon2.gif',
    'no charge'            => 'icon3.gif',
    'windows\explorer.exe' => 'icon4.gif',   # A hack: all active machines run this process
    'in use'               => 'icon5.gif',   # Another hack: this entry only used internally
);

my (@items, $signature, $station, $state, $name);

# Later we'll use /var/www/html/ShowGames/usage.csv
my $showGamesFile = shift @ARGV;

#######################################################################
# Read the usage.csv file created by ShowGames and parse it
#######################################################################

open USAGE, $showGamesFile;

while (<USAGE>) {
    chomp; @items = split /, /;
    
    $signature = $items[7];
    $signature =~ tr/A-Z/a-z/;   # Convert process path (not a "signature" yet) to lower case
    
    my $station = $items[6];
    $station =~ s/Station //;    # Gives us a numeric station number (1-27)
    
    if ($signature eq 'off') {
        $state = 0;
    }
    elsif ($signature eq 'maintenance') {
        $state = 3;
    }
    elsif ($signature eq 'no charge') {
        $state = 4;
    }
    elsif ($signature eq 'inactive') {
        $state = 5;
    }
    else {
        $state = 1;
        next if $signature =~ /.*\.(tmp)|(dat)$/;    # Some general processes to ignore
        $signature =~ s/.*\\(.*\\.*$)/$1/;           # Convert process path to "signature"
        next if $ignoreSignatures{$signature};
        $state = 2;
        if ($name = $gameSignatures{$signature}) {
            #print "$station: $name\n";
        }
        else {
            $name = $signature;
        }
    }
}

close USAGE;

#######################################################################
# Create the web display
#######################################################################

print header;

print <<EOF;
<SCRIPT LANGUAGE="JavaScript">

<!-- Begin
function checkAll(field) {
    for (i = 0; i < field.length; i++)
	field[i].checked = true ;
}

function uncheckAll(field) {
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


print start_Tr;

print td( checkbox({name=>'actOn', checked=>0, value=>'Cyber-01', label=>'Cyber-01'}), br,
	  img({src=>'icons/state2.gif'}),
	  span({style=>'vertical-align: top'}, font({size=>'+1'}, i("Counter-Strike"))) ), "\n";
print td( checkbox({name=>'actOn', checked=>0, value=>'Cyber-02', label=>'Cyber-02'}), br,
	  img({src=>'icons/state2.gif'}),
	  span({style=>'vertical-align: top'}, font({size=>'+1'}, i("BF1942"))) ), "\n";
print td( checkbox({name=>'actOn', checked=>0, value=>'Cyber-03', label=>'Cyber-03'}), br,
	  img({src=>'icons/state0.gif'}),
	  span({style=>'vertical-align: top'}, font({size=>'+1'}, i(""))) ), "\n";
print td( checkbox({name=>'actOn', checked=>0, value=>'Cyber-04', label=>'Cyber-04'}), br,
	  img({src=>'icons/state1.gif'}),
	  span({style=>'vertical-align: top'}, font({size=>'+1'}, i(""))) ), "\n";

print end_Tr;

print end_table;
    
print p, submit(name=>'Execute'), " ",
      button({name=>'Check All', onClick=>'checkAll(document.cmdEntry.actOn)'}), " ",
      reset(name=>'Reset'), "\n",
      end_form;

if (param()) {
    print "Your name is ", em(param('name')), p,
	  "The keywords are: ",em(join(", ", param('words'))), p,
	  "Your favorite color is ", em(param('color')), hr;
}

#function CheckAll()
#{
#    var ml = document.messageList;
#    var len = ml.elements.length;
#    for (var i = 0; i < len; i++) {
#	var e = ml.elements[i];
#	if (e.name == "Mid") {
#	    Check(e);
#	}
#    }
#    ml.toggleAll.checked = true;
#}


