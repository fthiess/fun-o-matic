#!/usr/bin/perl -w
use strict;

use DBI;
use GD;

my ($vx, $vy, $vz);
my $victimColor;
my ($px, $pz);

my $mapDir = 'mapImages/';  # Directory containing map images
my $resultFile = 'killMap.png';  # File result will be saved in

my $dbServer = 'louie.cyberscapearena.net';
my $db       = 'bfXML';
my $dbUser   = 'bfXML';
my $dbPass   = 'CHANGE_ME';


my $roundID = shift;


my $dbh = DBI->connect("dbi:mysql:$db:$dbServer", $dbUser, $dbPass, {RaiseError => 1});

my $sth1;

$sth1 = $dbh->prepare("SELECT map
                       FROM rounds
                       WHERE roundID = $roundID");
$sth1->execute;

my $mapName;
$sth1->bind_col( 1, \$mapName);
$sth1->fetch;
$sth1->finish;

my $sth2;
$sth2 = $dbh->prepare("SELECT mapPicFile, xzScale, xOffset, zOffset
                       FROM maps
                       WHERE map = \'$mapName\'");
$sth2->execute;

my ($mapPicFile, $xzScale, $xOffset, $zOffset);
$sth2->bind_col( 1, \$mapPicFile);
$sth2->bind_col( 2, \$xzScale);
$sth2->bind_col( 3, \$xOffset);
$sth2->bind_col( 4, \$zOffset);
$sth2->fetch;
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

$dbh->disconnect;

# Write the manipulated image back out to a file
print "Ready to output map to $resultFile\n";
open OUTPUT, ">$resultFile";
binmode OUTPUT;
print OUTPUT $map->png;
close OUTPUT;
