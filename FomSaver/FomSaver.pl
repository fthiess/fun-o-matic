#!/cygdrive/c/Perl/bin/perl 

# $Header$

# CsaSave: Client side of CsaSave game state saving system

# ***** BEGIN LICENSE BLOCK *****
# Version: MPL 1.1/GPL 2.0/LGPL 2.1
#
# The contents of this file are subject to the Mozilla Public License Version
# 1.1 (the "License"); you may not use this file except in compliance with
# the License. You may obtain a copy of the License at
# http://www.mozilla.org/MPL/
#
# Software distributed under the License is distributed on an "AS IS" basis,
# WITHOUT WARRANTY OF ANY KIND, either express or implied. See the License
# for the specific language governing rights and limitations under the
# License.
#
# The Original Code is CsaSave.
#
# The Initial Developer of the Original Code is
# Cyberscape Enterprises, Inc.
# Portions created by the Initial Developer are Copyright (C) 2004
# the Initial Developer. All Rights Reserved.
#
# Contributor(s):
#   Gregory Bloom (Gregory.Bloom@gmail.com)
#
# Alternatively, the contents of this file may be used under the terms of
# either the GNU General Public License Version 2 or later (the "GPL"), or
# the GNU Lesser General Public License Version 2.1 or later (the "LGPL"),
# in which case the provisions of the GPL or the LGPL are applicable instead
# of those above. If you wish to allow use of your version of this file only
# under the terms of either the GPL or the LGPL, and not to allow others to
# use your version of this file under the terms of the MPL, indicate your
# decision by deleting the provisions above and replace them with the notice
# and other provisions required by the GPL or the LGPL. If you do not delete
# the provisions above, a recipient may use your version of this file under
# the terms of any one of the MPL, the GPL or the LGPL.
#
# ***** END LICENSE BLOCK *****


use strict;

use DBI;
use Data::Dumper;
use Digest::MD5 qw(md5_hex);
use SOAP::Lite;
use Tk;
use Win32::Internet;
use Win32;

# authentication db info
my $db = 'cyberscape';
my $dbHost = 'louie.cyberscapearena.net';
my $dbPort = '3306';
my $dbUser = 'CsaSave';
my $dbPass = 'CHANGE_ME';
my $connString = "DBI:mysql:database=$db;$dbHost:$dbPort";

# FTP server info
my $ftpServer = "cyberscapearena.net";
my $ftpUser = "gbloom";
my $ftpPass = "CHANGE_ME";
my $INET;
my $FTP;

# hash that holds file status for all known game files for this user
# on both server and client
our ($configHash, $game);

my ($csaUser, $csaPass);

# GUI globals
my $top;
my ($loginFrame, $ulabel, $plabel, $user, $password);
my ($buttonFrame, $checkInButton, $checkOutButton, $exitButton);
my ($statusFrame, $status);


my $Win32User = Win32::LoginName();


# set null trap to prevent spurious ALRM signal from aborting
sub catchAlrm 
{
    my $signame = shift;
#    statusOut("Somebody sent me a SIG$signame");
}
$SIG{ALRM} = \&catchAlrm;


###########################
# construct and launch GUI

$top = new MainWindow( -title => "Cyberscape Saver" );

my $image=$top->Photo(-data => recycle_gif(), -format => 'gif');
$top->Icon(-image => $image);


$loginFrame = $top->Frame();
$buttonFrame = $top->Frame();
$statusFrame = $top->Frame();


$ulabel = $loginFrame->Label(-text => "      Login");
$plabel = $loginFrame->Label(-text => "Password");
$user = $loginFrame->Entry(-width => 10);
$password = $loginFrame->Entry(-width => 10, -show => '*');

$ulabel->pack(qw/-side left/);
$plabel->pack(qw/-side right/);
$user->pack(qw/-side left/);
$password->pack(qw/-side right/);

$loginFrame->pack();



$checkInButton = $buttonFrame->Button(qw/-text CheckIn -width 82/, 
                           -command => sub { checkIn() } );
my $checkInIcon = $checkInButton->Photo(-data => checkin_gif(), 
                                        -format => 'gif');
$checkInButton->configure(-image => $checkInIcon);

$checkOutButton = $buttonFrame->Button(qw/-text CheckOut -width 82/,
                            -command => sub { checkOut() } );
my $checkOutIcon = $checkOutButton->Photo(-data => checkout_gif(),
                                          -format => 'gif');
$checkOutButton->configure(-image => $checkOutIcon);

$exitButton = $buttonFrame->Button(qw/-text Exit -width 82/,
                        -command => sub { exit } );
my $exitIcon = $exitButton->Photo(-data => exit_gif(), -format => 'gif');
$exitButton->configure(-image => $exitIcon);

$checkInButton->pack(qw/-side left  -padx 10 -pady 10/ );
$checkOutButton->pack(qw/-side left  -padx 10 -pady 10/ );
$exitButton->pack( qw/-side right -padx 10 -pady 10/ );

$buttonFrame->pack();


$status = $statusFrame->Scrolled('Text');

$status->configure(-height      => 25,   
                   -background  => 'grey',
                   -foreground  => 'black',
                   -width       => 60,
                   -wrap        => 'word',
                   -scrollbars  => 'e',
                   -font        => 'arial');


$status->pack(qw/-side bottom -padx 10 -pady 10/);

$statusFrame->pack();

statusOut(<<EOF
Enter your CyberscapeArena.com website login and password,
then press either the "Check In" button or the "Check Out" button.

The "Check In" button will save all the latest game
state files from this computer to the Cyberscape server.

The "Check Out" button will fetch any game state files
from the Cyberscape server that are newer than ones already
on this computer.
EOF
);
          

$user->focus();

MainLoop();




############################################################################
# fetch config hash of supported games and current file stats for this user
sub getUserConfig
{
    statusOut("Fetching game save states from server");

    # first fetch the current config file hash that defines supported games
    # and the locations of their files
    my $soapResponse = 
        SOAP::Lite -> uri('http://cyberscapearena.net/CsaSaveServer')->
            proxy('http://cyberscapearena.net/user/CsaSaveServer.cgi')->
            getCurrentConfig($csaUser);


    if ($soapResponse->fault)
    {
        statusOut("Server state fetch failed: ".
                  $soapResponse->faultcode. 
                  " ". $soapResponse->faultstring, "\n");

        # re-enable buttons
        $checkInButton->configure(-state => 'normal');
        $checkOutButton->configure(-state => 'normal');
        $user->focus();
        $top->update();

        return;
    }

    # response from server okay, so get current state on local computer
    else
    {
        my $argHash = $soapResponse->method;
        $configHash = $argHash->{config};


        # for each supported game, insert client dir tree info in config hash  
        foreach $game (sort keys %{$configHash->{"games"}})
        {
            # localize any excluded targets already in the manifest
            foreach my $target
                (sort keys %{$configHash->{"games"}->{$game}->{"manifest"}})
            {
                my $newTarget = $target;
                $newTarget =~ s/PCUSER/$Win32User/g;

                if ($newTarget ne $target)
                {
                    $configHash->{"games"}->{$game}->
                        {"manifest"}->{$newTarget} =
                            $configHash->{"games"}->{$game}->
                                {"manifest"}->{$target};

                    delete $configHash->{"games"}->{$game}->
                            {"manifest"}->{$target};
                }
            }

            # generate client dir tree
            foreach my $target 
                (sort keys %{$configHash->{"games"}->{$game}->{"manifest"}})
            {
                # if it's a valid (non-blocked) target, add it to the dir tree
                if ($configHash->{"games"}->{$game}->{"manifest"}->{$target})
                {
                    if (-d $target)
                    {
                        $configHash->{"games"}->{$game}->{"client dir tree"}->
                            {$target}->{'subdir'} = getTree($target);
                    }
                    elsif (-f $target)
                    {
                        $configHash->{"games"}->{$game}->{"client dir tree"}->
                        	{$target} = getTree($target);
                    }
                }
            }
        }
    }
}


#######################################################################
# for passed directory path, return multi-level hash for all files and
# subdirs contained under that path
sub getTree
{
    my $target = shift;

    my %dirHash;

    if (-d $target)
    {
        opendir(DIRHANDLE, "$target");
        foreach my $entity (readdir(DIRHANDLE))
        {
            next if ($entity eq "." || $entity eq "..");

            # skip entities that are specifically designated invalid for xfer
            next if (defined $configHash->{"games"}->{$game}->{"manifest"}->
                                {"$target\\$entity"} &&
                     $configHash->{"games"}->{$game}->{"manifest"}->
                            {"$target\\$entity"} == 0);

            my %statHash;

            @statHash{("dev","ino","mode","nlink",
                       "uid","gid","rdev","size",
                       "atime","mtime","ctime",
                       "blksize","blocks")} = (stat("$target\\$entity"));

            $dirHash{"$target\\$entity"} = \%statHash;

            if (-d "$target\\$entity")
            {
                $dirHash{"$target\\$entity"}->{'subdir'} = 
                    getTree("$target\\$entity");
            }
        }
    }

    # if we're doing a valid file, just store the stat for this file
    elsif ((!defined $configHash->{"games"}->{$game}->
                {"manifest"}->{"$target"} ||
            $configHash->{"games"}->{$game}->{"manifest"}->{"$target"}) &&
           -f $target)
    {

        my %statHash;

        @statHash{("dev","ino","mode","nlink",
                   "uid","gid","rdev","size",
                   "atime","mtime","ctime",
                   "blksize","blocks")} = (stat($target));

        $dirHash{$target} = \%statHash;
    }

    return(\%dirHash);
}


#######################################################################
# transfer all files that are newer on the client into the appropriate
# location on the server
sub checkIn
{
    # clear help message from status display
    clearStatus();

    # verify login and password
    if (authenticateUser())
    {
        # get current save state for this user on server
        getUserConfig();

        # for each supported game, find files that are newer than server
        # version and check them in
        foreach $game (sort keys %{$configHash->{"games"}})
        {
            traverseIn($configHash->{"games"}->{$game}->{"client dir tree"},
                       $configHash->{"games"}->{$game}->{"server dir tree"});
        }
        statusOut("***** Check In Complete *****");
    }
} 


#######################################################################
# transfer all files that are newer on the server into the appropriate
# location on the client
sub checkOut
{
    # clear help message from status display
    clearStatus();

    # verify login and password
    if (authenticateUser())
    {
        # get current save state for this user on server
        getUserConfig();

        # for each supported game, find files that are newer on server
        # and check them out
        foreach $game (sort keys %{$configHash->{"games"}})
        {
            traverseOut($configHash->{"games"}->
                            {$game}->{"client dir tree"},
                        $configHash->{"games"}->
                            {$game}->{"server dir tree"});
        }
        statusOut("***** Check Out Complete *****");
    }
} 


########################################################
# compare username and MD5 hash of password to DB entry
sub authenticateUser
{
    # disable buttons
    $checkInButton->configure(-state => 'disabled');
    $checkOutButton->configure(-state => 'disabled');
    $top->update();

    # get user/pass from GUI
    $csaUser = $user->get();
    $csaPass = $password->get();

    # make connection to database
    my $dbh = DBI->connect($connString, $dbUser, $dbPass);

    if (! $dbh)
    {
        statusOut("Unable to connect to the Cyberscape database. Reason:".
                  $DBI::errstr);

        # re-enable buttons
        $checkInButton->configure(-state => 'normal');
        $checkOutButton->configure(-state => 'normal');
        $exitButton->configure(-state => 'active');
        $top->update();

        return;
    }

    # query for username and user_password
    my ($passHash) = $dbh->selectrow_array( 
        "SELECT user_password FROM nuke_users WHERE username=\'$csaUser\'");

    # tidy up
    $dbh->disconnect();

    # compare against MD5 hash of user-supplied password
    my $userHash = md5_hex($csaPass);

    if (defined $passHash && defined $userHash && $passHash eq $userHash)
    {
        statusOut("User authentication successful");
        return 1;
    }
    else
    {
        statusOut("User Authentication failed!");

        # re-enable buttons
        $checkInButton->configure(-state => 'normal');
        $checkOutButton->configure(-state => 'normal');
        $user->focus();
        $top->update();

        return 0;
    }

}


################################################################
# traverse client config hash, checking in files that are newer
sub traverseIn
{
    my ($clientDirHash, $serverDirHash) = @_;

    $serverDirHash = {} if $serverDirHash eq "";

    foreach my $entity (sort keys %$clientDirHash)
    {
        my $clientEntity = $entity;
        my $serverEntity = mapClientToServer($entity);

        # if a file exists on the client but not on the server, 
        # or the local version is newer, check it in
        if (!exists $clientDirHash->{$clientEntity}->{"subdir"} &&
            (!exists $serverDirHash->{$serverEntity} || 
             $clientDirHash->{$clientEntity}->{"mtime"} > 
               $serverDirHash->{$serverEntity}->{"mtime"}))
        {
             putFile($clientEntity, $serverEntity);   
        }

        # if we have a directory, recursively traverse it
        elsif (exists $clientDirHash->{$clientEntity}->{"subdir"})
        {
            if (!exists $serverDirHash->{$serverEntity})
            {
                mkdirOnServer("$serverEntity");

                # add a dir hash stub so we don't get undef on further
                # recursive traversal
                $serverDirHash->{$serverEntity}->{"subdir"} = {};
            }
            
            traverseIn ($clientDirHash->{$clientEntity}->{"subdir"},
                        $serverDirHash->{$serverEntity}->{"subdir"});
        }
    }
}



################################################################
# traverse server config hash, checking out files that are newer
sub traverseOut
{
    my ($clientDirHash, $serverDirHash) = @_;

    $serverDirHash = {} if $serverDirHash eq "";

    foreach my $entity (sort keys %$serverDirHash)
    {
        my $clientEntity = mapServerToClient($entity);
        my $serverEntity = $entity;

        # skip forbidden entities (items in manifest with zero value)
        next if (exists $configHash->{"games"}->{$game}->{'manifest'}->
                            {"$clientEntity"} &&
                      ! $configHash->{"games"}->{$game}->{'manifest'}->
                            {"$clientEntity"});

        # if a file exists on the server but not on the client, 
        # or the server version is newer, check it out
        if (!exists $serverDirHash->{$serverEntity}->{"subdir"} &&
            (!exists $clientDirHash->{$clientEntity} || 
             $serverDirHash->{$serverEntity}->{"mtime"} > 
               $clientDirHash->{$clientEntity}->{"mtime"}))
        {
            getFile($serverEntity, $clientEntity);   

            # set current access and modification times to match server
            utime ($serverDirHash->{$serverEntity}->{"atime"},
                   $serverDirHash->{$serverEntity}->{"mtime"},
                   $clientEntity);
        }

        # we have a directory, recursively traverse it
        elsif (exists $serverDirHash->{$serverEntity}->{"subdir"})
        {
            if (!exists $clientDirHash->{$clientEntity})
            {
                if (! -d $clientEntity && !mkdirOnClient("$clientEntity"))
                {
                    return;
                }

                # add a dir hash stub so we don't get undef on further
                # recursive traversal
                $clientDirHash->{$clientEntity}->{"subdir"} = {};
            }

            traverseOut ($clientDirHash->{$clientEntity}->{"subdir"},
                         $serverDirHash->{$serverEntity}->{"subdir"});
        }
    }
}


######################################################################
# translate client path for this user and game to generic server path
sub mapClientToServer
{
    my ($newTarget) = @_;

    my $serverRoot = $configHash->{"server root"};

    $newTarget =~ s/C:/$serverRoot\/$csaUser\/$game/;
    $newTarget =~ s/\\/\//g;
    $newTarget =~ s/$Win32User/PCUSER/g;

    return $newTarget;
}


##############################################################
# translate server path for this user and game to client path
sub mapServerToClient
{
    my ($newTarget) = @_;

    my $serverRoot = $configHash->{"server root"};

    $newTarget =~ s/$serverRoot\/$csaUser\/$game/C:/;
    $newTarget =~ s/\//\\/g;
    $newTarget =~ s/PCUSER/$Win32User/g;

    return $newTarget;
}

###########################################
# Get a file from the server to the client
sub getFile
{
    my ($serverFile, $clientFile) = @_;

    my ($clientDir) = $clientFile =~ m{(.*\\)};

    # make sure dir for this file exists before trying a put
    mkdirOnClient($clientDir);

    if (openFTP())
    {
        statusOut(
         "Get file from $serverFile to $clientFile");

        # get file
        if (!$FTP->Get($serverFile,
                       $clientFile, 
                       0))
        {
            statusOut("Failed to fetch $serverFile");
        }

    }
}

###########################################
# Put a file from the client to the server
sub putFile
{
    my ($clientFile, $serverFile) = @_;

    my ($serverDir) = $serverFile =~ m{(.*/)};

    # make sure dir for this file exists before trying a put
    mkdirOnServer($serverDir);

    if (openFTP())
    {
        statusOut(
         "Put file from $clientFile to $serverFile");

        # put file
        if (!$FTP->Put($clientFile,
                       $serverFile))
        {
            statusOut("Failed to put $clientFile");
        }
    }
}


#############################
# create a new dir on client
sub mkdirOnClient
{
    my $clientDir = shift;

    my @subdirList = split(/\\/, $clientDir);

    my $oldPath = Win32::GetCwd();

    my $pathSoFar;

    my $createFlag = 0;
    foreach my $dir (@subdirList)
    {
        $pathSoFar .= $dir."\\";
        if (!Win32::SetCwd($pathSoFar))
        {
            $createFlag = 1;

            if (!mkdir($pathSoFar))
            {
                statusOut("Failed to to create dir $clientDir on client");
                Win32::SetCwd($oldPath);
                return 0;
            }
            elsif (!Win32::SetCwd($dir))
            {
                statusOut("Failed to to CD to new dir $dir on client");
                Win32::SetCwd($oldPath);
                return 0;
            }
        }
    }

    Win32::SetCwd($oldPath);
    statusOut("client: mkdir $clientDir") if $createFlag;
    return 1;
}

############################################################
# create a new dir on server, building all required parents
sub mkdirOnServer
{
    my $serverDir = shift;

    my @subdirList = split(/\//, $serverDir);

    if (openFTP())
    {
        my $oldPath = $FTP->Pwd();

        $FTP->Cd('/');
        my $pathSoFar;

        my $createFlag = 0;
        foreach my $dir (@subdirList)
        {
            next if !$dir;

            # believe it or not, Cd() lies, so we have to check using Pwd
            $pathSoFar .= "/".$dir;
            if (!$FTP->Cd($dir) || $FTP->Pwd() ne $pathSoFar)
            {
                $createFlag = 1;

                if (!$FTP->Mkdir($dir))
                {
                    statusOut("Failed to to create dir $serverDir on server");
                    $FTP->Cd($oldPath);
                    return 0;
                }
                elsif (!$FTP->Cd($dir))
                {
                    statusOut("Failed to to CD to new dir $dir on server");
                    $FTP->Cd($oldPath);
                    return 0;
                }
            }
        }
        $FTP->Cd($oldPath);
        statusOut("server: mkdir $serverDir") if $createFlag;
        return 1;
    }
}


###############################################
# add line(s) to the end of the status display
sub statusOut
{
    $status->insert("end", join('\n', @_)."\n\n");
    $status->yviewMoveto(1);
    $top->update();
}

#####################################
# clear all text from status display
sub clearStatus
{
    $status->delete('1.0', 'end');
}


########################################################
# try to open an FTP connection if it doesn't yet exist
sub openFTP
{
    if (!defined $FTP)
    {
        $INET = new Win32::Internet();
        my $result = $INET->FTP($FTP,
                                $ftpServer,
                                $ftpUser,
                                $ftpPass);
        if (!defined $result)
        {
            statusOut("Unable to connect to the Cyberscape FTP server");
            return 0;
        }
        else
        {
            statusOut("Connection to FTP server successful");
            return 1;
        }
    }
    else
    {
        return 1;
    }
}



################################################################
# Embedded graphics data generated using bintoscalar.pl utility

sub recycle_gif 
{
	# FILENAME: C:/cygwin/home/gr138491/dev/arena/sg/recycle.gif
	# THIS FUNCTION RETURNS A BASE64 ENCODED
	# REPRESENTATION OF THE ABOVE FILE.
	# SUITABLE FOR USE BY THE -data PROPERTY.
	# OF A Perl/Tk PHOTO.
	my $binary_data = <<EOD;
R0lGODlhIAAgAMQAAAAAAP///wAAzAAAmQAAdwAAZgAAVf//Zv//mf//zP8AAN0AAMwAALsAAKoA
AJkAAIgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACwAAAAA
IAAgAAAF/2AijmRpnmiqrmyLHjAiz7J7Hg3DLPyi+ApRoWCwHRC5XU/BFBGGhmhLluwBhU+ilCXT
KXnBxDMb3aKo3u/COYaaT8hGUtcjtbVFeFye5pkKZG8jSA5yfGkngG4mMoWFciJJKIpEjA8Ojw0k
OSh3BSUIDpeFJpqdlKCXozZiBK4FCCUPqg6srrexJBCzora3BLkjD7uzrAO/wSK7xCkDJgPHrsnK
ENUPKNAk0Ns1JdXW2Nki29DT1N8QJ+QJ5OUo6LsmAgLt5Obn6Ncj8/T1CAcp4BHTx68fN4AqBMZL
UNBgtxUCCTbcBqOFQBEN51FEaLEaxowGK7ISQUMGjJMiRwPaCAEAOw==
EOD
	return($binary_data);
} # END recycle_gif...



##################################################################
# button images generated at 
#  http://www.coolarchive.com/buttons.cfm?parameter=show&style=24
sub checkin_gif 
{
	# FILENAME: C:/cygwin/home/gr138491/dev/arena/sg/CheckIn.gif
	# THIS FUNCTION RETURNS A BASE64 ENCODED
	# REPRESENTATION OF THE ABOVE FILE.
	# SUITABLE FOR USE BY THE -data PROPERTY.
	# OF A Perl/Tk PHOTO.
	my $binary_data = <<EOD;
R0lGODlhUgAVAOcAABUBAQkMMykCBCEhKQAFVAAIYwAIczI0US81dkVFWkpTY1NTaAALhUpThAAL
lQANqAAHrQAMuQAIvRMarRQhuRAYvSEonCUupScwuAUWxhMhxiU2zjRByRAg1ikwziQx1jU8zjBB
3lNViUJKvWJrjHN7vUpTxkNLzkZW1kFK3lZe1llh3ldl52513m546HuD74OD3o+X55qa6aqv76y0
962t97q777fA97y++cbG78nR98vM+Nra9+vt/v7+/////9vh+dPZ+O7x/M7V99jZ9urq+snN86ux
7aer65KY5pid5rm87nuB34GH4HWB4IaQ5FFg2F1r28fL8n2J4mh13Zeg6HuA32ht2k5U1GFm2MLE
8Ftg10FI0VRa1Z+i56uu6khO0nF23I6S44WJ4Vxp2jlI0k5b13F834WP40BP1FRi2KWs6pef53uF
4TJC0b3C8GZy3DhDzmVu2be77T9K0CEuyXuD3zA8zU9Z1I+V40ZR0ik1y52j53B43Fpk14iQ47O4
7Sw6zhwry5if50RR1CQzzTtJ0jRB0Fxn2Why3HN93wBTUwAAAwAeAAAAAAB4AAAA1AAA8QAv8QAA
UwAAoQAAOAAAFwAACAAoOwAqAACVAAA5AAAo7gAqOACVFwA5CADwfgA1LAB0ewA7AACwiABmbQAh
jQA7AAAA1AAA8QAA8QAAUwDw8AA18QB08QA7UwCsAgDsAADxAABTAACIGAA2XQB0+QA7d6ywAOvs
DPHx+lNTfwBFfgAAAAAAAAAAAGRUAJkqAPj5AHd3AAAAAAAADC8T+gAAfyB4fioTAJUTgDkAAABF
dwAAwgAA+AAAd4jAcOth8fEW/FMAd4iIOAbsHC/x+QBTdzwAHuwCHPEA+VMAd5FECIHuAvnxAHdT
AKCRGpmBAvj5AHd3AP+YwP8qYf/5Fv93AEz/Aez/APH/AFP/AIJUAMjuAPzxAHdTALhcPAnD7S/8
8QB3Uyh4BCoTAJUTADkAACgKASoC7pUA8TkAUygaPyoCAJUAADkAACH+JVBvd2VyZWQgYnkgQ29s
ZCBGdXNpb24gYW5kIENGWF9JTUFHRQoAIfkEAQAAPwAsAAAAAFIAFQAACP4AfwBIsKCgwYMIEypc
yLBhQQULFEhMQLGixYoHDgQQKINHDx8+eogcSbJkDx4oU6pcyXKHy5c6duiYSTMIzZk3ct6wwbOn
TxszZLgIcMAGyKNITSo1ybJpS5gygQi5STXHz59BW4gQwSOkjhlBZYgdS7asjBho06pdy7bt2h9H
3MpF26KFihMkROqwq6Kv379/lzQBTLiw4cOIE6tAgcIECR47ZrRgTLky5SeMf/ywzLmz58+gQzM+
MUKEDhsxUIBYzZq1Fc2ar2huTbu27duts/zAgrv3ag4YRACdfDuLFtqat2iBzXrLD+M/WC/X3GX2
ai/Ra+8G8cOLcua+Qf4AFy75NhctW5BrFiP7R5fV27FkB6OFtxcu1rl7sb29u5cu+P1whW/AXdDA
DDG0AMIGDDa4ARs/OMigZg5S2EaEG7ixxoQSUrgBhhJOWMaHIKbhYYgOYmDBAgi2wAGKJzYYI4Ue
tjHihx1GaMYZKHJIYoUg9rgBBg4sgJYKG2ig5JIaaBYHk03+wOQPcmgwB2yw0fFDHVNieQeUS0rZ
pB1T4gEmmBQ4gECCKJypgR6aLXllnEraISacXE5JppJy0KmZH2eK+cOeGtjpJpMVTKBmXW26mccP
X/rxg5ZiRqkBlz/MsaQfd2hWpR12ihlqoEr+kEeYmh6qZAUPMICAXcAgaJDBrLTSiohmhMz6AyCz
3vqDIrQOgiutf2hWSAaaBfvDILXqqiuvGQhSLLPN1ipBBK0isNgGGUjg7bfghivuuOSWa+6540YQ
gQMGGMAYt+jGK++89H6rLrsGMKjBter26++/AAcs8MAEFxwwBK0aQICs6j7g8MMQRwyxAxRXbPHF
GGes8cYbM9AuAQBk0DDHJGvMwMkop6yyx+227PLLMMfc8kYEnCxzzAXkrPPOPBPg889ABy300EQX
TcBGAQEAOw==
EOD
	return($binary_data);
} # END checkin_gif...




sub checkout_gif 
{
	# FILENAME: C:/cygwin/home/gr138491/dev/arena/sg/CheckOut.gif
	# THIS FUNCTION RETURNS A BASE64 ENCODED
	# REPRESENTATION OF THE ABOVE FILE.
	# SUITABLE FOR USE BY THE -data PROPERTY.
	# OF A Perl/Tk PHOTO.
	my $binary_data = <<EOD;
R0lGODlhUgAVAOcAABUBAQkMMykCBCEhKQAFVAAIYwAIczI0US81dkVFWkpTY1NTaAALhUpThAAL
lQANqAAHrQAMuQAIvRMarRQhuRAYvSEonCUupScwuAUWxhMhxiU2zjRByRAg1ikwziQx1jU8zjBB
3lNViUJKvWJrjHN7vUpTxkNLzkZW1kFK3lZe1llh3ldl52513m546HuD74OD3o+X55qa6aqv76y0
962t97q777fA97y++cbG78nR98vM+Nra9+vt/v7+/////5id5rm87nuB34GH4HWB4IaQ5FFg2Keu
64+Y5l1r28fL8n2J4mh13bK57peg6HuA32ht2k5U1HF23J+i51tg18LE8EFI0VRa1WFm2Kuu6khO
0oWJ4Y6S41xp2jlI0k5b13F834WP40BP1FRi2KWs6pef50dV1XuF4TJC0b3C8GZy3DhDzmVu2be7
7T9K0CEuyXuD3zA8zXB43I+V409Z1J2j50ZR0ik1y1pk14iQ47O47Sw6zhwry5if50RR1CQzzTtJ
0jRB0Fxn2Why3HN93xQkyVBc1wD/AACUAADsAACRkQBTUwAAAwAeAAAAAAB4AAAA1AAA8QAvkQAA
UwAAoQAAOAAAFwAACADQOwA8AAApAAA5AADQ7gA8OAApFwA5CAAIfgDwLAChewA5AAAoiAABbQAT
jQA7AAAA1AAA8QAAkQAAUwAI8ADw8QChkQA5UwCsAgDsAACRAABTAACgGADwXQCh+QA5d6ywAOvs
/JGR91NTfwBFgAAAAAAAAAAAAGRUAJkqAPj5AHd3AAAAAAAA/C8T9wAAf8h4gDwTACkTgjkAAABF
dwAAwgAA+AAAd4g4cOto8ZEW/FMAd4iIOAbsHC+R+QBTdzwAHuwCHJEA+VMAd5FECIHuAvmRAHdT
AKCRGpmBAvj5AHd3AP+YOP8qaP/5Fv93AEz/Aez/AJH/AFP/AIJUAMjuAPyRAHdTABhcPArD7S/8
kQB3U9B4BDwTACkTADkAANAKATwC7ikAkTkAU9AaQDwCACkAADkAACH+JVBvd2VyZWQgYnkgQ29s
ZCBGdXNpb24gYW5kIENGWF9JTUFHRQoAIfkEAQAAPwAsAAAAAFIAFQAACP4AfwBIsKCgwYMIEypc
yLBhQQULFEhMQLGixYoHDgQQKINHDx8+eogcSbJkDx4oU6pcyXKHy5c6duiYSbPmzBs4b9jYybOn
jRkyXAQ4YAOk0aMmk5pkybQlTJk2o+bw6RNoCxEieITUMQOojK9gw4qVEaOs2bNo06pdy5ZtixYq
TpAQqQOuirt4VQARkrev37+AAwsenBcFChMkeOyY0cKwYyJGUBT54biy5cuYM1cucuQHkiSaQ1c+
MUKEDhsxUIBY/aP1DyhRfqyeTbu27du4Qchm/WNK7tpVntjmgEHEz8astdSWTcW18NVVoGD58VyL
6yxXXs/ubXv37C0/rP6AgEJ99ZPWU1y7pkKbuHHGq614394cSpbWq5vzhh4FBJUp8kFhnm/d1Saf
cPLNRt4P96mXRXsYXNDADDG0AMIGZfywwYYc/gAGhxtoeIaGG/7gxQZjkNihGCiGASKIKnaoYRpf
cIhGaxumQcaLHGJgwQIUtsBBiDGWiAaMRHKYxoYZvvgDi0Ui6aSLReIY4hg8boiBAwuUpcIGGrSm
wZhk/kDmmGa2od6aZ4YJR2tttFnmHG3+4EaYdZoZZhxyjkmBAwhUiMKYdvzwxphxmKnnmHDYoUGh
dbQpx6JxsGGoBpbi0eebbJDphp4/yEHmHGKGqemYdJBZwQSAvjUomv1z8GknnoT+sMahdcw6Jh53
/NBpom+W+QOfbb7RGhyP6lrqp6W2dqgcp2pQwQMMIAAXCBpkoK0eP+ihLSA/aJuBa39o60dr3mr7
R2uDaPtDINry0Zof4tZLSB95wFvvID/kUe4PhIhLSLeFiCtBBNQioAIKG2QgwcMQRyzxxBRXbPHF
GFMcQQQOGGCAYQ1nLPLIJJcM8cYdG7ChBgdv7PLLMMcs88w012yzzBBQawAB2W78wM9ABy100A4U
bfTRSCet9NJMM82AxwQAkIHPTVe9NANYZ6311k977PXXYIctttcbEYD12GIXoPbabLdNwNtwxy33
3HTXbTcBGwUEADs=
EOD
	return($binary_data);
} # END checkout_gif...




sub exit_gif 
{
	# FILENAME: C:/cygwin/home/gr138491/dev/arena/sg/Exit.gif
	# THIS FUNCTION RETURNS A BASE64 ENCODED
	# REPRESENTATION OF THE ABOVE FILE.
	# SUITABLE FOR USE BY THE -data PROPERTY.
	# OF A Perl/Tk PHOTO.
	my $binary_data = <<EOD;
R0lGODlhUgAVAOcAAAIVATMJDQQpAikhIVQACGMADHMAC1EyNXYvN1pFRWNKU2hTU4UAD4RKVJUA
EKgAEq0ADbkAE70ADq0TILkUJ70QHZwhLaUlMrgnNcYFHMYTJs4lO8k0RdYQJs4pNtYkNs41Qt4w
RolTVr1CToxibL1zfcZKV85DT9ZGWt5BT9ZWYt5ZZudXad5ueehufO97ht6Dh+ePmumane+qsfes
tvetr++6vPe3wvm8wO/Gx/fJ0vjLzffa2v7r7f/+/v///+yutOF7heigp/LLz9llcNhRZOSGk+6y
u+aPm9lXad1oefLHzeunsN9uft97g/DCxddbZdxxe+qrsdpoctJIU9ROWeOOleGFjNFBTdhha+ef
pdVUX99xf+eXodEyR/C9w9dOX+F7iNRAU+OFkdVHWeqlrthUZtpcbNI5Tdxmdt97htllcc44SM0w
QdJGVe23veedpeOPmMkhM9A/TsspOtdaZ9RPXdxwe9A0Ru2zutlca9REVeOIk+eYoc4sP99zgMsc
MckUKtxodc0kONI7TddQYAD/AAD/AACU8ADs8QC2tgBSUgAAAwAeAAAAAAB4AAAA1AAA8QAvtgAA
UgAAoQAAOAAAFwAACABoOwBvAACZAAA6AABo7gBvOACZFwA6CADIfgBdLAAfewA5AACYiAAjbQDU
jQA5AAAA1AAA8QAAtgAAUgDI8ABd8QAftgA5UgCsAgDsAAC2AABSAABgGABeXQAf+QA5d6ywAOvs
rLa2+VJSfwBFfgAAAAAAAAAAAGRUAJkqAPj5AHd3AAAAAAAArC8T+QAAf2B4fm8TAJkTgDoAAABF
dwAAwgAA+AAAd4gQcOtm8bYW/FIAd4iIOAbsHC+2+QBSdzwAHuwCHLYA+VIAd5FECIHuAvm2AHdS
AKCRGpmBAvj5AHd3AP+YEP8qZv/5Fv93AEz/Aez/ALb/AFL/AIJUAMjuAPy2AHdSALhcPAnD7S/8
tgB3Umh4BG8TAJkTADoAAGgKAW8C7pkAtjoAUmgaP28CAJkAADoAACH+JVBvd2VyZWQgYnkgQ29s
ZCBGdXNpb24gYW5kIENGWF9JTUFHRQoAIfkEAQAAPwAsAAAAAFIAFQAACP4AfwBIsKCgwYMIEypc
yLBhQQULFEhMQLGixYoHDgQQKINHDx8+eogcSbJkDx4oU6pcyXKHy5c6duiYSbPmzBs4b9jYybOn
jRkyXAQ4YAOk0aMmk5pkybQlTJk2o+bw6RNoCxEieITUMQOojK9gw4qVEaOs2bNo06pdy5ZtixYq
TpAQqQOuirt48+rdy7fvXSFDiPgdTPguChQmSPDYMaPF4ceQI0uObOTHDySTHyv5sSSz58+ST4wQ
ocNGDBQgUqtezbp1aic/oICwLMW1bRBPbuu+zQGDiJ+Od++u8iNLais/tKTWYnn5jymWmVueLlu4
8N6/G1vXfeWHaiw/qP6obj4byhba02lv3937QoMZMVqA2EC/vv37+DdYpk+mixj7ZPzwxQ/17bfB
F2Xkp+CC92FgwQLwtcABgxTq94MZYaSHRn1j/JBGgQSecWGFJNqHgQMLlKXCBhq06OKLMMaogRo/
qCFji2tY5qKONLZx449AtkiBAwjEh0KQSGqgo4ty7PiGkmu0qGOOdbhoR5JBVjABkW8dieWPlsXh
4pMazPEGHUr+MEeaZVomhxx3VPnljRU8wAACcIGgQQZ89unnn4D2GcgfPwiCB59+5NEnIJZl0Cif
hBYSSKCUVipBBHYioAIKG2QgwaeghirqqKSWauqpqJIaQQQOGGDAYXGdpirrrLTWCuqqrRpAnwaX
rurrr8AGK+ywxBZrrLAQ2GkAAXuu+sCz0EYrbbQOVGvttdhmq+223HLLgKsEAJCBs92Wuy0D6Kar
7rrfuuruu/DGK6+7GxGA7rzyFqDvvvz2S8C/AAcs8MAEF2wwARsFBAA7
EOD
	return($binary_data);
} # END exit_gif...


