#!/usr/bin/perl -w
#!/usr/local/ActivePerl-5.8/bin/perl -w

#######################################################################
# CGI User interface for bfXML
#######################################################################
use strict;

use CGI qw/:standard *table/;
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
#######################################################################


my $sortDes = '<font>&#9650;</font>';  # Up-triangle character
my $sortAsc = '<font>&#9660;</font>';  # Down-triangle character

my $myURL = url;

my $dbh = DBI->connect("dbi:mysql:$db:$dbServer", $dbUser, $dbPass, {RaiseError => 1});

print header, start_html('bfXML Game Statistics');
print h5('NOTICE: This is pre-alpha software; it is still missing planned features');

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
    my $sortBy = param('sortBy');
    $sortBy = 'skill' if not defined $sortBy;
    
    my $sortDir = param('sortDir');
    $sortDir = 'DESC' if not defined $sortDir;
    
    my $sth1;
    $sth1 = $dbh->prepare("SELECT playerID, name, clanID, lastSeen, score, hk, bk, sk, tk,
                                deaths, fc, fd, ctf, aliveTeam1, aliveTeam2,
                                skill, rounds
                            FROM players
                            ORDER BY $sortBy $sortDir");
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
    
    print h1('Players in Cyberscape Desert Combat / Battlefield: Vietnam Database');
    
#    print <<HEADER;
#    <font face ="sans-serif" size="1">
#    <table border="1" cellpadding="0" cellspacing="0" style="border-collapse: collapse" bordercolor="#111111" width="100%">
#      <tr>
#        <font size ="2">
#        <td width="17%" align="center">Player</td>
#        <td width="5%" align="center">Skill$sortAsc</td>
#        <td width="5%" align="center">Score</td>
#        <td width="5%" align="center">Rounds</td>
#        <td width="5%" align="center">HK</td>
#        <td width="5%" align="center">BK</td>
#        <td width="5%" align="center">SK</td>
#        <td width="5%" align="center">TK</td>
#        <td width="5%" align="center">Deaths</td>
#        <td width="5%" align="center">FC</td>
#        <td width="5%" align="center">FD</td>
#        <td width="5%" align="center">CTF</td>
#        <td width="8%" align="center">Alive 1</td>
#        <td width="8%" align="center">Alive 2</td>
#        <td width="11%" align="center">Last Seen</td>
#        </font>
#      </tr>
#HEADER

    print '<font face ="sans-serif" size="1">';
    print start_table({border=>1, cellpadding=>0, style=>'border-collapse: collapse',
                       bordercolor=>'#111111', width=>'100%'});
    print Tr( td({width=>'17%', align=>'center'}, a({href=>"$myURL?show=playerList&sortBy=name"},       "Player") ),
              td({width=>'5%',  align=>'center'}, a({href=>"$myURL?show=playerList&sortBy=skill"},      "Skill$sortAsc") ),
              td({width=>'5%',  align=>'center'}, a({href=>"$myURL?show=playerList&sortBy=score"},      "Score") ),
              td({width=>'5%',  align=>'center'}, a({href=>"$myURL?show=playerList&sortBy=rounds"},     "Rounds") ),
              td({width=>'5%',  align=>'center'}, a({href=>"$myURL?show=playerList&sortBy=hk"},         "HK") ),
              td({width=>'5%',  align=>'center'}, a({href=>"$myURL?show=playerList&sortBy=bk"},         "BK") ),
              td({width=>'5%',  align=>'center'}, a({href=>"$myURL?show=playerList&sortBy=sk"},         "SK") ),
              td({width=>'5%',  align=>'center'}, a({href=>"$myURL?show=playerList&sortBy=tk"},         "TK") ),
              td({width=>'5%',  align=>'center'}, a({href=>"$myURL?show=playerList&sortBy=deaths"},     "Deaths") ),
              td({width=>'5%',  align=>'center'}, a({href=>"$myURL?show=playerList&sortBy=fd"},         "FC") ),
              td({width=>'5%',  align=>'center'}, a({href=>"$myURL?show=playerList&sortBy=fd"},         "FD") ),
              td({width=>'5%',  align=>'center'}, a({href=>"$myURL?show=playerList&sortBy=ctf"},        "CTF") ),
              td({width=>'8%',  align=>'center'}, a({href=>"$myURL?show=playerList&sortBy=aliveTeam1"}, "Alive 1") ),
              td({width=>'8%',  align=>'center'}, a({href=>"$myURL?show=playerList&sortBy=aliveTeam2"}, "Alive 2") ),
              td({width=>'11%', align=>'center'}, a({href=>"$myURL?show=playerList&sortBy=lastSeen"},   "Last Seen") )
            );
    
    while ($sth1->fetch) {
        print "<tr onMouseOver=\"this.style.backgroundColor=\'#eeeeee\';\" onMouseOut=\"this.style.backgroundColor=\'\';\">";
        print td( a({href=>"$myURL?show=playerHistory&player=$ppid"}, $name) );
        printf "<td align=\"right\">%5.2f</td>", $skill;
        print td({align=>'right'},
                 [$score, $rounds, $hk, $bk, $sk, $tk, $deaths, $fc, $fd, $ctf, Hms($alive1), Hms($alive2)]
                 );
        my ($sec, $min, $hour, $mday, $mon, $year, $wday, $yday, $isdst) = localtime($lastSeen);
        printf "<td align=\"center\">%2d-%2d-%4d %2d:%02d</td>", $mon, $mday, $year+1900, $hour, $min;
        print "</tr>\n";
    }
    print "</table></font>\n";
    $sth1->finish;
    
    return;
}

#######################################################################
sub playerHistory {
    
    my $dbh = DBI->connect("dbi:mysql:$db:$dbServer", $dbUser, $dbPass, {RaiseError => 1});
    
    my $ppid = param('player');
    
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
                                results.playerID = $ppid  AND
                                results.roundID = rounds.roundID
                            ORDER BY
                                rounds.logBaseTime + rounds.roundStartTime DESC");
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

    print <<HEADER;
    <font face ="sans-serif" size="1">
    <table border="1" cellpadding="0" cellspacing="0" style="border-collapse: collapse" bordercolor="#111111" width="100%">
      <tr>
        <font size ="2">
        <td width="14%" align="center">Date</td>
        <td width="10%" align="center">Mod</td>
        <td width="10%" align="center">Map</td>
        <td width="8%" align="center">Mode</td>
        <td width="6%" align="center">Length</td>
        <td width="5%" align="center">Skill</td>
        <td width="4%" align="center">Score</td>
        <td width="4%" align="center">HK</td>
        <td width="4%" align="center">BK</td>
        <td width="4%" align="center">SK</td>
        <td width="4%" align="center">TK</td>
        <td width="4%" align="center">Deaths</td>
        <td width="4%" align="center">FC</td>
        <td width="4%" align="center">FD</td>
        <td width="4%" align="center">CTF</td>
        <td width="5%" align="center">Alive1</td>
        <td width="5%" align="center">Alive2</td>
        </font>
      </tr>
HEADER

    while ($sth1->fetch) {
        my $color = $neutralColor;
        if (($alive1)/($alive1+$alive2) < 0.4) {
            $color = $team2Color;
        }
        elsif (($alive1)/($alive1+$alive2) > 0.6) {
            $color = $team1Color;
        }
        
        my ($sec, $min, $hour, $mday, $mon, $year, $wday, $yday, $isdst) = localtime( $logBaseTime + $roundStartTime );
        my $date = sprintf "%2d-%2d-%4d %2d:%02d", $mon, $mday, $year+1900, $hour, $min;
        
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
    
    $dbh->disconnect;
    return;
}

#######################################################################
sub roundInfo {

    my $dbh = DBI->connect("dbi:mysql:$db:$dbServer", $dbUser, $dbPass, {RaiseError => 1});
    
    my $roundID = param('round');
    
    my $sth1;
    $sth1 = $dbh->prepare("SELECT
                                logBaseTime, engine, roundStartTime, roundEndTime, chatLog,
                                serverName, mod, map, gameMode, timeLimit, scoreLimit,
                                coopSkill, coopCPU, finalTicketsTeam1, finalTicketsTeam2
                            FROM
                                rounds
                            WHERE
                                roundID = $roundID");
    my ($logBaseTime, $engine, $roundStartTime, $roundEndTime, $chatLog, $serverName, $mod, $map, $gameMode);
    my ($timeLimit, $scoreLimit, $coopSkill, $coopCPU, $finalTicketsTeam1, $finalTicketsTeam2);
    
    $sth1->execute;
    
    $sth1->bind_col( 1, \$logBaseTime);
    $sth1->bind_col( 2, \$engine);
    $sth1->bind_col( 3, \$roundStartTime);
    $sth1->bind_col( 4, \$roundEndTime);
    $sth1->bind_col( 5, \$chatLog);
    $sth1->bind_col( 6, \$serverName);
    $sth1->bind_col( 7, \$mod);
    $sth1->bind_col( 8, \$map);
    $sth1->bind_col( 9, \$gameMode);
    $sth1->bind_col(10, \$timeLimit);
    $sth1->bind_col(11, \$scoreLimit);
    $sth1->bind_col(12, \$coopSkill);
    $sth1->bind_col(13, \$coopCPU);
    $sth1->bind_col(14, \$finalTicketsTeam1);
    $sth1->bind_col(15, \$finalTicketsTeam2);

    $sth1->fetch;

    print h1('Round Information:');
    
    print "Server: $serverName", br;
    print "Engine: $engine", br;
    print "Mod: $mod", br;
    print "Map: $map", br;
    print "Game Mode: $gameMode", br;
    my ($sec, $min, $hour, $mday, $mon, $year, $wday, $yday, $isdst) = localtime( $logBaseTime + $roundStartTime );
    my $date = sprintf "%2d-%2d-%4d %2d:%02d", $mon, $mday, $year+1900, $hour, $min;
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
    
    $sth1->finish;
    
    print h1('Players in the Round:');
    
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
                                players.name");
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

    print <<HEADER;
    <font face ="sans-serif" size="1">
    <table border="1" cellpadding="0" cellspacing="0" style="border-collapse: collapse" bordercolor="#111111" width="100%">
      <tr>
        <font size ="2">
        <td width="28%" align="center">Name$sortDes</td>
        <td width="9%" align="center">Skill</td>
        <td width="7%" align="center">Score</td>
        <td width="4%" align="center">HK</td>
        <td width="4%" align="center">BK</td>
        <td width="4%" align="center">SK</td>
        <td width="4%" align="center">TK</td>
        <td width="7%" align="center">Deaths</td>
        <td width="4%" align="center">K/D</td>
        <td width="4%" align="center">FC</td>
        <td width="4%" align="center">FD</td>
        <td width="4%" align="center">CTF</td>
        <td width="8%" align="center">Alive 1</td>
        <td width="8%" align="center">Alive 2</td>
        </font>
      </tr>
HEADER

    while ($sth2->fetch) {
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
    
    $dbh->disconnect;
    
    print hr, h1('Round Chat Log:');
    print textarea({name=>'Chat Log', default=>$chatLog, rows=>20, cols=>80});
    
    print hr, h1('Kill Map:');
    print;
    killMap($roundID);
    print img{src=>$resultFile};
    
    print hr, h1('More cool stuff will go here later (like a cross-kill grid and range chart)');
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
# Subroutine to plot a kill map
#######################################################################
sub killMap { 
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
    print "Ready to output map to $resultFile\n";
    open OUTPUT, ">$resultFile";
    binmode OUTPUT;
    print OUTPUT $map->png;
    close OUTPUT;
    
    return;
}