#!/usr/bin/perl -w

# $Header$

# Status: Cybercafe management status display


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




use strict;

use CGI qw( :standard *table *Tr *pre *div );
use CGI::Carp qw( fatalsToBrowser );
use Config::Properties;
use FindBin qw( $Bin );
use Time::Format;
use Time::HiRes qw( gettimeofday tv_interval );
use Socket;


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
        next if $signature =~ /.*\.(tmp|dat|\d+)$/;    # Some general processes to ignore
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
      start_html({title=>"Hog Status Tool",
                  style=>'hog.css'});


#######################################################################
# Display Webcam and RRDTool graphs at top of page
# Note: This code assumes a cron-like process is regularly saving
# data into the RRD files used here.
#######################################################################

# Create graph showing customers versus time
#my $createCust = <<END;
#/usr/bin/rrdtool graph customers.png \
#--imgformat=PNG \
#--start=-86400 \
#--title="Active Game Stations" \
#--rigid \
#--base=1000 \
#--height=120 \
#--width=500 \
#--upper-limit=40 \
#--lower-limit=0 \
#--vertical-label="Stations" \
#DEF:a="/var/www/html/cacti/rra/louie_currentlyactive_31.rrd":CurrentlyActive:AVERAGE \
#AREA:a#0000FF:"Stations"  \
#GPRINT:a:LAST:"Current\:%8.2lf %s"
#END
#qx{$createCust};

qx{/usr/bin/rrdtool graph customers.png \\
    --imgformat=PNG \\
    --start=-86400 \\
    --title="Active Game Stations" \\
    --rigid \\
    --base=1000 \\
    --height=120 \\
    --width=500 \\
    --upper-limit=40 \\
    --lower-limit=0 \\
    --vertical-label="Stations" \\
    DEF:a="/var/www/html/cacti/rra/louie_currentlyactive_31.rrd":CurrentlyActive:AVERAGE \\
    AREA:a#0000FF:"Stations"  \\
    GPRINT:a:LAST:\"Current\\:%8.2lf %s\"
};

# Create graph showing router traffic versus time
#my $createTraf = <<END;
#/usr/bin/rrdtool graph traffic.png \
#--imgformat=PNG \
#--start=-86400 \
#--title="Router Traffic" \
#--rigid \
#--base=1000 \
#--height=120 \
#--width=500 \
#--alt-autoscale-max \
#--lower-limit=0 \
#--vertical-label="bits per second" \
#DEF:a="/var/www/html/cacti/rra/router_traffic_in_15.rrd":traffic_in:AVERAGE \
#DEF:b="/var/www/html/cacti/rra/router_traffic_in_15.rrd":traffic_out:AVERAGE \
#CDEF:cdefa=a,8,* \
#CDEF:cdefe=b,8,* \
#AREA:cdefa#00CF00:"Inbound"  \
#GPRINT:cdefa:LAST:" Current\:%8.2lf %s"  \
#GPRINT:cdefa:AVERAGE:"Average\:%8.2lf %s"  \
#GPRINT:cdefa:MAX:"Maximum\:%8.2lf %s\n"  \
#LINE1:cdefe#002A97:"Outbound"  \
#GPRINT:cdefe:LAST:"Current\:%8.2lf %s"  \
#GPRINT:cdefe:AVERAGE:"Average\:%8.2lf %s"  \
#GPRINT:cdefe:MAX:"Maximum\:%8.2lf %s"
#END
#qx{createTraf};
qx{/usr/bin/rrdtool graph traffic.png \\
    --imgformat=PNG \\
    --start=-86400 \\
    --title="Router Traffic" \\
    --rigid \\
    --base=1000 \\
    --height=120 \\
    --width=500 \\
    --alt-autoscale-max \\
    --lower-limit=0 \\
    --vertical-label="bits per second" \\
    DEF:a="/var/www/html/cacti/rra/router_traffic_in_15.rrd":traffic_in:AVERAGE \\
    DEF:b="/var/www/html/cacti/rra/router_traffic_in_15.rrd":traffic_out:AVERAGE \\
    CDEF:cdefa=a,8,* \\
    CDEF:cdefe=b,8,* \\
    AREA:cdefa#00CF00:\"Inbound\"  \\
    GPRINT:cdefa:LAST:\" Current\\:%8.2lf %s\"  \\
    GPRINT:cdefa:AVERAGE:\"Average\\:%8.2lf %s\"  \\
    GPRINT:cdefa:MAX:\"Maximum\\:%8.2lf %s\\n\"  \\
    LINE1:cdefe#002A97:\"Outbound\"  \\
    GPRINT:cdefe:LAST:\"Current\\:%8.2lf %s\"  \\
    GPRINT:cdefe:AVERAGE:\"Average\\:%8.2lf %s\"  \\
    GPRINT:cdefe:MAX:\"Maximum\\:%8.2lf %s\"
};

print <<END;
<p><b><font size="5">Cyberscape Arena Status Display</font></b></p>
<p><span style="position: absolute; left: 11; top: 77">
<img border="0" src="customers.png" width="352" height="240"></span><span style="position: absolute; left: 373; top: 8"><img border="0" src="file:///C:/Documents%20and%20Settings/Forrest/Desktop/people.png" width="391" height="153"></span></p>
<p><span style="position: absolute; left: 373; top: 166">
<img border="0" src="traffic.png" width="391" height="153"></span></p>
END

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


print end_html;
exit;

