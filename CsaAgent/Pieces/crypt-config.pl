#!/usr/bin/perl -w

# This piece of code implements an encrypted configuration file.

use strict;

use Crypt::CBCeasy qw(Rijndael);
use Crypt::Rijndael;
use MIME::Base64;
use FindBin qw($Bin);

my (%config, $configText);
my $input;

my $configFile = $Bin."/csa.xfg";
my $key = "my key";

if (not -e $configFile) {
    print "No config file exists; establishing default parameters.\n";
    %config = ("param1" => "default1",
               "param2" => "default2"
              );
}

#######################################################################
# Read an encrypted config file into %config
#######################################################################
else {
    open CONFIG, $configFile;
    
    {local(undef $/);  #Setup to slurp the file
     $configText = Rijndael::decipher( $key, decode_base64(<CONFIG>) );}
    
    if (not $configText =~ s/CSA Configuration\n//) {
        die "Invalid config file"
    };
    foreach (split /\n/, $configText) {
        s/#.*//; s/^\s+//; s/\s+$//;  # clear whitespace & comments
        next unless length;
        my ($param, $value) = split(/\s*=\s*/, $_, 2);
        $config{$param} = $value;
    }
    
    close CONFIG;
}

#######################################################################
# config
# Display complete existing configuration
#######################################################################
if (@ARGV == 0) {
    print "Complete configuration:\n";
    while (my ($param, $value) = each(%config)) {
        print "$param = $value\n";
    }
    exit; # Don't re-write the config file
}

#######################################################################
# config <key>
# Display existing configuration for one key
#######################################################################
elsif (@ARGV == 1) {
    print "$ARGV[0] = $config{$ARGV[0]}\n";
    exit;  # Don't re-write the config file
}

#######################################################################
# config <key> <value>
# If <value> is null, delete a key; otherwise, add or change its
# value. Either way, write out the newly modified config file.
#######################################################################
elsif (@ARGV == 2) {
    if ($ARGV[1] eq "") {
        delete $config{$ARGV[0]};
        print "Key $ARGV[0] deleted.\n";
    }
    
    else {
        $config{$ARGV[0]} = $ARGV[1];
        print "Added: $ARGV[0] = $ARGV[1]\n";
    }
    
    open CONFIG, ">".$configFile;

    my $plainText = "CSA Configuration\n";  # Config file header
    while (my ($param, $value) = each(%config)) {
        $plainText .= "$param = $value\n";
    }
    
    print CONFIG encode_base64( Rijndael::encipher($key, $plainText) );

    close CONFIG;

    print "Modified config file written.\n";
}
