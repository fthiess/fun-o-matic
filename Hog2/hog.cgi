#!/usr/bin/perl -w

# $Header$

# Hog: "Hand 'o God" cybercafe management user interface


# ***** BEGIN LICENSE BLOCK *****
# Version: MPL 1.1/GPL 2.0/LGPL 2.1
#
# The contents of this file are subject to the Mozilla Public License Version
# 1.1 (the "License"); you may not use this file except in compliance with
# the License. You may obtain a copy of the License at
# http://www.mozilla.org/MPL/
#
# Software distributed under the License is distributed on an "AS IS" basis,
# WITHOUT WARRANTY OF ANY KIND, either express or implied. See the License
# for the specific language governing rights and limitations under the
# License.
#
# The Original Code is Hand o' God (Hog).
#
# The Initial Developer of the Original Code is
# Cyberscape Enterprises, Inc.
# Portions created by the Initial Developer are Copyright (C) 2003-2004
# the Initial Developer. All Rights Reserved.
#
# Contributor(s):
#   Forrest Thiessen (thiessen@cyberscapearena.com)
#   Gregory Bloom (Gregory.Bloom@gmail.com)
#
# Alternatively, the contents of this file may be used under the terms of
# either the GNU General Public License Version 2 or later (the "GPL"), or
# the GNU Lesser General Public License Version 2.1 or later (the "LGPL"),
# in which case the provisions of the GPL or the LGPL are applicable instead
# of those above. If you wish to allow use of your version of this file only
# under the terms of either the GPL or the LGPL, and not to allow others to
# use your version of this file under the terms of the MPL, indicate your
# decision by deleting the provisions above and replace them with the notice
# and other provisions required by the GPL or the LGPL. If you do not delete
# the provisions above, a recipient may use your version of this file under
# the terms of any one of the MPL, the GPL or the LGPL.
#
# ***** END LICENSE BLOCK *****


# Note: Because this program uses threading, it's unlikely to work correctly on Windows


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

my $configFile = "$Bin/hog.conf";   # Configuration file to be used by Hog


#######################################################################
# Read config file; see associated config file for details on data structures
#######################################################################
our $showGamesDir;      # Directory where ShowGames stores information
our $showGamesFile;     # Name of ShowGames current status file
our $modeFile;          # Name of ShowGames station mode file
our $csaPort;           # Port to use to communicate with CsaAgents
our $csaPassword;       # Authentication password to use with CsaAgents
our $csaFTPserver;      # Server to use for getFiles and putFiles FTP transfers
our $csaFTPaccount;     # Account to use for getFiles and putFiles FTP transfers
our $csaFTPpassword;    # Password to use for getFiles and putFiles FTP transfers
our %gameSignatures;    # Hash containing conversions of process signatures to English names
our %ignoreSignatures;  # Hash containing signatures of processes to ignore
our $rsrcDir;           # Directory containing icon and sound resource files
our $allDoneSnd;        # Sound to play when all requested actions are done
our %icons;             # Icons representing different station states
our @grid;              # 2D layout of stations into a floor plan grid
our @stationInfo;       # Names, IP and MAC addresses for each station

unless (my $result = do $configFile) {
    die "couldn't read config file $configFile: $@"   if $@;
    die "couldn't do config file $configFile: $!"     unless defined $result;
    die "couldn't run config file $configFile"        unless $result;
}


#######################################################################
# Initialize data structures used internally
#######################################################################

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
                  style=>'hog.css'}),
      start_div({align=>'center'}),
      img({src=>"$rsrcDir/title.png",
           alt=>"Hand o' God"}),
      "\n";

#######################################################################
# JavaScript code used by Hog
#######################################################################

print start_javascript();

print <<END;
var cmdDesc  = new Array();
var arg1Desc = new Array();
var arg2Desc = new Array();
var arg3Desc = new Array();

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
    if (total == 0) {
        alert("No stations selected");
        return false;
    }
    if (total < 2) { return true; }
    return confirm("Execute against "+total+" stations?");
}

END

for (my $i=0; $i < @hogCmds; $i++) {
    print "cmdDesc[$i] =\"$hogCmds[$i][1]\";\n";
    print "arg1Desc[$i]=\"$hogCmds[$i][2]\";\n";
    print "arg2Desc[$i]=\"$hogCmds[$i][3]\";\n";
    print "arg3Desc[$i]=\"$hogCmds[$i][4]\";\n";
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

print submit({name=>'Execute', value=>'Execute', onClick=>'return SafetyCheck()'}), " ",
      submit({name=>'Refresh', value=>'Refresh'}), " ",
      button({name=>'Check All', onClick=>'CheckAll(document.cmdEntry.actOn)'}), " ",
      button({name=>'Clear All', onClick=>'ClearAll(document.cmdEntry.actOn)'}), br, "\n";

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
            print td( div({class=>'stationName'},
			  checkbox({name    => 'actOn',
				    checked => 0,
				    value   => "$station,",
				    label   => $stationInfo[$station][0],
				   }) ),
		      div({class => 'procList'}, $stationProc[$station]),
		      img({name  => "icon".$station,
			   class => 'stationIcon',
                           src   => "$rsrcDir/".$icons{$stationIcon[$station]}[0],
                           alt   => $stationIcon[$station],
                           }),
                    ), "\n";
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

print javascript( 'UpdateHelp(document.cmdEntry.command);' );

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
    
    print span({name=>'working', id=>'working'}, "Working . . ."),
          br,
          start_div({class=>'results'});

    $totalStartTime = [gettimeofday];

    # Some commands that don't interact with CsaAgent run slower
    # if multithreaded (like 'wakeUp') or are dangerous because they
    # use shared data structures (like 'setMode'); so instead
    # we catch those here and run them in a single thread
    if ($command eq 'wakeUp') {
        print hr, h1("Results:"), start_div({class=>'resultText'});
        foreach my $stn (@actOn) {
            $stn =~ s/,$//;
            print WakeUp( $stationInfo[$stn][2] ), br;
        }
        print end_div;
    }
    elsif ($command eq 'setMode') {
        print SetMode( lc($arg1), \@actOn ), br;
    }
    
    # Run all other commands multi-threaded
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
        print hr;
        foreach my $thrRef (@hogThreads) {
            print h1("Result from " . ${$thrRef}[0]);
            print div({class=>'resultText'}, ${$thrRef}[2]->join), hr;
        }
    }
    
    print end_div;   # End of "results" class
    print br, i("Total execution time: ", tv_interval( $totalStartTime ), " seconds"), br;
    
    print javascript( "document.getElementById('working').innerHTML='';" );
    
    # For some reason we're getting error "xxx.play is not a function, on SOME browsers
    #print javascript( "PlaySound('allDone')" ) if defined $allDoneSnd;
    print javascript( "document.allDone.play();" ) if defined $allDoneSnd;
}

print end_html;
exit;

#######################################################################
#######################################################################
# Subroutine to execute a method on a specific PC; Hog creates separate
# threads, each running this subroutine, for each PC a command is
# simultaneously being sent to.
#######################################################################
sub execMethod {
    my ($stn, $command, $arg1, $arg2, $arg3) = @_;
    
    my $pcName = $stationInfo[$stn][0];
    my $output;
    
    my $csa = CsaAgent->new($stationInfo[$stn][1], $csaPort, $csaPassword)
                      ->ftp($csaFTPserver, $csaFTPaccount, $csaFTPpassword);
    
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


    else {
        $output = "Command not recognized or not implemented by Hog";
    }

    $output .= br . "\n";

    return $output;
}
    
#######################################################################
# Subroutine to run a JavaScript command to replace a PC icon
# in the status grid; call with PC station number and new icon
#######################################################################
sub SwitchIcon {
    my ($station, $newIcon) = @_;
    
    print javascript( "document.images['icon$station'].src = '$rsrcDir/$newIcon';" );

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
    
    return "Sent magic packet to UDP address $ipAddress port $port with MAC address $mac";
}

#######################################################################
# Subroutine to change the mode of selected game stations
#######################################################################
sub SetMode {
    my $reqMode = shift;
    my $stationListRef = shift;
    
    my $output = hr . h1("Result:");
    
    my $newMode;
    if ($reqMode eq 'm') {
        $newMode = 'Maintenance';
    }
    elsif ($reqMode eq 'n') {
        $newMode = 'No Charge';
    }
    else {
        $newMode = 'Available';  # If they didn't pick "M" or "N" we assume "A"
    }

    my $pcMode = new Config::Properties();
    
    open MODES, "< $showGamesDir/$modeFile"
        or die "unable to open mode file $showGamesDir/$modeFile for reading";
    $pcMode->load(*MODES);
    close MODES;
    
    foreach my $stn ( @{$stationListRef} ) {
        $stn =~ s/,$//;
        $pcMode->setProperty(lc($stationInfo[$stn][0]), $newMode);
    }
    
    open MODES, "> $showGamesDir/$modeFile"
        or die "unable to open mode file $showGamesDir/$modeFile for writing";
    $pcMode->store(*MODES, "Station availability as set by Hog");
    close MODES;
    
    $output .= div({class=>'resultText'}, "Selected stations now set to $newMode") . br;
    
    return $output;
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
