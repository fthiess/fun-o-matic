#!/usr/bin/perl -w
use strict;

# First cut at Hog2


use CGI qw/:standard *table *Tr/;




print header,
    start_html("Hand o' God II"),
    h1("Hand o' God II"),
    start_form({name=>'entry'}),
    popup_menu(-name=>'command',
	       -values=>[qw(version ps kill idle volume play say beep msgBox
			    cmd launch shutdown restart blockInput unBlockInput
			    drives putFiles getFiles config)]), '  ',
    textfield('arg1'), '  ', textfield('arg2'), '  ', textfield('arg3'), p,
    start_table({border=>'1', style=>"border-collapse: collapse", width=>'800'}), "\n";

print <<EOM;
<SCRIPT LANGUAGE="JavaScript">
<!-- 	
// by Nannette Thacker
// http://www.shiningstar.net
// This script checks and unchecks boxes on a form
// Checks and unchecks unlimited number in the group...
// Pass the Checkbox group name...
// call buttons as so:
// <input type=button name="CheckAll"   value="Check All"
	//onClick="checkAll(document.myform.list)">
// <input type=button name="UnCheckAll" value="Uncheck All"
	//onClick="uncheckAll(document.myform.list)">
// -->

<!-- Begin
function checkAll(field)
{
for (i = 0; i < field.length; i++)
	field[i].checked = true ;
}

function uncheckAll(field)
{
for (i = 0; i < field.length; i++)
	field[i].checked = false ;
}
//  End -->
</script>
EOM


print start_Tr;

print td( checkbox({name=>'actOn', checked=>0, value=>'Cyber-01', label=>'Cyber-01'}), br,
	  img({src=>'icons/state2.gif'}),
	  span({style=>'vertical-align: top'}, font({size=>'+1'}, i("Counter-Strike"))) ), "\n";
print td( checkbox({name=>'actOn', checked=>0, value=>'Cyber-02', label=>'Cyber-02'}), br,
	  img({src=>'icons/state2.gif'}),
	  span({style=>'vertical-align: top'}, font({size=>'+1'}, i("BF1942"))) ), "\n";
print td( checkbox({name=>'actOn', checked=>0, value=>'Cyber-03', label=>'Cyber-03'}), br,
	  img({src=>'icons/state0.gif'}),
	  span({style=>'vertical-align: top'}, font({size=>'+1'}, i(""))) ), "\n";
print td( checkbox({name=>'actOn', checked=>0, value=>'Cyber-04', label=>'Cyber-04'}), br,
	  img({src=>'icons/state1.gif'}),
	  span({style=>'vertical-align: top'}, font({size=>'+1'}, i(""))) ), "\n";

print end_Tr;

print end_table;
    
print p, submit(name=>'Execute'), " ",
      button({name=>'Check All', onClick=>'checkAll(document.entry.actOn)'}), " ",
      reset(name=>'Reset'), "\n",
      end_form;

if (param()) {
    print "Your name is ", em(param('name')), p,
	  "The keywords are: ",em(join(", ", param('words'))), p,
	  "Your favorite color is ", em(param('color')), hr;
}

#function CheckAll()
#{
#    var ml = document.messageList;
#    var len = ml.elements.length;
#    for (var i = 0; i < len; i++) {
#	var e = ml.elements[i];
#	if (e.name == "Mid") {
#	    Check(e);
#	}
#    }
#    ml.toggleAll.checked = true;
#}


