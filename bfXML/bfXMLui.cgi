#!/usr/bin/perl -w

#######################################################################
# CGI User interface for bfXML
#######################################################################


use strict;

use CGI qw/:standard/;
use DBI;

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
    print h1('playerHistory not yet implemented');
}
elsif ($show eq 'roundInfo') {
    print h1('roundInfo not yet implemented');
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
        <td width="6%" align="center">Player</td>
        <td width="6%" align="center">Skill</td>
        <td width="6%" align="center">Score</td>
        <td width="6%" align="center">Rounds</td>
        <td width="6%" align="center">HK</td>
        <td width="6%" align="center">BK</td>
        <td width="7%" align="center">SK</td>
        <td width="7%" align="center">TK</td>
        <td width="7%" align="center">Deaths</td>
        <td width="7%" align="center">FC</td>
        <td width="7%" align="center">FD</td>
        <td width="7%" align="center">CTF</td>
        <td width="7%" align="center">Alive 1</td>
        <td width="7%" align="center">Alive 2</td>
        <td width="7%" align="center">Last Seen</td>
        </font>
      </tr>
HEADER
    
    while ($sth1->fetch) {
        print "<tr>";
        print td($name);
        printf "<td>%5.2f</td>", $skill;
        print td($score), td($rounds), td($hk), td($bk), td($sk), td($tk), td($deaths), td($fc), td($fd), td($ctf);
        print td(Hms($alive1)),td(Hms($alive2));
        my ($sec, $min, $hour, $mday, $mon, $year, $wday, $yday, $isdst) = localtime($lastSeen);
        printf "<td>%2d-%2d-%4d %2d:%02d</td>", $mon, $mday, $year+1900, $hour, $min;
        print "</tr>\n";
    }
    print "</table></font>\n";
    $sth1->finish;
    #<style>
    #a:hover{background-color:yellow; }
    #</style>
    
    $dbh->disconnect;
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
