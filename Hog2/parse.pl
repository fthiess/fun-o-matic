#!/usr/bin/perl -w
use strict;

# Read the usage.csv file created by ShowGames and parse it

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

my (@items, $signature, $station, $state, $name);
my %unknowns;

my $showGamesFile = shift @ARGV;

open USAGE, $showGamesFile;

while (<USAGE>) {
    chomp;
    @items = split /, /;
    
    $signature = $items[7];
    $signature =~ tr/A-Z/a-z/;
    
    my $station = $items[6];
    $station =~ s/Station //;
    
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
        next if $signature =~ /.*\.(tmp)|(dat)$/;
        $signature =~ s/.*\\(.*\\.*$)/$1/;
        next if $ignoreSignatures{$signature};
        $state = 2;
        if ($name = $gameSignatures{$signature}) {
            #print "$station: $name\n";
        }
        else {
            $unknowns{$signature}++;
            $name = $signature;
        }
    }
}

close USAGE;

foreach my $sig (keys %unknowns) {
    print "$sig: ", $unknowns{$sig}, "\n";
}

