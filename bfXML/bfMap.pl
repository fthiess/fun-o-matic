#!/usr/bin/perl -w
use strict;

use DBI;
use GD;

my ($vx, $vy, $vz);
my $victimColor;
my ($px, $pz);


my $mapFile = shift;
my $roundID = shift;
my $xzScale = 2048;
my $xOffset = 0;
my $yOffset = 0;
my $mapRes = 512;     # Resolution of map image: pixels per side

GD::Image->trueColor(1);

# Load the map file

my $map = new GD::Image($mapFile.'.jpg') or die;

# Set up some colors to use

my $white = $map->colorAllocate(255,255,255); # background color
my $black = $map->colorAllocate(0,0,0);
my $red   = $map->colorAllocate(255,0,0);
my $blue  = $map->colorAllocate(0,0,255);

# Draw some stuff on the map
$map->string(gdSmallFont, 400, 50, "This is blue", $blue);
$map->string(gdSmallFont, 400, 70, "This is red", $red);

my $bx = 400;
my $by = 90;

$map->setPixel($bx+0, $by+0, $red);
$map->setPixel($bx+2, $by+0, $red);
$map->setPixel($bx+1, $by+1, $red);
$map->setPixel($bx+0, $by+2, $red);
$map->setPixel($bx+2, $by+2, $red);

$bx = $bx + 10;
$map->setPixel($bx+0, $by+0, $red);
$map->setPixel($bx+1, $by+0, $red);
$map->setPixel($bx+2, $by+0, $red);
$map->setPixel($bx+0, $by+1, $red);
$map->setPixel($bx+2, $by+1, $red);
$map->setPixel($bx+0, $by+2, $red);
$map->setPixel($bx+1, $by+2, $red);
$map->setPixel($bx+2, $by+2, $red);

$bx = $bx + 10;
$map->setPixel($bx+1, $by+0, $red);
$map->setPixel($bx+0, $by+1, $red);
$map->setPixel($bx+2, $by+1, $red);
$map->setPixel($bx+1, $by+2, $red);

$bx = $bx + 10;
$map->setPixel($bx+1, $by+0, $red);
$map->setPixel($bx+0, $by+1, $red);
$map->setPixel($bx+1, $by+1, $red);
$map->setPixel($bx+2, $by+1, $red);
$map->setPixel($bx+1, $by+2, $red);

my $dbServer = 'louie.cyberscapearena.net';
my $db       = 'bfXML';
my $dbUser   = 'bfXML';
my $dbPass   = 'CHANGE_ME';

my $dbh = DBI->connect("dbi:mysql:$db:$dbServer", $dbUser, $dbPass, {RaiseError => 1});

my $sth1;

$sth1 = $dbh->prepare("SELECT victimTeam, victimCoord
                       FROM kills
                       WHERE roundID = $roundID");

my ($killerID, $killerTeam, $killerCoord, $victimID, $victimTeam, $victimCoord);

$sth1->execute;

$sth1->bind_col( 1, \$victimTeam);
$sth1->bind_col( 2, \$victimCoord);

while ($sth1->fetch) {
    ($vx, $vy, $vz) = split /\//, $victimCoord;
    
    $px = ($vx - $xOffset) * $mapRes / $xzScale;
    $pz = ($xzScale + $yOffset - $vz) * $mapRes / $xzScale;
    $victimColor = ($victimTeam eq 1 ? $red : $blue);

    $map->setPixel($px, $pz, $victimColor);
}

$sth1->finish;

$dbh->disconnect;

# Plot some points




# Write the manipulated image back out to a file
open OUTPUT, ">$mapFile.new.png";
binmode OUTPUT;
print OUTPUT $map->png;
close OUTPUT;
