#!/usr/local/ActivePerl-5.8/bin/perl -w
# $Header$

# Program to send messages to a CsaAgent from the command line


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
# The Original Code is CsaAgent.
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


# Development Notes:
# - Make it so defaults can be set via optional command-line arguments
# - 


use strict;

use lib qw(.);  # This only works if CsaAgent.pm is in the same directory as this file

use CsaAgent;


my $password = 'CHANGE_ME';  # Default authentication password
my $csaPort  = 8013;                   # Default port csaAgent listens on

my $targetIP = shift;
my $command  = $ARGV[0];

$targetIP = inet_ntoa( scalar gethostbyname($targetIP) ) if not ($targetIP =~ /\d+\.\d+\.\d+\.\d+/);


# Create a new CsaAgent object; setting the FTP parameters isn't required
# unless you're going to call the getFiles or putFiles methods
my $obj = CsaAgent->new($targetIP, 8013, 'CHANGE_ME')
            ->ftp('louie.cyberscapearena.net', 'csa', 'CHANGE_ME');

#######################################################################
if ($command eq 'version') {
    my ($success, $answer) = $obj->version;
    print "version: Success=$success, Reply=$answer\n";
}

#######################################################################
elsif ($command eq 'authCheck') {
my @result = $obj->authCheck;
    $success = shift @result;
    print "authCheck: Success=$success",
          ", epochTime =", $result[0],
          ", deltaTime =", $result[1],
          ", authWindow=", $result[2],
          ", agentIP   =", $result[3],
          ", peerIP    =", $result[4],
          "\n";
}

#######################################################################
($success, my $procRef, my $nameRef, my $timeRef, my $memRef, my $pathRef) = $obj->ps;
my @procId   = @$procRef;
my @name     = @$nameRef;
my @userTime = @$timeRef;
my @memory   = @$memRef;
my @path     = @$pathRef;

print "Running Processes returned by ps:\n",
    "PID   Name                   User Mode Time  Memory   Path to Executable\n";
my @indexSortedByPid = sort {$procId[$a] <=> $procId[$b]} (0..scalar(@procId)-1);
foreach my $index (@indexSortedByPid) {
    printf "%4d  %-20s   %11.6f    %6dK   %s\n",
        $procId[$index],
        $name[$index],
        $userTime[$index],
        int($memory[$index]/1024),
        $path[$index];
}

#######################################################################
@result = $obj->reportAll;
$success = shift @result;

@procId        = @{$result[0]};   # Process IDs for each process
@name          = @{$result[1]};   # Names of each process
@userTime      = @{$result[2]};   # User time spent by each process
@memory        = @{$result[3]};   # Current memory usage of each process (bytes)
@path          = @{$result[4]};   # Process path names for each process

my $left       = $result[5];      # Left audio channel volume
my $right      = $result[6];      # Right audio channel volume

my $idleTime   = $result[7];      # Seconds since last user input
my $sinceStart = $result[8];      # Seconds since last machine boot

print "Running Processes returned by reportAll:\n",
    "PID   Name                   User Mode Time  Memory   Path to Executable\n";
@indexSortedByPid = sort {$procId[$a] <=> $procId[$b]} (0..scalar(@procId)-1);
foreach my $index (@indexSortedByPid) {
    printf "%4d  %-20s   %11.6f    %6dK   %s\n",
        $procId[$index],
        $name[$index],
        $userTime[$index],
        int($memory[$index]/1024),
        $path[$index];
}

print "Volume levels returned by reportAll: $left/$right\n";

print "idleTime=$idleTime, sinceStart=$sinceStart\n";

#######################################################################
#($success, $answer) = $obj->killPID(212, 664);
#print "killPID: Success=$success, Response to kill: $answer\n";

#######################################################################
# KillName

#######################################################################
($success, $idleTime, $sinceStart) = $obj->idle;
print "idle: Success=$success, idleTime=$idleTime, sinceStart=$sinceStart\n";

#######################################################################
($success, $left, $right) = $obj->volume;
print "volume: Success=$success, Reply=$left/$right\n";

#######################################################################
($success, $answer) = $obj->play('');
if ($success) {
    print "play succeeded!\n  List of sounds returned:\n";
    foreach my $sound ( @$answer ) {
                print "    $sound\n";
    }
}
else {
    print "play failed: $answer\n";
}

#######################################################################
($success, $answer) = $obj->say('Welcome to the machine');
print "say: Success=$success, Response to say: $answer\n";

#######################################################################
($success, $answer) = $obj->beep(2000, 1000, 3);
print "beep: Success=$success, Response to beep: $answer\n";

#######################################################################
($success, $answer) = $obj->cmd('dir "c:/program files"', '');
print "cmd: Success=$success, Response to cmd: $answer\n";

#######################################################################
#($success, $answer) = $obj->launch('c:/windows/system32/notepad.exe');
#print "launch: Success=$success, Response to launch: $answer\n";

#######################################################################
#($success, $answer) = $obj->shutdown;
#print "shutdown: Success=$success, Response to shutdown: $answer\n";

#######################################################################
#($success, $answer) = $obj->reboot;
#print "reboot: Success=$success, Response to reboot: $answer\n";

#######################################################################
$success = $obj->blockInput;
print "blockInput: Success=$success\n";

#######################################################################
$success = $obj->unBlockInput;
print "unBlockInput: Success=$success\n";

#######################################################################
($success, my $rootRef, my $drNameRef, my $serialNumberRef, my $fsTypeRef, my $driveTypeRef) = $obj->drives;
my @root         = @$rootRef;
my @drName       = @$drNameRef;
my @serialNumber = @$serialNumberRef;
my @fsType       = @$fsTypeRef;
my @driveType    = @$driveTypeRef;

print "Drives:\n",
    "ROOT   NAME          SERIAL NUMBER  FILE SYS    TYPE\n";
foreach my $index (0..scalar(@root)-1) {
    printf "%3s  %-15s %12d   %-8s  %s\n",
        $root[$index],$drName[$index],$serialNumber[$index],$fsType[$index],$driveType[$index];
}

#######################################################################
#($success, $answer) = $obj->putFiles('/home/csa', 'c:/My Music');
#print "putFiles: Success=$success, Response=$answer\n";

#######################################################################
#($success, $answer) = $obj->getFiles('c:/windows/zapotec.bmp', '/home/csa');
#print "getFiles: Success=$success, Response=$answer\n";

#######################################################################
($success, my $paramRef, my $valueRef) = $obj->config;
if ($success) {
    print "Config command succeeded; returned configuration:\n";
    foreach my $index (0..scalar(@$paramRef)-1) {
        print "${$paramRef}[$index] = ${$valueRef}[$index]\n";
    }
}
else {
    print "Config command failed: $paramRef\n";
}

