#!/usr/bin/perl -w

#######################################################################
# CGI User interface for bfXML
#######################################################################


use strict;

use CGI qw/:standard/;
use DBI;

my $myURL = 'http://cyberscapearena.net/bfXML';

my $dbServer = 'louie.cyberscapearena.net';
my $db       = 'bfXML';
my $dbUser   = 'bfXML';
my $dbPass   = 'CHANGE_ME';

print header, start_html('bfXML Game Statistics');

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
    print h1('playerHistory not yet implemented');
}
else {
    print h1('Can\'t interpret command');
}

print end_html;
exit;

#######################################################################
sub playerList {
    
    my $dbh = DBI->connect("dbi:mysql:$db:$dbServer", $dbUser, $dbPass, {RaiseError => 1});
    
    my $sth1;
    $sth1 = $dbh->prepare('SELECT playerID, name, clanID, lastSeen, score, hk, bk, sk, tk,
                                deaths, fc, fd, ctf, aliveTeam1, aliveTeam2,
                                skill, rounds
                            FROM players
                            ORDER BY skill DESC');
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
    
    print <<HEADER;
    <font face ="sans-serif" size="1">
    <table border="1" cellpadding="0" cellspacing="0" style="border-collapse: collapse" bordercolor="#111111" width="100%">
      <tr>
        <font size ="2">
        <td width="17%" align="center">Player</td>
        <td width="5%" align="center">Skill</td>
        <td width="5%" align="center">Score</td>
        <td width="5%" align="center">Rounds</td>
        <td width="5%" align="center">HK</td>
        <td width="5%" align="center">BK</td>
        <td width="5%" align="center">SK</td>
        <td width="5%" align="center">TK</td>
        <td width="5%" align="center">Deaths</td>
        <td width="5%" align="center">FC</td>
        <td width="5%" align="center">FD</td>
        <td width="5%" align="center">CTF</td>
        <td width="8%" align="center">Alive 1</td>
        <td width="8%" align="center">Alive 2</td>
        <td width="11%" align="center">Last Seen</td>
        </font>
      </tr>
HEADER
    
    while ($sth1->fetch) {
        print "<tr onMouseOver=\"this.style.backgroundColor=\'#eeeeee\';\" onMouseOut=\"this.style.backgroundColor=\'\';\">";
        print td( a({href=>"$myURL/show=playerHistory&player=$ppid"}, $name) );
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
    
    $dbh->disconnect;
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
        my ($sec, $min, $hour, $mday, $mon, $year, $wday, $yday, $isdst) = localtime( $logBaseTime + $roundStartTime );
        my $date = sprintf "%2d-%2d-%4d %2d:%02d", $mon, $mday, $year+1900, $hour, $min;
        
        print "<tr onMouseOver=\"this.style.backgroundColor=\'#eeeeee\';\" onMouseOut=\"this.style.backgroundColor=\'\';\">";
        print td( a({href=>"$myURL/show=roundInfo&round=$roundID"}, $date) );
        print td($mod), td($map), td($gameMode), td({align=>'right'}, Hms($roundEndTime-$roundStartTime) );
        printf "<td align=\"right\">%5.2f</td>", $skill;
        print td({align=>'right'},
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
                                players.playerID, players.name,
                                results.score, results.hk, results.bk, results.sk, results.tk,
                                results.deaths, results.fc, results.fd, results.ctf,
                                results.aliveTeam1, results.aliveTeam2, results.skill, results.station,
                                
                            FROM
                                players, results
                            WHERE
                                results.roundID = $roundID  AND
                                players.playerID = results.playerID
                            ORDER BY
                                players.name");
    my ($roundID, $aliasID, $score, $hk, $bk, $sk, $tk, $deaths, $fc, $fd, $ctf, $alive1, $alive2, $skill, $station);
    my ($logBaseTime, $roundStartTime, $roundEndTime, $engine, $mod, $map, $gameMode);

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
