#!/usr/bin/perl -w

# $Header$

# Hog2: Version 2 of "Hand 'o God" cybercafe management user interface
# Version 1 by Greg Bloom: used HTTP CsaClient
# Version 2 by Forrest Thiessen: using SOAP CsaAgent, adding PC status display, multithreading

# Note: Because this program uses threading, it's unlikely to work correctly on Windows

# Development Notes:
# - Add (non-Csa) mode setting function
# - Convert 'idle' responses to days-hours-min-sec
# - Vertically align process names in grid when a station has more than one running
# - Periodically (at ShowGames scan rate) refresh the display
# - Display time since last ShowGames scan
# - Add a refresh button
# - Refresh the grid after command execution?
# - Display RTT for authCheck, subtract it from deltaTime
# - Make grid icons do something visual if PC is "in use" but has idle time
#   over a certain threshold
# - Figure out best way to reset (or not) multiple selected PCs after a
#   command to avoid inadvertantly sending commands to unintended PCs;
#   maybe just a confirmation dialog box if more than one PC checked?
# - Programmatically generate JavaScript initialization from Perl data structures
# - Modify code to use appropriate blinking icon, not always same one
# - Is there an easy, simple, and consistent way to integrate the sound playlist into the
#   user interface, so available sounds show up as a pull-down menu for arg1?
# - Make status grid lines lighter
# - Try to make everything work with Mozilla, IE, and Opera (currently have a problem
#   with font sizes and text box background colors)

# New CsaAgent Features / Improvements
# - Consider adding a "killByName" feature to CsaAgent to kill processes by
#   name or regex
# - Consider adding a "poll" method to CsaAgent that returns processes,
#   volume level, idle time, boot time, CD present, blockInput status, etc.
#   "poll" would be used by ShowGames2 scans, instead of "ps"
# - Make msgBox pop to front of all windows
# - Screen capture
# - Add processor and/or bandwidth utilization to some CsaMethod's returned data
# - Figure out why CsaAgent.pm doesn't get correct local IP on Louie

# Features for Hog3:
# - Integration with Librarian and Customer Database
# - Consider integration with Totals
# - Scripting: ability to define your own command scripts
# - More flexibility on placing icons on status grid--not just a
#   rigid table layout; also, ability to use a custom background, such
#   as a floorplan.
# - Keep a local cache of station status so that icons change
#   immediately rather than waiting for next ShowGames scan
# - Convert styling to full CSS
# - Use an iconic way to display station volume levels and to allow volume to
#   be changed in a GUI way?


use strict;

use CGI qw( :standard *table *Tr *pre );
use CGI::Carp qw( fatalsToBrowser );
use FindBin qw( $Bin );
use Time::HiRes qw( time );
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

# The file where ShowGames saves PC status for the current scan cycle
my $showGamesFile = '/var/www/html/ShowGames/usage.csv';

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
);

my $rsrcDir    = 'resources';
my $allDoneSnd = 'finished.wav';


# Hash mapping machine states to icon files to display representing those states
my %icons = (
    'off'                     => 'icon0.gif',
    'inactive'                => 'icon0.gif',
    'maintenance'             => 'icon3.gif',
    'no charge'               => 'icon4.gif',
    'c:\windows\explorer.exe' => 'icon1.gif',   # A hack: all active machines run this process
    'in use'                  => 'icon2.gif',   # Another hack: this entry only used internally
    'no data'                 => 'icon0.gif',   # Also only used internally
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
    ['beep',         "Beep PC speaker", "Beep frequency", "Beep frequency", "Beep duration"],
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
    ['config',       "Show/change CsaAgent configuration", "[Parameter name]", "[Parameter value]", ""],
    ['identify',     "Have PC say its station name", "", "", ""],
    ['wakeUp',       "Turn PC power on", "", "", ""],
    ['ping',         "Ping stations", "", "", ""],
              );
 

my (@sgItems, $signature, $station, $state, $name, $icon);
my (@stationIcon, @stationProc);

#######################################################################
# Read and parse the usage.csv file created by ShowGames
#######################################################################

# Initialize the status arrays, because sometimes ShowGames misses stations
for (my $i=1; $i<=@stationInfo; $i++) {
    $stationIcon[$i] = $icons{'no data'};
    $stationProc[$i] = '';
}

open USAGE, $showGamesFile or die "Can't open station status file $showGamesFile";

while (<USAGE>) {
    chomp; @sgItems = split /, /;
    
    $signature = $sgItems[7];
    $signature =~ tr/A-Z/a-z/;   # Convert process path (not a "signature" yet) to lower case
    
    my $station = $sgItems[6];
    $station =~ s/Station //;    # Gives us a numeric station number (1-27)

    if ($icon = $icons{$signature}) {
	$stationIcon[$station] = $icon;
    }
    else {
        next if $signature =~ /.*\.(tmp)|(dat)$/;      # Some general processes to ignore
        $signature =~ s/.*\\(.*\\.*$)/$1/;             # Convert process path to "signature"
        next if $ignoreSignatures{$signature};
        $stationIcon[$station] = $icons{'in use'};
        if ($name = $gameSignatures{$signature}) {
            $stationProc[$station] .= "$name".br;     # Append in case there's more than one game running
        }
        else {
	    $signature =~ s/.*\\(.*)$/$1/;             # Strip unknowns down to filename
            $stationProc[$station] = "$signature".br;
        }
    }
}

close USAGE;


#######################################################################
# JavaScript code
#######################################################################

print header, start_html("Hand o' God II");

print <<END;
<script type="text/javascript">
<!-- Begin

var cmdDesc=new Array()
cmdDesc[0]="Display CsaAgent version"
cmdDesc[1]="Return testing information"
cmdDesc[2]="Display running processes"
cmdDesc[3]="Kill processes"
cmdDesc[4]="Display idle time and time of last boot"
cmdDesc[5]="Set/show current volume setting"
cmdDesc[6]="Play a sound"
cmdDesc[7]="Text-to-speech"
cmdDesc[8]="Beep PC speaker"
cmdDesc[9]="Display message box"
cmdDesc[10]="Run an NT command"
cmdDesc[11]="Launch an application"
cmdDesc[12]="Shutdown PC"
cmdDesc[13]="Reboot PC"
cmdDesc[14]="Lock keyboard and mouse"
cmdDesc[15]="Unlock keyboard & mouse"
cmdDesc[16]="Report mounted disk drives"
cmdDesc[17]="Transfer files to PC"
cmdDesc[18]="Transfer files from PC"
cmdDesc[19]="Show/change CsaAgent configuration"
cmdDesc[20]="Have PC say its station name"
cmdDesc[21]="Turn PC power on"
cmdDesc[22]="Ping stations"

var arg1Desc=new Array()
arg1Desc[0]=""
arg1Desc[1]=""
arg1Desc[2]=""
arg1Desc[3]="[Process ID]"
arg1Desc[4]=""
arg1Desc[5]="[New volume level]"
arg1Desc[6]="[Sound file]"
arg1Desc[7]="Message to speak"
arg1Desc[8]="Beep frequency"
arg1Desc[9]="Message"
arg1Desc[10]="Command"
arg1Desc[11]="Application path"
arg1Desc[12]=""
arg1Desc[13]=""
arg1Desc[14]=""
arg1Desc[15]=""
arg1Desc[16]=""
arg1Desc[17]="Source path on server"
arg1Desc[18]="Source path on PC"
arg1Desc[19]="[Parameter name]"
arg1Desc[20]=""
arg1Desc[21]=""
arg1Desc[22]=""

var arg2Desc=new Array()
arg2Desc[0]=""
arg2Desc[1]=""
arg2Desc[2]=""
arg2Desc[3]="[Process ID]"
arg2Desc[4]=""
arg2Desc[5]=""
arg2Desc[6]=""
arg2Desc[7]=""
arg2Desc[8]="Beep frequency"
arg2Desc[9]="Flags"
arg2Desc[10]="[Directory to run in]"
arg2Desc[11]="[Arguments]"
arg2Desc[12]=""
arg2Desc[13]=""
arg2Desc[14]=""
arg2Desc[15]=""
arg2Desc[16]=""
arg2Desc[17]="Target path on PC"
arg2Desc[18]="Target path on server"
arg2Desc[19]="[Parameter value]"
arg2Desc[20]=""
arg2Desc[21]=""
arg2Desc[22]=""

var arg3Desc=new Array()
arg3Desc[0]=""
arg3Desc[1]=""
arg3Desc[2]=""
arg3Desc[3]="[Process ID]"
arg3Desc[4]=""
arg3Desc[5]=""
arg3Desc[6]=""
arg3Desc[7]=""
arg3Desc[8]="Beep duration"
arg3Desc[9]="Window title"
arg3Desc[10]=""
arg3Desc[11]="[Directory to run in]"
arg3Desc[12]=""
arg3Desc[13]=""
arg3Desc[14]=""
arg3Desc[15]=""
arg3Desc[16]=""
arg3Desc[17]=""
arg3Desc[18]=""
arg3Desc[19]=""
arg3Desc[20]=""
arg3Desc[21]=""
arg3Desc[22]=""


function updateHelp(which) {
document.getElementById('cmdHelp').innerHTML=cmdDesc[which.selectedIndex];
document.getElementById('arg1Help').innerHTML=arg1Desc[which.selectedIndex];
if (arg1Desc[which.selectedIndex] == "")
    { document.cmdEntry.arg1.disabled = true;
      document.cmdEntry.arg1.style.background = 'grey'; }
else
    { document.cmdEntry.arg1.disabled = false;
      document.cmdEntry.arg1.style.background = 'white'; }
document.getElementById('arg2Help').innerHTML=arg2Desc[which.selectedIndex];
if (arg2Desc[which.selectedIndex] == "")
    { document.cmdEntry.arg2.disabled = true;
      document.cmdEntry.arg2.style.background = 'grey'; }
else
    { document.cmdEntry.arg2.disabled = false;
      document.cmdEntry.arg2.style.background = 'white'; } 
document.getElementById('arg3Help').innerHTML=arg3Desc[which.selectedIndex];
if (arg3Desc[which.selectedIndex] == "")
    { document.cmdEntry.arg3.disabled = true;
      document.cmdEntry.arg3.style.background = 'grey'; }
else
    { document.cmdEntry.arg3.disabled = false;
      document.cmdEntry.arg3.style.background = 'white'; }
}

function checkAll(field) {
    for (i = 0; i < field.length; i++)
	field[i].checked = true ;
}

function clearAll(field) {
    for (i = 0; i < field.length; i++)
	field[i].checked = false ;
}

function PlaySound(soundobj) {
  var thissound = eval("document."+soundobj);
  thissound.Play();
}

//  End -->
</script>
END

#######################################################################
# Display controls at top of page
#######################################################################

print h1("Hand o' God II");

print embed({name=>'allDone',
             src=>"$rsrcDir/$allDoneSnd",
             autostart=>'false',
             hidden=>'true'});

print start_form({name=>'cmdEntry'});

print start_table;

print start_Tr;
print td( {width=>'200'},
          popup_menu({name=>'command', onChange=>'updateHelp(document.cmdEntry.command)',
	        values=>[qw(version authCheck ps kill idle volume play say beep
			    msgBox cmd launch shutdown reboot blockInput unBlockInput
			    drives putFiles getFiles config identify wakeUp ping)]}) );
print td( textfield('arg1') ), td( textfield('arg2') ), td( textfield('arg3') ), "\n";
print end_Tr;

print start_Tr;
print td( span({id=>'cmdHelp',  align=>'left', style=>'font:italic 10px Arial'}, '') ),
      td( span({id=>'arg1Help', align=>'left', style=>'font:italic 10px Arial'}, '') ),
      td( span({id=>'arg2Help', align=>'left', style=>'font:italic 10px Arial'}, '') ),
      td( span({id=>'arg3Help', align=>'left', style=>'font:italic 10px Arial'}, '') ), "\n";
print end_Tr;

print end_table;

print p,
      submit(name=>'Execute'), " ",
      button({name=>'Check All', onClick=>'checkAll(document.cmdEntry.actOn)'}), " ",
      button({name=>'Clear All', onClick=>'clearAll(document.cmdEntry.actOn)'});



#######################################################################
# Now print the game station grid
#######################################################################

print start_table({border=>'1', style=>"border-collapse: collapse", width=>'800'}), "\n";

for (my $row=0; $row < scalar @grid; $row++) {
    print start_Tr, "\n";
    for (my $col=0; $col < scalar @{$grid[$row]}; $col++) {
        $station = $grid[$row][$col];
	if ($station) {
	    print td( {width=>'25%'},          # This really ought to be a computed width
		      checkbox({name    => 'actOn',
                                checked => 0,
                                value   => "$station,",
                                label   => $stationInfo[$station][0]}), br,
		      img({name => "icon".$station,
                           src  => "$rsrcDir/".$stationIcon[$station]}),
		      span({style => 'vertical-align: top'},
                           font({size => '+1'},
                                i($stationProc[$station])))
                    ), "\n";
	}
	else {
	    print td;   # Blank cell in grid
	}
    }
    print end_Tr, "\n";
}

print end_table, end_form;

#######################################################################
# Force initial display of help text
#######################################################################

print javascript( 'updateHelp(document.cmdEntry.command)' );

#######################################################################
# And here's where we execute the commands that we've been given
#######################################################################

if (param()) {
    my @actOn   = sort { $a <=> $b } param('actOn');
    my $command = param('command');
    my $arg1    = param('arg1');  undef $arg1 if $arg1 eq '';
    my $arg2    = param('arg2');  undef $arg2 if $arg2 eq '';
    my $arg3    = param('arg3');  undef $arg3 if $arg3 eq '';
    
    # Turn off buffering so we get real-time output from here on
    $| = 1;
    
    # Run the method on each requested station in different threads
    print "Working . . .";

    #my @hogThreads;
    foreach my $stn (@actOn) {
        $stn =~ s/,$//;
        push @hogThreads,
                [ $stationInfo[$stn][0],                            # English station name
                  $stn,                                             # Station number
                  threads->new(\&execMethod, $stn,
                               $command, $arg1, $arg2, $arg3),      # Thread object
                  0];                                               # Thread finished flag
        SwitchIcon($stn, "icon0.gif");
        ThreadsDone();
    }
    
    # Wait until all threads have finished executing    
#    while ( not ThreadsDone() ) {
#	print ".";
#        sleep 1;
#    }
    sleep 1 until ThreadsDone();
    
    # Now collect and print results from each thread
    print br, hr;
    
    foreach my $thrRef (@hogThreads) {
	print h1("Result from " . ${$thrRef}[0]);
	print ${$thrRef}[2]->join;
    }
}

print javascript( "PlaySound('allDone')" );

print end_html;
exit;

#######################################################################
# Subroutine to execute a method on a specific PC
#######################################################################
sub execMethod {
        my ($stn, $command, $arg1, $arg2, $arg3) = @_;
        
        my $pcName = $stationInfo[$stn][0];
        my $output;
        
        my $csa = CsaAgent->new($stationInfo[$stn][1], $csaPort, $csaPassword);

        if ($command eq 'version') {
            my ($success, $result) = $csa->version;
	    $output = "Success=$success, Result:" . br . $result;
        }
        
        elsif ($command eq 'authCheck') {
            my @result = $csa->authCheck;
            my $success = shift @result;
            $output = "authCheck: Success=$success" . br . start_pre .
                      "       epochTime = " . $result[0] . br .
                      "       deltaTime = " . $result[1] . br .
                      "      authWindow = " . $result[2] . br .
                      "   CsaAgent's IP = " . $result[3] . br .
                      "         Peer IP = " . $result[4] . br .
                      end_pre;
        }
        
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
        
        elsif ($command eq 'kill') {
            my ($success, $answer) = $csa->kill( [$arg1, $arg2, $arg3] );
            $output = "kill: Success=$success, Response to kill: $answer";
        }
        
        elsif ($command eq 'idle') {
            my ($success, $idleTime, $sinceStart) = $csa->idle;
            $output = "idle: Success=$success, idleTime=$idleTime, sinceStart=$sinceStart";
        }
        
        elsif ($command eq 'volume') {
            my ($success, $left, $right) = $csa->volume($arg1);
            $output = "volume: Success=$success, Reply=$left/$right";
        }
        
        elsif ($command eq 'play') {
            my ($success, $answer) = $csa->play($arg1);
            if ($success) {
                $output = "play succeeded!  List of sounds returned:" . br . "\n" . start_pre;
                foreach my $sound ( @$answer ) {
                            $output .= "    $sound\n";
                }
                $output .= end_pre;
            }
            else {
                $output = "play failed: $answer";
            }
        }
        
        elsif ($command eq 'say') {
            my ($success, $answer) = $csa->say($arg1);
            $output = "say: Success=$success, Response to say: $answer";
        }
        
        elsif ($command eq 'beep') {
            my ($success, $answer) = $csa->beep($arg1, $arg2);
            $output = "beep: Success=$success, Response to beep: $answer";
        }
        
        elsif ($command eq 'msgBox') {
            my ($success, $answer) = $csa->msgBox($arg1, $arg2, $arg3);
            $output = "msgBox: Success=$success, result=$answer";
        }
        
        elsif ($command eq 'cmd') {
            my ($success, $answer) = $csa->cmd($arg1, $arg2);
            $output = "cmd: Success=$success, Response to cmd:";
            $output .= pre( escapeHTML($answer) );
        }
        
        
        elsif ($command eq 'launch') {
            my ($success, $answer) = $csa->launch($arg1, $arg2, $arg3);
            $output = "launch: Success=$success, Response to launch: $answer";
        }
        
        elsif ($command eq 'shutdown') {
            my ($success, $answer) = $csa->shutdown;
            $output = "shutdown: Success=$success, Response to shutdown: $answer";
        }
        
        elsif ($command eq 'reboot') {
            my ($success, $answer) = $csa->reboot;
            $output = "reboot: Success=$success, Response to reboot: $answer";
        }
        
        elsif ($command eq 'blockInput') {
            my $success = $csa->blockInput;
            $output = "blockInput: Success=$success";
        }
        
        elsif ($command eq 'unBlockInput') {
            my $success = $csa->unBlockInput;
            $output = "unBlockInput: Success=$success";
        }
        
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
        
        elsif ($command eq 'putFiles') {
            my ($success, $answer) = $csa->putFiles($arg1, $arg2);
            $output = "putFiles: Success=$success, Response=";
            $output .= pre( escapeHTML($answer) );
        }
        
        elsif ($command eq 'getFiles') {
            my ($success, $answer) = $csa->getFiles($arg1, $arg2);
            $output = "getFiles: Success=$success, Response=";
            $output .= pre( escapeHTML($answer) );
        }
        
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
        
        elsif ($command eq 'identify') {
            my $success = $csa->say($pcName);
            $output = "Success=$success";
        }
        
        elsif ($command eq 'wakeUp') {
            $output = WakeUp( $stationInfo[$stn][2] );
        }
        
        elsif ($command eq 'ping') {
            $output = pre( `ping -c 3 $stationInfo[$stn][1]` );
        }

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
            SwitchIcon( ${$thrRef}[1], $stationIcon[ ${$thrRef}[1] ] );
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
    return "<script type=\"text/javascript\"><!-- Begin\n";
}

sub end_javascript {
    return "//  End --></script>\n";
}

sub javascript {
    my $output = start_javascript;
    map {$output .= "$_\n"} @_;
    $output .= end_javascript;
    return $output;
}
