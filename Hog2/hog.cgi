#!/usr/bin/perl -w

# $Header$

# Hog2: Version 2 of "Hand 'o God" cybercafe management user interface
# Version 1 by Greg Bloom: used HTTP CsaClient
# Version 2 by Forrest Thiessen: using SOAP CsaAgent, adding PC status display, multithreading

# Note: Because this program uses threading, it's unlikely to work correctly on Windows

# Development Notes:
# - Vertically align process names in grid when a station has more than one running
# - Periodically (at ShowGames scan rate) refresh the display, but keep all form settings
# - Try to make everything work with Mozilla, IE, and Opera (currently have a problem
#   with font sizes and text box background colors)
# - Need icons for machines in "inactive" and "no data" status
# - Get rid of "Working. . ." when execution finishes, before displaying results
# - Add logging: record commands issued, stations, time, and user IP address
# - Do we need a timeout check?  When someone reboots a PC after a SOAP
#   command has been sent but before the PC has responded, it takes a long
#   time for things to clear up.
# - Improve JavaScript quality
# - General code review and clean-up


use strict;

use CGI qw( :standard *table *Tr *pre *div );
use CGI::Carp qw( fatalsToBrowser );
use Config::Properties;
use FindBin qw( $Bin );
use Time::Format;
use Time::HiRes qw( gettimeofday tv_interval );
use Socket;
use threads;
use Thread::Running;
use lib qw(.);          # Must have a copy of CsaAgent.pm in the same directory for now
use CsaAgent;


our @hogThreads;

my $configFile = "$Bin/hog2.conf";   # Configuration file to be used by Hog2


#######################################################################
# Read config file
#######################################################################

#unless (my $result = do $configFile) {
#    die "couldn't read config file $configFile: $@"   if $@;
#    die "couldn't do config file $configFile: $!"     unless defined $result;
#    die "couldn't run config file $configFile"        unless $result;
#}

my $showGamesDir  = '/var/www/html/ShowGames';   # Directory where ShowGames lives
my $showGamesFile = 'usage.csv';                 # ShowGames current station status file
my $modeFile      = 'StationAvailability.conf';  # ShowGames station mode file

# CsaAgent parameters
my $csaPort = 8013;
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
    'internet explorer\iexplore.exe'                    => 'Internet Explorer',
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
    'system32\aticav~1.scr'               => 1,
);

my $rsrcDir    = 'resources';      # Where Hog2 icons and sounds are kept

# Sound file to play to signal completion of command execution;
# comment this out if you don't like it.  File must be in $rsrcDir.
my $allDoneSnd = 'finished.wav';

# Hash mapping machine states to icon files to display representing those states;
# first entry for each type of status is the default icon; the second icon is for
# use to indicate an action is in progress (e.g. flashing).  All icons must be
# in $rsrcDir.
my %icons = (
    'off'                     => ['icon0.gif', 'icon0-f.gif'],
    'inactive'                => ['icon5.gif', 'icon5-f.gif'],
    'maintenance'             => ['icon3.gif', 'icon3-f.gif'],
    'no charge'               => ['icon4.gif', 'icon4-f.gif'],
    'c:\windows\explorer.exe' => ['icon1.gif', 'icon1-f.gif'],  # A hack: all active machines run this process
    'in use'                  => ['icon2.gif', 'icon2-f.gif'],  # Another hack: this entry only used internally
    'no data'                 => ['icon5.gif', 'icon5-f.gif'],  # Also only used internally
);
+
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


# Data on stations in game center (note that station '0' can not be used)
# [0] = station name, [1] = IP address, [2] = MAC address
my @stationInfo = (
                    [],  # No station 0
                    ['Cyber-01', '67.154.136.201', '00:20:ED:71:15:E7'],
                    ['Cyber-02', '67.154.136.202', '00:20:ED:67:3F:CC'],
                    ['Cyber-03', '67.154.136.203', '00:20:ED:71:21:57'],
                    ['Cyber-04', '67.154.136.204', '00:20:ED:6F:55:FF'],
                    ['Cyber-05', '67.154.136.205', '00:20:ED:75:DA:55'],
                    ['Cyber-06', '67.154.136.206', '00:20:ED:71:21:56'],
                    ['Cyber-07', '67.154.136.207', '00:20:ED:71:15:E5'],
                    ['Cyber-08', '67.154.136.208', '00:20:ED:77:0A:33'],
                    ['Cyber-09', '67.154.136.209', '00:20:ED:72:64:85'],
                    ['Cyber-10', '67.154.136.210', '00:20:ED:6F:CF:A9'],
                    ['Cyber-11', '67.154.136.211', '00:20:ED:77:0A:48'],
                    ['Cyber-12', '67.154.136.212', '00:20:ED:6F:6A:21'],
                    ['Cyber-13', '67.154.136.213', '00:20:ED:77:05:E3'],
                    ['Cyber-14', '67.154.136.214', '00:20:ED:71:15:F2'],
                    ['Cyber-15', '67.154.136.215', '00:20:ED:71:21:55'],
                    ['Cyber-16', '67.154.136.216', '00:20:ED:6F:CF:A8'],
                    ['Cyber-17', '67.154.136.217', '00:20:ED:71:21:5C'],
                    ['Cyber-18', '67.154.136.218', '00:04:5A:8D:05:8F'],
                    ['Cyber-19', '67.154.136.219', '00:20:ED:75:DA:4B'],
                    ['Cyber-20', '67.154.136.220', '00:20:ED:71:21:5E'],
                    ['Cyber-21', '67.154.136.221', '00:20:ED:75:DA:45'],
                    ['Cyber-22', '67.154.136.222', '00:20:ED:6A:1A:DA'],
                    ['Cyber-23', '67.154.136.223', '00:20:ED:77:0A:2B'],
                    ['Cyber-24', '67.154.136.224', '00:20:ED:6F:56:01'],
                    ['Cyber-25', '67.154.136.225', '00:20:ED:71:21:4D'],
                    ['Cyber-26', '67.154.136.226', '00:20:ED:71:15:E6'],
                    ['Cyber-27', '67.154.136.227', '00:20:ED:71:15:E8'],
                  );

# Hog commands and help text for those commands
my @hogCmds = (
    ['version',      "Display CsaAgent version", "", "", ""],
    ['authCheck',    "Return testing information", "", "", ""],
    ['ps',           "Display running processes", "", "", ""],
    ['kill',         "Kill processes", "[Process ID]", "[Process ID]", "[Process ID]"],
    ['idle',         "Display idle time and time of last boot", "", "", ""],
    ['volume',       "Set/show current volume setting", "[New volume level]", "", ""],
    ['play',         "Play a sound", "[Sound file]", "", ""],
    ['say',          "Text-to-speech", "Message to speak", "", ""],
    ['beep',         "Beep PC speaker", "[Beep frequency (Hz)]", "[Beep duration (ms)]", "[Repetitions]"],
    ['msgBox',       "Display message box", "Message", "Flags", "Window title"],
    ['cmd',          "Run an NT command", "Command", "[Directory to run in]", ""],
    ['launch',       "Launch an application", "Application path", "[Arguments]", "[Directory to run in]"],
    ['shutdown',     "Shutdown PC", "", "", ""],
    ['reboot',       "Reboot PC", "", "", ""],
    ['blockInput',   "Lock keyboard and mouse", "", "", ""],
    ['unBlockInput', "Unlock keyboard & mouse", "", "", ""],
    ['drives',       "Report mounted disk drives", "", "", ""],
    ['putFiles',     "Transfer files to PC", "Source path on server", "Target path on PC", ""],
    ['getFiles',     "Transfer files from PC", "Source path on PC", "Target path on server", ""],
    #['config',       "Show/change CsaAgent configuration", "[Parameter name]", "[Parameter value]", ""],
    ['identify',     "Have PC say its station name", "", "", ""],
    ['wakeUp',       "Turn PC power on", "", "", ""],
    ['ping',         "Ping stations", "", "", ""],
    ['setMode',      "Set station mode", "A=Avail, N=No Chg, M=Mtc", "", ""],
              );
 

my (@sgItems, $signature, $station, $state, $name, $icon, $totalStartTime);
my $statusTime;
my (@stationIcon, @stationProc);

#######################################################################
# Read and parse the usage.csv file created by ShowGames
#######################################################################

# Initialize the status arrays, because sometimes ShowGames misses stations
for (my $i=1; $i<=@stationInfo; $i++) {
    $stationIcon[$i] = 'no data';
    $stationProc[$i] = '';
}

open USAGE, "$showGamesDir/$showGamesFile"
    or die "Can't open station status file $showGamesDir/$showGamesFile";

while (<USAGE>) {
    chomp; @sgItems = split /, /;
    
    if (not $statusTime) {   # No need to do identical calc for every line in file
        $statusTime =
            sprintf("Status as of %2d-%2d-%4d  %2d:%02d",
                    $sgItems[2], $sgItems[3], $sgItems[0], $sgItems[4], $sgItems[5]);
    }
    
    $signature = $sgItems[7];
    $signature =~ tr/A-Z/a-z/;   # Convert process path (not a "signature" yet) to lower case
    
    my $station = $sgItems[6];
    $station =~ s/Station //;    # Gives us a numeric station number (1-27)

    if ($icons{$signature}[0]) {
	$stationIcon[$station] = $signature;
    }
    else {
        next if $signature =~ /.*\.(tmp)|(dat)$/;      # Some general processes to ignore
        $signature =~ s/.*\\(.*\\.*$)/$1/;             # Convert process path to "signature"
        next if $ignoreSignatures{$signature};
        $stationIcon[$station] = 'in use';
        if ($name = $gameSignatures{$signature}) {
            $stationProc[$station] .= "$name".br;      # Append in case there's more than one game running
        }
        else {
	    $signature =~ s/.*\\(.*)$/$1/;             # Strip unknowns down to filename
            $stationProc[$station] = "$signature".br;
        }
    }
}

close USAGE;


#######################################################################
# Start sending HTML to the browser
#######################################################################

print header,
      start_html({title=>"Hand o' God II",
                  style=>'hog2.css'}),
      start_div({align=>'center'}),
      img({src=>"$rsrcDir/title.png"}),
      p;

#######################################################################
# JavaScript code used by Hog2
#######################################################################

print start_javascript();

print <<END;
var cmdDesc  = new Array()
var arg1Desc = new Array()
var arg2Desc = new Array()
var arg3Desc = new Array()

function UpdateHelp(which) {
    document.getElementById('cmdHelp').innerHTML=cmdDesc[which.selectedIndex];
    document.getElementById('arg1Help').innerHTML=arg1Desc[which.selectedIndex];
    if (arg1Desc[which.selectedIndex] == "")
        { document.cmdEntry.arg1.disabled = true; }
    else
        { document.cmdEntry.arg1.disabled = false; }
    document.getElementById('arg2Help').innerHTML=arg2Desc[which.selectedIndex];
    if (arg2Desc[which.selectedIndex] == "")
        { document.cmdEntry.arg2.disabled = true; }
    else
        { document.cmdEntry.arg2.disabled = false; } 
    document.getElementById('arg3Help').innerHTML=arg3Desc[which.selectedIndex];
    if (arg3Desc[which.selectedIndex] == "")
        { document.cmdEntry.arg3.disabled = true; }
    else
        { document.cmdEntry.arg3.disabled = false; }
}

function CheckAll(field) {
    for (i = 0; i < field.length; i++)
	field[i].checked = true;
}

function ClearAll(field) {
    for (i = 0; i < field.length; i++)
	field[i].checked = false;
}

function PlaySound(soundobj) {
    var thissound = eval("document."+soundobj);
    thissound.Play();
}

function SafetyCheck() {
    var total = 0;
    var stations = document.cmdEntry.actOn.length;
    for (var i=0; i < stations; i++) {
        if (eval("document.cmdEntry.actOn["+i+"].checked") == true) {
            total += 1;
        }
    }
    if (total < 2) { return true; }
    return confirm("Execute against "+total+" stations?");
}

END

for (my $i=0; $i < @hogCmds; $i++) {
    print "cmdDesc[$i] =\"$hogCmds[$i][1]\"\n";
    print "arg1Desc[$i]=\"$hogCmds[$i][2]\"\n";
    print "arg2Desc[$i]=\"$hogCmds[$i][3]\"\n";
    print "arg3Desc[$i]=\"$hogCmds[$i][4]\"\n";
}

print end_javascript();

#######################################################################
# Display controls at top of page
#######################################################################

print embed({name      => 'allDone',
             src       => "$rsrcDir/$allDoneSnd",
             autostart => 'false',
             hidden    => 'true'}) if defined $allDoneSnd;


my @cmdList;
foreach my $infoRef (@hogCmds) {
    push @cmdList, ${$infoRef}[0];
}

print start_form({name=>'cmdEntry'});

print start_table;

print Tr(
        td( {width=>'200'},
             popup_menu({name=>'command', onChange=>'UpdateHelp(document.cmdEntry.command)',
                         values=>\@cmdList}) ),
        td( textfield({class=>'argEntry', name=>'arg1'}) ),
        td( textfield({class=>'argEntry', name=>'arg2'}) ),
        td( textfield({class=>'argEntry', name=>'arg3'}) )
        ), "\n";

print Tr({class=>'helpText'},
         td( span({id=>'cmdHelp' }, '') ),
         td( span({id=>'arg1Help'}, '') ),
         td( span({id=>'arg2Help'}, '') ),
         td( span({id=>'arg3Help'}, '') )
        ), "\n";

print end_table;

print p,
      submit({name=>'Execute', value=>'Execute', onClick=>'return SafetyCheck()'}), " ",
      submit({name=>'Refresh', value=>'Refresh'}), " ",
      button({name=>'Check All', onClick=>'CheckAll(document.cmdEntry.actOn)'}), " ",
      button({name=>'Clear All', onClick=>'ClearAll(document.cmdEntry.actOn)'}), br, br, "\n";

print i($statusTime), "\n";

#######################################################################
# Now print the game station grid
#######################################################################

print start_table({id=>'grid'}), "\n";

for (my $row=0; $row < scalar @grid; $row++) {
    print start_Tr, "\n";
    for (my $col=0; $col < scalar @{$grid[$row]}; $col++) {
        $station = $grid[$row][$col];
	if ($station) {
	    autoEscape(0);  # Because CGI.pm didn't plan on spans inside a label
            print td( checkbox({ name    => 'actOn',
                                 checked => 0,
                                 value   => "$station,",
                                 label   => span({class=>'stationName'}, $stationInfo[$station][0])
                               }), br,
		      img({ name => "icon".$station,
                            src  => "$rsrcDir/".$icons{$stationIcon[$station]}[0] }),
		      span({class => 'procList'}, $stationProc[$station])
                    ), "\n";
            autoEscape(1);
	}
	else {
	    print td;   # Blank cell in grid if @grid has a '0' in this position
	}
    }
    print end_Tr, "\n";
}

print end_table, end_form, end_div;

#######################################################################
# Force initial display of help text
#######################################################################

print javascript( 'UpdateHelp(document.cmdEntry.command)' );

#######################################################################
# And here's where we execute the commands the user has selected
#######################################################################

if (param('Execute')) {
    my @actOn   = sort { $a <=> $b } param('actOn');
    my $command = param('command');
    my $arg1    = param('arg1');  undef $arg1 if $arg1 eq '';
    my $arg2    = param('arg2');  undef $arg2 if $arg2 eq '';
    my $arg3    = param('arg3');  undef $arg3 if $arg3 eq '';
    
    # Turn off output buffering so we get real-time output from here on
    $| = 1;
    
    print "Working . . .";
    $totalStartTime = [gettimeofday];

    print start_div({class=>'results'});

    # Some commands that don't interact with CsaAgent run slower
    # if multithreaded (like 'wakeUp') or are dangerous because they
    # use shared data structures (like 'setMode'); so, we catch those
    # here and run them in a single thread, instead
    if ($command eq 'wakeUp') {
        print br, hr, h1("Results:");
        foreach my $stn (@actOn) {
            $stn =~ s/,$//;
            print WakeUp( $stationInfo[$stn][2] ), br;
        }
    }
    elsif ($command eq 'setMode') {
        print br, hr;
        
        my $newMode;
        if ($arg1 eq 'M') {
            $newMode = 'Maintenance';
        }
        elsif ($arg1 eq 'N') {
            $newMode = 'No Charge';
        }
        else {
            $newMode = 'Available';
        }

        my $pcMode = new Config::Properties();
        
        open MODES, "< $showGamesDir/$modeFile"
            or die "unable to open mode file $showGamesDir/$modeFile for writing";
        $pcMode->load(*MODES);
        close MODES;
        
        foreach my $stn (@actOn) {
            $stn =~ s/,$//;
            $pcMode->setProperty(lc($stationInfo[$stn][0]), $newMode);
        }
        
        open MODES, "> $showGamesDir/$modeFile"
            or die "unable to open mode file $showGamesDir/$modeFile for writing";
        $pcMode->store(*MODES, "Station availability as set by Hog");
        close MODES;
        
        print "Selected stations now set to $newMode", br;
    }
    
    # Run everything else multi-threaded
    else {
        # Start one thread running for each station we're sending a command to
        foreach my $stn (@actOn) {
            $stn =~ s/,$//;
            push @hogThreads,
                    [ $stationInfo[$stn][0],                            # English station name
                      $stn,                                             # Station number
                      threads->new(\&execMethod, $stn,
                                   $command, $arg1, $arg2, $arg3),      # Thread object
                      0];                                               # Thread finished flag
            SwitchIcon($stn, $icons{$stationIcon[$stn]}[1]);
            ThreadsDone();
        }
        
        # Wait until all threads have finished executing
        sleep 1 until ThreadsDone();
        
        # Now collect and print results from each thread
        print br, hr;
        foreach my $thrRef (@hogThreads) {
            print h1("Result from " . ${$thrRef}[0]);
            print ${$thrRef}[2]->join;
        }
    }
    
    print end_div;
    print i("Total execution time: ", tv_interval( $totalStartTime ), " seconds"), br;
    # For some reason we're getting error "xxx.play is not a function, on SOME browsers
    #print javascript( "PlaySound('allDone')" ) if defined $allDoneSnd;
    print javascript( "document.allDone.play()" ) if defined $allDoneSnd;
}

print end_html;
exit;

#######################################################################
#######################################################################
# Subroutine to execute a method on a specific PC; Hog2 creates separate
# threads, each running this subroutine, for each PC a command is
# simultaneously being sent to.
#######################################################################
sub execMethod {
    my ($stn, $command, $arg1, $arg2, $arg3) = @_;
    
    my $pcName = $stationInfo[$stn][0];
    my $output;
    
    my $csa = CsaAgent->new($stationInfo[$stn][1], $csaPort, $csaPassword);
    
    ###########################################################
    if ($command eq 'version') {
        my ($success, $result) = $csa->version;
        $output = "version response:" . br . $result;
    }
    ###########################################################
    elsif ($command eq 'authCheck') {
        my $startTimeRef = [gettimeofday];
        my @result = $csa->authCheck;
        my $elapsedTime = tv_interval( $startTimeRef );
        my $success = shift @result;
        $output = pre(
                  "           epochTime = $result[0]\n",
                  "           deltaTime = $result[1]\n",
                  "Elapsed command time = $elapsedTime\n",
                  "  Adjusted deltaTime = ", $result[1] - $elapsedTime, "\n",
                  "          authWindow = $result[2]\n",
                  "       CsaAgent's IP = $result[3]\n",
                  "             Peer IP = $result[4]\n",
                     );
    }
    ###########################################################
    elsif ($command eq 'ps') {
        my ($success, $procRef, $nameRef, $timeRef, $memRef, $pathRef) = $csa->ps;
        my @procId   = @$procRef;
        my @name     = @$nameRef;
        my @userTime = @$timeRef;
        my @memory   = @$memRef;
        my @path     = @$pathRef;
        
        $output = "Running Processes:" . br . "\n" . start_pre .
                  "PID   Name                   User Mode Time  Memory   Path to Executable\n";
        my @indexSortedByPid = sort {$procId[$a] <=> $procId[$b]} (0..scalar(@procId)-1);
        foreach my $index (@indexSortedByPid) {
            $output .= sprintf "%4d  %-20s   %11.6f    %6dK   %s\n",
                       $procId[$index],
                       $name[$index],
                       $userTime[$index],
                       int($memory[$index]/1024),
                       $path[$index];
        }
        $output .= end_pre;
    }
    ###########################################################
    elsif ($command eq 'kill') {
        my ($success, $answer) = $csa->kill( [$arg1, $arg2, $arg3] );
        $output = $success ? "kill succeeded" : "kill FAILED";
        $output .= br . "Returned value = $answer";
    }
    ###########################################################
    elsif ($command eq 'idle') {
        my ($success, $idleTime, $sinceStart) = $csa->idle;
        my $hrs = int($idleTime/3600);
        my $min = int($idleTime%3600/60);
        my $sec = $idleTime - 3600*$hrs - 60*$min;
        $output = "Station idle since $time{'dd-Mon-yy ?H:mm:ssam', time-$idleTime} ";
        $output .= sprintf("(idle for %d:%02d:%02d)",$hrs,$min,$sec) . br;
        $output .= "Station last restarted at $time{'dd-Mon-yy ?H:mm:ssam', time-$sinceStart}";
    }
    ###########################################################
    elsif ($command eq 'volume') {
        my ($success, $left, $right) = $csa->volume($arg1);
        $output = "Left Volume = $left" . br . "Right Volume = $right";
    }
    ###########################################################
    elsif ($command eq 'play') {
        my ($success, $answer) = $csa->play($arg1);
        if ($success) {
            $output = "Available sounds:" . br . "\n" . start_pre;
            foreach my $sound ( @$answer ) {
                        $output .= "    $sound\n";
            }
            $output .= end_pre;
        }
        else {
            $output = "play FAILED: $answer";
        }
    }
    ###########################################################
    elsif ($command eq 'say') {
        my $success= $csa->say($arg1);
        $output = $success ? "say succeeded" : "say FAILED";
    }
    ###########################################################
    elsif ($command eq 'beep') {
        my $success= $csa->beep($arg1, $arg2);
        $output = $success ? "beep succeeded" : "beep FAILED";
    }
    ###########################################################
    elsif ($command eq 'msgBox') {
        my ($success, $answer) = $csa->msgBox($arg1, $arg2, $arg3);
        $output = $success ? "msgBox succeeded" : "msgBox FAILED";
        $output .= br . "Returned value = $answer";
    }
    ###########################################################
    elsif ($command eq 'cmd') {
        my ($success, $answer) = $csa->cmd($arg1, $arg2);
        $output = $success ? "cmd succeeded; " : "cmd FAILED; ";
        $output .= "response to command:" . br . pre( escapeHTML($answer) );
    }
    ###########################################################
    elsif ($command eq 'launch') {
        my ($success, $answer) = $csa->launch($arg1, $arg2, $arg3);
        $output = $success ? "launch succeeded; " : "launch FAILED; ";
        $output .= "response to launch: $answer";
    }
    ###########################################################
    elsif ($command eq 'shutdown') {
        my ($success, $answer) = $csa->shutdown;
        $output = $success ? "shutdown succeeded" : "shutdown FAILED";
    }
    ###########################################################
    elsif ($command eq 'reboot') {
        my ($success, $answer) = $csa->reboot;
        $output = $success ? "reboot succeeded" : "reboot FAILED";
    }
    ###########################################################
    elsif ($command eq 'blockInput') {
        my $success = $csa->blockInput;
        $output = $success ? "blockInput succeeded" : "blockInput FAILED";
    }
    ###########################################################
    elsif ($command eq 'unBlockInput') {
        my $success = $csa->unBlockInput;
        $output = $success ? "unBlockInput succeeded" : "unBlockInput FAILED";
    }
    ###########################################################
    elsif ($command eq 'drives') {
        my ($success, $rootRef, $drNameRef, $serialNumberRef, $fsTypeRef, $driveTypeRef) =
            $csa->drives;
        my @root         = @$rootRef;
        my @drName       = @$drNameRef;
        my @serialNumber = @$serialNumberRef;
        my @fsType       = @$fsTypeRef;
        my @driveType    = @$driveTypeRef;
        
        $output = "Drives:" . br . start_pre . "\n" .
                  "ROOT   NAME          SERIAL NUMBER  FILE SYS    TYPE\n";
        foreach my $index (0..scalar(@root)-1) {
            $output .= sprintf "%3s  %-15s %12d   %-8s  %s\n",
                $root[$index],$drName[$index],$serialNumber[$index],$fsType[$index],$driveType[$index];
        }
        $output .= end_pre;
    }
    ###########################################################
    elsif ($command eq 'putFiles') {
        my ($success, $answer) = $csa->putFiles($arg1, $arg2);
        $output = $success ? "putFiles succeeded; " : "putFiles FAILED; ";
        $output .= "response:" . br . pre( escapeHTML($answer) );
    }
    ###########################################################
    elsif ($command eq 'getFiles') {
        my ($success, $answer) = $csa->getFiles($arg1, $arg2);
        $output = $success ? "getFiles succeeded; " : "getFiles FAILED; ";
        $output .= "response:" . br . pre( escapeHTML($answer) );
    }
    ###########################################################
    elsif ($command eq 'config') {
        my ($success, my $paramRef, my $valueRef) = $csa->config;
        if ($success) {
            $output = "Config command succeeded; returned configuration:" . br . start_pre . "\n";
            foreach my $index (0..scalar(@$paramRef)-1) {
                $output .= "     ${$paramRef}[$index] = ${$valueRef}[$index]\n";
            }
            $output .= end_pre;
        }
        else {
            $output = "Config command failed: $paramRef";
        }
    }
    ###########################################################
    elsif ($command eq 'identify') {
        my $success = $csa->say($pcName);
        $output = $success ? "identify succeeded" : "identify FAILED";
    }
    ###########################################################
    elsif ($command eq 'ping') {
        $output = pre( `ping -c 3 $stationInfo[$stn][1]` );
    }
    ###########################################################
    elsif ($command eq 'setMode') {
        
        my $newMode;
        
        if ($arg1 eq 'M') {
            $newMode = 'Maintenance';
        }
        elsif ($arg1 eq 'N') {
            $newMode = 'No Charge';
        }
        else {
            $newMode = 'Available';
        }

        my $pcMode = new Config::Properties();
        
        open MODES, "< $showGamesDir/$modeFile"
            or die "unable to open mode file $showGamesDir/$modeFile for writing";
        $pcMode->load(*MODES);
        close MODES;
        
        open MODES, "> $showGamesDir/$modeFile"
            or die "unable to open mode file $showGamesDir/$modeFile for writing";
        $pcMode->setProperty(lc($pcName), $newMode);
        $pcMode->store(*MODES, "Station availability as set by Hog");
        close MODES;
        
        $output = "$pcName now set to $newMode";
    }
    ###########################################################

    else {
        $output = "Command not recognized or not implemented by Hog";
    }

    $output .= br . hr . "\n";

    return $output;
}
    
#######################################################################
# Subroutine to run a JavaScript command to replace a PC icon
# in the status grid; call with PC station number and new icon
#######################################################################
sub SwitchIcon {
    my ($station, $newIcon) = @_;
    
    print javascript( "document.images['icon$station'].src = '$rsrcDir/$newIcon'" );

    return;
}

#######################################################################
# Subroutine to check whether any threads have finished running.
# Updates thread status in global @hogThreads and switches icons
# in status grid back to their normal icons as threads complete.
# Returns true if all threads are done.
#######################################################################
sub ThreadsDone {
    our @hogThreads;
    my $allFinished = 1;

    foreach my $thrRef (@hogThreads) {
        if (${$thrRef}[2]->running) {
            $allFinished = 0;
        }
        else {
            next if ${$thrRef}[3];    # Skip this thread if already shown as finished
            ${$thrRef}[3] = 1;
            SwitchIcon( ${$thrRef}[1], $icons{$stationIcon[ ${$thrRef}[1] ]}[0] );
        }
    }
    
    return $allFinished;
}


#######################################################################
# Subroutine to send a "magic packet" to a specified MAC address which
# will activate that PC's Wake On LAN function and power it up.  Only
# argument is the MAC address of the PC to be woken up.
#######################################################################
sub WakeUp {
    my $mac = shift;
    my ($raddr, $them, $proto);
    my $ipAddress = '255.255.255.255';
    my $port = getservbyname('discard', 'udp');
    my $packet;

    foreach (split /:/, $mac) {
        $packet .= chr(hex($_));
    }
    $packet = chr(0xFF) x 6 . $packet x 16;

    # Alocate socket and send packet
    $raddr = gethostbyname($ipAddress);
    $them  = pack_sockaddr_in($port, $raddr);
    $proto = getprotobyname('udp');

    socket(S, AF_INET, SOCK_DGRAM, $proto) or die "socket : $!";
    setsockopt(S, SOL_SOCKET, SO_BROADCAST, 1) or die "setsockopt: $!";

    send(S, $packet, 0, $them) or die "send : $!";
    
    close S;
    
    return "Sent magic packet to $ipAddress:$port with MAC address $mac";
}

#######################################################################
# Subroutines to print JavaScript code to the browser, used much the
# same way that the CGI.pm library is used to generate HTML tags
# (why hasn't someone added something like this to CGI.pm yet?)
#######################################################################
sub start_javascript {
    return '<script type="text/javascript"><!-- Begin' . "\n";
}

sub end_javascript {
    return '//  end --></script>' . "\n";
}

sub javascript {
    my $output = start_javascript();
    map {$output .= "$_\n"} @_;
    $output .= end_javascript();
    return $output;
}
