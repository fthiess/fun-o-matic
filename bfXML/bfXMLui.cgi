#!/usr/bin/perl -w
#!/usr/local/ActivePerl-5.8/bin/perl -w
#$Header$

# CGI User interface for bfXML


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
# The Original Code is bfXML.
#
# The Initial Developer of the Original Code is
# Cyberscape Enterprises, Inc.
# Portions created by the Initial Developer are Copyright (C) 2003-2004
# the Initial Developer. All Rights Reserved.
#
# Contributor(s):
#   Forrest Thiessen (thiessen@cyberscapearena.com)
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
# - Displayed round start time seems to be off by an hour from what
#   parser says it should be
# - Firefox doesn't reload the kill map, probably thinking it hasn't
#   changed; is there a way to force it to reload it?

# Future:
# - Rotating 3D kill map; maybe use Flash?

use strict;

use CGI qw/:standard *table *Tr/;
use DBI;
use GD;

#######################################################################
# Installation-Specific Parameters
#######################################################################
my $dbServer = 'louie.cyberscapearena.net';
my $db       = 'bfXML';
my $dbUser   = 'bfXML';
my $dbPass   = 'CHANGE_ME';

my $mapDir = 'mapImages/';       # Directory containing map images for kill maps
my $resultFile = 'killMap.png';  # File kill maps will be saved into

my $team1Color   = '#ffeeee';
my $team2Color   = '#eeeeff';
my $neutralColor = '#eeeeee';

my $maxRows = 20;     # Maximum number of rows of data to display on a page
#######################################################################


my $sortAsc = '<font>&#9650;</font>';  # Up-triangle character
my $sortDes = '<font>&#9660;</font>';  # Down-triangle character

my $myURL = url;

my $dbh = DBI->connect("dbi:mysql:$db:$dbServer", $dbUser, $dbPass, {RaiseError => 1});

print header,
      start_html({title=>'bfXML Game Statistics',
                  style=>'bfXML.css'});

print h5('NOTICE: This version is incomplete; it is for testing only!');

my $show = param('show');
if (not defined $show or $show eq 'playerList') {
    playerList();
}
elsif ($show eq 'playerHistory') {
    playerHistory();
}
elsif ($show eq 'roundInfo') {
    roundInfo();
}
elsif ($show eq 'clanList') {
    print h1('clanList not yet implemented');
}
elsif ($show eq 'clanInfo') {
    print h1('clanInfo not yet implemented');
}
else {
    print h1('Command not recognized.');
}

$dbh->disconnect;

print end_html;

exit;


#######################################################################
# The following subroutines implement the user interface commands
#######################################################################
sub playerList {
    my @columns =
            #Width,Param,      DB Field Name, Column Heading
            ([17, 'name',     'name',         'Player'],
             [ 5, 'skill',    'skill',        'Skill'],
             [ 5, 'score',    'score',        'Score'],
             [ 5, 'rounds',   'rounds',       'Rounds'],
             [ 5, 'hk',       'hk',           'HK'],
             [ 5, 'bk',       'bk',           'BK'],
             [ 5, 'sk',       'sk',           'SK'],
             [ 5, 'tk',       'tk',           'TK'],
             [ 5, 'deaths',   'deaths',       'Deaths'],
             [ 5, 'fc',       'fc',           'FC'],
             [ 5, 'fd',       'fd',           'FD'],
             [ 5, 'ctf',      'ctf',          'CTF'],
             [ 8, 'alive1',   'aliveTeam1',   'Alive 1'],
             [ 8, 'alive2',   'aliveTeam2',   'Alive 2'],
             [11, 'lastSeen', 'lastSeen',     'Last Seen'],
            );

    my $sortBy = param('sortBy');
    $sortBy = 'skill' if not defined $sortBy;
    my $sqlSortBy = ValidateSort(\@columns, $sortBy);

    my $sortDir = param('sortDir');
    $sortDir = 'desc' unless $sortDir eq 'asc';
    
    my $startAt = param('startAt');
    $startAt = 0 if not defined $startAt;


    my $sth1;
    $sth1 = $dbh->prepare("SELECT playerID, name, clanID, lastSeen, score,
                                hk, bk, sk, tk, deaths, fc, fd, ctf,
                                aliveTeam1, aliveTeam2, skill, rounds
                            FROM
                                players
                            ORDER BY
                                $sqlSortBy $sortDir
                            LIMIT
                                $startAt, ".$maxRows
                         );
    my ($ppid, $name, $clanID, $lastSeen, $score, $hk, $bk, $sk, $tk, $deaths, $fc, $fd, $ctf, $alive1, $alive2, $skill, $rounds);
    
    $sth1->execute;
    
    $sth1->bind_col( 1, \$ppid);
    $sth1->bind_col( 2, \$name);
    $sth1->bind_col( 3, \$clanID);
    $sth1->bind_col( 4, \$lastSeen);
    $sth1->bind_col( 5, \$score);
    $sth1->bind_col( 6, \$hk);
    $sth1->bind_col( 7, \$bk);
    $sth1->bind_col( 8, \$sk);
    $sth1->bind_col( 9, \$tk);
    $sth1->bind_col(10, \$deaths);
    $sth1->bind_col(11, \$fc);
    $sth1->bind_col(12, \$fd);
    $sth1->bind_col(13, \$ctf);
    $sth1->bind_col(14, \$alive1);
    $sth1->bind_col(15, \$alive2);
    $sth1->bind_col(16, \$skill);
    $sth1->bind_col(17, \$rounds);
    
print "$startAt to ".($startAt+$maxRows), "\n", br;    
    print h1('Players in Cyberscape DC/BFV Database');

    PrintHeading('playerList', \@columns, $sortBy, $sortDir);
    
    # This is a kludge; it would be much better to use the SQL_CALC_FOUND_ROWS
    # option added in MySQL 4.0, but that version isn't widely used yet.
    my $rowsFetched = 0;
    
    while ($sth1->fetch) {
        $rowsFetched++;
        print "<tr onMouseOver=\"this.style.backgroundColor=\'#eeeeee\';\" onMouseOut=\"this.style.backgroundColor=\'\';\">";
        print td( a({href=>"$myURL?show=playerHistory&player=$ppid"}, $name) );
        printf "<td align=\"right\">%5.2f</td>", $skill;
        print td({align=>'right'},
                 [$score, $rounds, $hk, $bk, $sk, $tk, $deaths, $fc, $fd, $ctf, Hms($alive1), Hms($alive2)]
                 );
        my ($sec, $min, $hour, $mday, $mon, $year, $wday, $yday, $isdst) = localtime($lastSeen);
        printf "<td align=\"center\">%4d-%02d-%02d %02d:%02d</td>", $year+1900, $mon, $mday, $hour, $min;
        print "</tr>\n";
    }
    print "</table></font>\n";
    $sth1->finish;
  
    PrintArrows('playerList', $sortBy, $sortDir, $startAt, $rowsFetched);

    return;
}

#######################################################################
sub playerHistory {
    my @columns =
            #Width,Param,    DB Field Name,                               Column Heading
            ([14, 'date',   'rounds.logBaseTime+rounds.roundStartTime',  'Date'],
             [10, 'mod',    'rounds.mod',                                'Mod'],
             [10, 'map',    'rounds.map',                                'Map'],
             [ 8, 'mode',   'rounds.gameMode',                           'Mode'],
             [ 6, 'length', 'rounds.roundEndTime-rounds.roundStartTime', 'Length'],
             [ 5, 'skill',  'results.skill',                             'Skill'],
             [ 4, 'score',  'results.score',                             'Score'],
             [ 4, 'hk',     'results.hk',                                'HK'],
             [ 4, 'bk',     'results.bk',                                'BK'],
             [ 4, 'sk',     'results.sk',                                'SK'],
             [ 4, 'tk',     'results.tk',                                'TK'],
             [ 4, 'deaths', 'results.deaths',                            'Deaths'],
             [ 4, 'fc',     'results.fc',                                'FC'],
             [ 4, 'fd',     'results.fd',                                'FD'],
             [ 4, 'ctf',    'results.ctf',                               'CTF'],
             [ 5, 'alive1', 'results.aliveTeam1',                        'Alive 1'],
             [ 5, 'alive2', 'results.aliveTeam2',                        'Alive 2'],
            );

    my $ppid = param('player');

    my $sortBy = param('sortBy');
    $sortBy = 'date' if not defined $sortBy;
    my $sqlSortBy = ValidateSort(\@columns, $sortBy);

    my $sortDir = param('sortDir');
    $sortDir = 'desc' unless $sortDir eq 'asc';

    my $startAt = param('startAt');
    $startAt = 0 if not defined $startAt;
    
    my $sth1;
    $sth1 = $dbh->prepare("SELECT
                                results.roundID, results.aliasID,
                                results.score, results.hk, results.bk, results.sk, results.tk,
                                results.deaths, results.fc, results.fd, results.ctf,
                                results.aliveTeam1, results.aliveTeam2, results.skill, results.station,
                                rounds.logBaseTime, rounds.roundStartTime, rounds.roundEndTime,
                                rounds.engine, rounds.mod, rounds.map, rounds.gameMode
                            FROM
                                results, rounds
                            WHERE
                                results.playerID = $ppid
                              AND
                                results.roundID  = rounds.roundID
                            ORDER BY
                                $sqlSortBy $sortDir
                            LIMIT
                                $startAt, ".($startAt+$maxRows)
                         );
    my ($roundID, $aliasID, $score, $hk, $bk, $sk, $tk, $deaths, $fc, $fd, $ctf, $alive1, $alive2, $skill, $station);
    my ($logBaseTime, $roundStartTime, $roundEndTime, $engine, $mod, $map, $gameMode);
    
    $sth1->execute;
    
    $sth1->bind_col( 1, \$roundID);
    $sth1->bind_col( 2, \$aliasID);
    $sth1->bind_col( 3, \$score);
    $sth1->bind_col( 4, \$hk);
    $sth1->bind_col( 5, \$bk);
    $sth1->bind_col( 6, \$sk);
    $sth1->bind_col( 7, \$tk);
    $sth1->bind_col( 8, \$deaths);
    $sth1->bind_col( 9, \$fc);
    $sth1->bind_col(10, \$fd);
    $sth1->bind_col(11, \$ctf);
    $sth1->bind_col(12, \$alive1);
    $sth1->bind_col(13, \$alive2);
    $sth1->bind_col(14, \$skill);
    $sth1->bind_col(15, \$station);
    $sth1->bind_col(16, \$logBaseTime);
    $sth1->bind_col(17, \$roundStartTime);
    $sth1->bind_col(18, \$roundEndTime);
    $sth1->bind_col(19, \$engine);
    $sth1->bind_col(20, \$mod);
    $sth1->bind_col(21, \$map);
    $sth1->bind_col(22, \$gameMode);

    print h1("Player History:");

    PrintHeading("playerHistory&player=$ppid", \@columns, $sortBy, $sortDir);
    
    my $rowsFetched = 0;
    
    while ($sth1->fetch) {
        $rowsFetched++;
        
        my $color = $neutralColor;
        if (($alive1)/($alive1+$alive2) < 0.4) {
            $color = $team2Color;
        }
        elsif (($alive1)/($alive1+$alive2) > 0.6) {
            $color = $team1Color;
        }
        
        my ($sec, $min, $hour, $mday, $mon, $year, $wday, $yday, $isdst) = localtime( $logBaseTime + $roundStartTime );
        my $date = sprintf "%4d-%02d-%02d %02d:%02d", $year+1900, $mon+1, $mday, $hour, $min;
        
        print "<tr onMouseOver=\"this.style.backgroundColor=\'#eeeeee\';\" onMouseOut=\"this.style.backgroundColor=\'\';\">";
        print td( a({href=>"$myURL?show=roundInfo&round=$roundID", bgcolor=>$color}, $date) );
        print td({bgcolor=>$color},
                 [$mod, $map, $gameMode]);
        print td({align=>'right', bgcolor=>$color}, Hms($roundEndTime-$roundStartTime) );
        printf "<td align=\"right\", bgcolor=$color>%5.2f</td>", $skill;
        print td({align=>'right', bgcolor=>$color},
                 [$score, $hk, $bk, $sk, $tk, $deaths, $fc, $fd, $ctf, Hms($alive1), Hms($alive2)]
                 );
        print "</tr>\n";
    }
    print "</table></font>\n";
    $sth1->finish;
    
    PrintArrows("playerHistory&player=$ppid", $sortBy, $sortDir, $startAt, $rowsFetched);
    
    return;
}

#######################################################################
sub roundInfo {
    my @columns =
            #Width,Param,    DB Field Name,                            Column Heading
            ([28, 'name',   'players.name',                           'Player'],
             [ 9, 'skill',  'results.skill',                          'Skill'],
             [ 7, 'score',  'results.score',                          'Score'],
             [ 4, 'hk',     'results.hk',                             'HK'],
             [ 4, 'bk',     'results.bk',                             'BK'],
             [ 4, 'sk',     'results.sk',                             'SK'],
             [ 4, 'tk',     'results.tk',                             'TK'],
             [ 4, 'deaths', 'results.deaths',                         'Deaths'],
             [ 4, 'kd',     '(results.hk+results.bk)/results.deaths', 'K/D'],
             [ 4, 'fc',     'results.fc',                             'FC'],
             [ 4, 'fd',     'results.fd',                             'FD'],
             [ 4, 'ctf',    'results.ctf',                            'CTF'],
             [ 8, 'alive1', 'results.aliveTeam1',                     'Alive 1'],
             [ 8, 'alive2', 'results.aliveTeam2',                     'Alive 2'],
            );

    my $roundID = param('round');

    my $sortBy = param('sortBy');
    $sortBy = 'skill' if not defined $sortBy;
    my $sqlSortBy = ValidateSort(\@columns, $sortBy);

    my $sortDir = param('sortDir');
    $sortDir = 'desc' unless $sortDir eq 'asc';

    my $startAt = param('startAt');
    $startAt = 0 if not defined $startAt;
    
    my $sth1;
    $sth1 = $dbh->prepare("SELECT
                                logBaseTime, engine, roundStartTime, roundEndTime, chatLog,
                                serverName, mod, map, gameMode, timeLimit, scoreLimit,
                                coopSkill, coopCPU, finalTicketsTeam1, finalTicketsTeam2
                            FROM
                                rounds
                            WHERE
                                roundID = $roundID");
    
    $sth1->execute;
    my ($logBaseTime, $engine, $roundStartTime, $roundEndTime, $chatLog,
        $serverName, $mod, $map, $gameMode, $timeLimit, $scoreLimit,
        $coopSkill, $coopCPU, $finalTicketsTeam1, $finalTicketsTeam2)
            = $sth1->fetchrow_array;
    $sth1->finish;
    
    print h1('Round Information:');
    
    print "Server: $serverName", br;
    print "Engine: $engine", br;
    print "Mod: $mod", br;
    print "Map: $map", br;
    print "Game Mode: $gameMode", br;
    my ($sec, $min, $hour, $mday, $mon, $year, $wday, $yday, $isdst) = localtime( $logBaseTime + $roundStartTime );
    my $date = sprintf "%4d-%02d-%02d %02d:%02d", $year+1900, $mon+1, $mday, $hour, $min;
    print "Round Start Time: $date", br;
    print "Round Duration: ", Hms($roundEndTime - $roundStartTime), br;
    print "Time Limit: $timeLimit", br;
    print "Score Limit: $scoreLimit", br;
    if ($gameMode eq 'GPM_COOP') {
        print "Robot Skill Level: $coopSkill%", br;
        print "Robot CPU Utilization: $coopCPU", br;
    }
    print "Final Tickets for Each Team: <font color=\"#FF0000\">$finalTicketsTeam1</font> / <font color=\"#0000FF\">$finalTicketsTeam2</font>";
    
    print hr;


    my $sth2;
    $sth2 = $dbh->prepare("SELECT
                                players.playerID, players.name,
                                results.score, results.hk, results.bk, results.sk, results.tk,
                                results.deaths, results.fc, results.fd, results.ctf,
                                results.aliveTeam1, results.aliveTeam2, results.skill, results.station
                            FROM
                                players, results
                            WHERE
                                results.roundID = $roundID  AND
                                players.playerID = results.playerID
                            ORDER BY
                                $sqlSortBy $sortDir");
    my ($playerID, $name, $score, $hk, $bk, $sk, $tk, $deaths, $fc, $fd, $ctf, $alive1, $alive2, $skill, $station);
    my $kd;
    
    $sth2->execute;
    
    $sth2->bind_col( 1, \$playerID);
    $sth2->bind_col( 2, \$name);
    $sth2->bind_col( 3, \$score);
    $sth2->bind_col( 4, \$hk);
    $sth2->bind_col( 5, \$bk);
    $sth2->bind_col( 6, \$sk);
    $sth2->bind_col( 7, \$tk);
    $sth2->bind_col( 8, \$deaths);
    $sth2->bind_col( 9, \$fc);
    $sth2->bind_col(10, \$fd);
    $sth2->bind_col(11, \$ctf);
    $sth2->bind_col(12, \$alive1);
    $sth2->bind_col(13, \$alive2);
    $sth2->bind_col(14, \$skill);
    $sth2->bind_col(15, \$station);

    print h1('Players in the Round:');
    PrintHeading("roundInfo&round=$roundID", \@columns, $sortBy, $sortDir);
    
    my $rowsFetched = 0;
    
    while ($sth2->fetch) {
        $rowsFetched++;
        
        my $color = $neutralColor;
        if (($alive1)/($alive1+$alive2) < 0.4) {
            $color = $team2Color;
        }
        elsif (($alive1)/($alive1+$alive2) > 0.6) {
            $color = $team1Color;
        }
        
        print "<tr onMouseOver=\"this.style.backgroundColor=\'#eeeeee\';\" onMouseOut=\"this.style.backgroundColor=\'\';\">";
        print td( a({href=>"$myURL?show=playerHistory&player=$playerID"}, $name) );
        printf "<td align=\"right\", bgcolor=$color>%5.2f</td>", $skill;
        $kd = $deaths ? sprintf "%5.2f", ($hk + $bk) / $deaths : 'NA';
        print td({align=>'right', bgcolor=>$color},
                 [$score, $hk, $bk, $sk, $tk, $deaths, $kd, $fc, $fd, $ctf, Hms($alive1), Hms($alive2)]
                 );
        print "</tr>\n";
    }
    print "</table></font>\n";
    $sth2->finish;
    
    PrintArrows("roundInfo&round=$roundID", $sortBy, $sortDir, $startAt, $rowsFetched);
    
    print hr, h1('Round Chat Log:');
    print textarea({name=>'Chat Log', default=>$chatLog,
                    rows=>20, cols=>80, 'readonly'});
    
    print hr, h1('Kill Map:');
    KillMap($roundID);
    print img{src=>$resultFile};
    
    print hr, h1('More cool stuff will go here later (like a cross-kill\n'.
                 'grid, favorite weapons, and range chart, etc.)');
    return;
}

#######################################################################
# Utility Subroutines
#######################################################################
sub Hms {
    my $time = shift;
    my $sec = int($time)%60; $time = int($time/60);
    my $min = $time % 60;
    my $hrs = int($time/60);
    return (sprintf "%3d:%02d:%02d", $hrs, $min, $sec);
}

#######################################################################
# Subroutine to validate the sorting parameters 
#######################################################################
sub ValidateSort {
    my $colRef      = shift;
    my $sortBy      = shift;
    
    foreach my $headRef (@$colRef) {
        return $headRef->[2] if $sortBy eq $headRef->[1];
    }
    die h1("Bogus sortBy field in URL: $sortBy");  # Is there a more elegent way to do this?
}

#######################################################################
# Subroutine to display table column headings, including sort links
#######################################################################
sub PrintHeading {
    my $command = shift;  # Name of "show" command being executed
    my $colRef  = shift;  # Ref to array of (width, param name, DB field, displayed heading) for headings
    my $sortBy  = shift;  # Name of DB field being sorted by in present view
    my $sortDir = shift;  # Whether current view's sort is ASCending or DESCending
    
    print '<font face ="sans-serif" size="1">';
    print start_table({border=>1, cellpadding=>0, style=>'border-collapse: collapse',
                       bordercolor=>'#111111', width=>'100%'}), "\n";
    print start_Tr;
    foreach my $headRef (@$colRef) {
        my $sortLink = "$myURL?show=$command&sortBy=".$headRef->[1];
        my $colHead = $headRef->[3];
        if ($sortBy eq $headRef->[1]) {
            if ($sortDir eq 'asc') {
                $colHead  .= $sortAsc;
                # We don't need to specify sortDir in link, since 'desc' is default
            }
            else {
                $colHead  .= $sortDes;
                $sortLink .= '&sortDir=asc';
            }
        }
        print td({width=>$headRef->[0].'%', align=>'center'},
                 a({href=>$sortLink}, $colHead)), "\n";
    }
    print end_Tr;
    
    return;
}

#######################################################################
# Subroutine to add "forward" and "backward" page links at bottom of page
#######################################################################
sub PrintArrows {
    my $command = shift;
    my $sortBy = shift;
    my $sortDir = shift;
    my $startAt = shift;
    my $rowsFetched = shift;
    
    my $fullURL  = $myURL."?show=$command";
    $fullURL    .= "&sortBy=$sortBy" if $sortBy  ne 'skill';
    $fullURL    .= "&sortDir=asc"    if $sortDir eq 'asc';
    $fullURL    .= "&startAt=";
    if ($startAt > 0) {
        my $newStart = $startAt > $maxRows ? $startAt - $maxRows : 0;
        print a({href=>$fullURL.$newStart}, 'Previous Page'), br, "\n";
    }
    if ($rowsFetched == $maxRows) {
        print a({href=>$fullURL.($startAt+$maxRows)}, 'Next Page'), br, "\n";
    }
    
    return;
}

#######################################################################
# Subroutine to plot a kill map
#######################################################################
sub KillMap { 
    my ($vx, $vy, $vz);
    my $victimColor;
    my ($px, $pz);

    my $roundID = shift;
    
    my $sth1;
    
    $sth1 = $dbh->prepare("SELECT map
                           FROM rounds
                           WHERE roundID = $roundID");
    $sth1->execute;

    my $mapName = $sth1->fetchrow_array;
    $sth1->finish;
    
    my $sth2;
    $sth2 = $dbh->prepare("SELECT mapPicFile, xzScale, xOffset, zOffset
                           FROM maps
                           WHERE map = \'$mapName\'");
    $sth2->execute;
    
    my ($mapPicFile, $xzScale, $xOffset, $zOffset) = $sth2->fetchrow_array;
    $sth2->finish;
    
    # Load the map file
    GD::Image->trueColor(1);
    my $map = new GD::Image($mapDir.$mapPicFile) or die;
    
    my ($mapSizeX, $mapSizeZ) = $map->getBounds;
    
    # Set up some colors to use
    
    my $black = $map->colorAllocate(0,0,0);    # background color
    my $red   = $map->colorAllocate(255,0,0);
    my $blue  = $map->colorAllocate(0,0,255);
    
    # Set up the icon to be used to plot victim locations
    # (use "X" for any pixel to be plotted, and use any
    # other non-whitespace (e.g. "-") for any pixels not to plot;
    # note that the icon must be square!)
    my $icon = 'XXX
                XXX
                XXX';
    
    $icon =~ s/\s//g;    # Remove whitespace from icon code
    my $iconSide = sqrt( length($icon) );
    
    my $sth3;
    
    $sth3 = $dbh->prepare("SELECT victimTeam, victimCoord
                           FROM kills
                           WHERE roundID = $roundID");
    
    my ($killerID, $killerTeam, $killerCoord, $victimID, $victimTeam, $victimCoord);
    
    $sth3->execute;
    
    $sth3->bind_col( 1, \$victimTeam);
    $sth3->bind_col( 2, \$victimCoord);
    
    while ($sth3->fetch) {
        ($vx, $vy, $vz) = split /\//, $victimCoord;
    
        # Calculate centerpoint of icon on map
        $px = int(($vx - $xOffset) * $mapSizeX / $xzScale + 0.5);
        $pz = int(($xzScale + $zOffset - $vz) * $mapSizeZ / $xzScale + 0.5);
        $victimColor = ($victimTeam eq 1 ? $red : $blue);
    
        # Plot the icon ; see if there's a more elegant way to do this
        my $iconIndex = -1;
        for (my $iz = $pz - int($iconSide/2); $iz < $pz + int($iconSide/2) + 1; $iz++) {
            last if $iz >= $mapSizeZ;
            if ($iz >= 0) {
                for (my $ix = $px - int($iconSide/2); $ix < $px + int($iconSide/2) + 1; $ix++) {
                    $iconIndex++;
                    next if $ix < 0;
                    next if $ix >= $mapSizeX;  # We could do 'last', but iconIndex would be screwed up
                    $map->setPixel($ix, $iz, $victimColor) if (substr $icon, $iconIndex, 1) eq 'X';
                }
            }
        }
    }
    
    $sth3->finish;
    
    # Write the manipulated image back out to a file
    open OUTPUT, ">$resultFile";
    binmode OUTPUT;
    print OUTPUT $map->png;
    close OUTPUT;
    
    return;
}
