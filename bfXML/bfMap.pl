#!/usr/bin/perl -w
use strict;

use GD;

GD::Image->trueColor(1);

# Load the map file
my $mapFile = shift;
my $map = new GD::Image($mapFile.'.jpg') or die;

# Set up some colors to use

my $white = $map->colorAllocate(255,255,255); # background color
my $black = $map->colorAllocate(0,0,0);
my $red   = $map->colorAllocate(255,0,0);
my $blue  = $map->colorAllocate(0,0,255);

# Draw some stuff on the map
#$map->filledRectangle(100,100,200,200,$red);
#$map->string(gdSmallFont, 200, 200, "Testing", $blue);

# Plot some points




# Write the manipulated image back out to a file
my $pngData = $map->jpeg;
open OUTPUT, ">$mapFile.new.jpg";
binmode OUTPUT;
print OUTPUT $pngData;
close OUTPUT;
