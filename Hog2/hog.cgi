#!/usr/bin/perl -w
use strict;

# First cut at Hog2


use CGI qw/:standard *table *Tr/;




print header,
    start_html("Hand o' God II"),
    h1("Hand o' God II"),
    start_form,
    popup_menu(-name=>'command',
	       -values=>[qw(version ps kill idle volume play say beep msgBox
			    cmd launch shutdown restart blockInput unBlockInput
			    drives putFiles getFiles config)]), '  ',
    textfield('arg1'), '  ', textfield('arg2'), '  ', textfield('arg3'), p,
    start_table({border=>'1', style=>"border-collapse: collapse", width=>'800'}), "\n";
    
print start_Tr;

print td( checkbox({name=>'stations', checked=>0, value=>'Cyber-01', label=>'Cyber-01'}), br,
	  img({src=>'icons/state0.gif'}) ), "\n";
print td( checkbox({name=>'stations', checked=>0, value=>'Cyber-02', label=>'Cyber-02'}), br,
	  img({src=>'icons/state0.gif'}) ), "\n";
print td( checkbox({name=>'stations', checked=>0, value=>'Cyber-03', label=>'Cyber-03'}), br,
	  img({src=>'icons/state0.gif'}) ), "\n";
print td( checkbox({name=>'stations', checked=>0, value=>'Cyber-04', label=>'Cyber-04'}), br,
	  img({src=>'icons/state0.gif'}) ), "\n";

print end_Tr;

print end_table;
    
print p, submit(name=>'Execute'), " ",
      reset(name=>'Reset'), "\n",
      end_form;

if (param()) {
    print "Your name is ", em(param('name')), p,
	  "The keywords are: ",em(join(", ", param('words'))), p,
	  "Your favorite color is ", em(param('color')), hr;
}



