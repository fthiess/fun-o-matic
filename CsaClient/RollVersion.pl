#!/cygdrive/c/Perl/bin/perl

my $srcFile = shift;

open (SOURCE, "<$srcFile");
open (TEMP, ">$srcFile.$$");
while (<SOURCE>)
{
    if (m{VERSION = ([0-9\.]*)})
    {
        my $newVersion = $1 + .01;
        s/VERSION =.*/VERSION = $newVersion;/;
    }
    print TEMP "$_";
}
close(TEMP);
close(SOURCE);
unlink($srcFile);
rename("$srcFile.$$", "$srcFile");

