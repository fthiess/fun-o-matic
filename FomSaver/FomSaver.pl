#!/cygdrive/c/Perl/bin/perl 

# $Header$

# FomSaver: Client side of FomSaver game state saver, a component of
# the Fun-o-Matic Cafe Management System.  Info at fun-o-matic.org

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
# The Original Code is FomSaver module of Fun-o-Matic.
#
# The Initial Developer of the Original Code is
# Cyberscape Enterprises, Inc.
# Portions created by the Initial Developer are Copyright (C) 2004-5
# the Initial Developer. All Rights Reserved.
#
# Contributor(s):
#   Gregory Bloom (Gregory.Bloom@gmail.com)
#   Forrest Thiessen (thiessen@cyberscapearena.com)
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

use Tk;
use SOAP::Lite;
use DBI;
use Digest::MD5 qw(md5_hex);
use Win32::Internet;
use Win32;


#$ENV{HTTP_proxy} = "http://localhost:5049/";   # Uncomment if debugging with SOAPscope


# Authentication database parameters
my $db = 'cyberscape';
my $dbHost = 'louie.cyberscapearena.net';
my $dbPort = '3306';
my $dbUser = 'CsaSave';
my $dbPass = 'CHANGE_ME';
my $connString = "DBI:mysql:database=$db;$dbHost:$dbPort";

# FTP server parameters
my $ftpServer = "cyberscapearena.net";
my $ftpUser = "csasave";
my $ftpPass = "CHANGE_ME";
my $INET;
my $FTP;

# Hash that holds file status for all known game files for this user
# on both server and client
our ($configHash, $game);

my ($fomUser, $fomPass);

# GUI globals
my $top;
my ($loginFrame, $ulabel, $plabel, $user, $password);
my ($buttonFrame, $checkInButton, $checkOutButton, $exitButton);
my ($statusFrame, $status);
my $creditsFrame;


my $Win32User = Win32::LoginName();


# Set a null trap to prevent spurious ALRM signal from aborting
sub catchAlrm 
{
    my $signame = shift;
#    statusOut("Somebody sent me a SIG$signame");
}
$SIG{ALRM} = \&catchAlrm;



#######################################################################
# Construct and launch GUI
#######################################################################
$top = new MainWindow(-title => 'Cyberscape GameSaver');

my $image=$top->Photo(-data => recycle_gif(), -format => 'gif');
$top->Icon(-image => $image);

$loginFrame   = $top->Frame;
$buttonFrame  = $top->Frame;
$statusFrame  = $top->Frame;
$creditsFrame = $top->Frame;

$top->fontCreate('loginFont', -size => 12);

$ulabel   = $loginFrame->Label(-text => 'Username',
                               -font => 'loginFont')
                       ->pack(-side => 'left', -pady => 10);
$user     = $loginFrame->Entry(-width => 12,
                               -font => 'loginFont')
                       ->pack(-side => 'left');
$plabel   = $loginFrame->Label(-text => 'Password',
                               -font => 'loginFont')
                       ->pack(-side => 'right');
$password = $loginFrame->Entry(-width => 12,
                               -font => 'loginFont',
                               -show => '*')
                       ->pack(-side => 'right');
$loginFrame->pack;


$checkInButton = $buttonFrame->Button(-text => 'CheckIn',
                                      -width => 82,
                                      -command => sub { checkIn() }
                                      );
my $checkInIcon = $checkInButton->Photo(-data => checkin_gif(), -format => 'gif');
$checkInButton->configure(-image => $checkInIcon);

$checkOutButton = $buttonFrame->Button(-text => 'CheckOut',
                                       -width => 82,
                                       -command => sub { checkOut() }
                                       );
my $checkOutIcon = $checkOutButton->Photo(-data => checkout_gif(), -format => 'gif');
$checkOutButton->configure(-image => $checkOutIcon);

$exitButton = $buttonFrame->Button(-text => 'Exit',
                                   -width => 82,
                                   -command => sub { exit }
                                   );
my $exitIcon = $exitButton->Photo(-data => exit_gif(), -format => 'gif');
$exitButton->configure(-image => $exitIcon);

$checkOutButton->pack(-side => 'left',  -padx => 10);
$checkInButton ->pack(-side => 'left',  -padx => 10);
$exitButton    ->pack(-side => 'left',  -padx => 10);

$buttonFrame->pack;


$status = $statusFrame->Scrolled('Text');
$status->configure(-height      => 25,   
                   -background  => 'grey',
                   -foreground  => 'black',
                   -width       => 60,
                   -wrap        => 'word',
                   -scrollbars  => 'e',
                   -font        => 'arial'
                   );
$status->pack(-side => 'top',
              -padx => 10,
              -pady => 10
              );
$statusFrame->pack;

statusOut(<<END
Enter your cyberscapearena.com website username and password,
then press either the "Check Out" button or the "Check In" button.

Press the "Check Out" button and the beginning of your session to
fetch any saved games and settings from the Cyberscape server that are
newer than ones on this computer.

Press the "Check In" when you are finished playing to save all the latest
saved games and settings from this computer to the Cyberscape server.

The first time you use GameSaver, play normally, and "Check In" when you
are ready to leave.

If you don't have a username and password, sign up at
cyberscapearena.com.  It's free!

END
);

$creditsFrame->Label(-text => 'Fun-o-Matic.org')
             ->pack(-side => 'left');
$creditsFrame->Label(-text => 'FomSaver 0.2b2')
             ->pack(-side => 'right');
$creditsFrame->pack(-fill => 'x');


$user->focus;

MainLoop();
exit;           # Just in case. . .

#######################################################################
#######################################################################
# User interface callbacks
#######################################################################
#######################################################################


#######################################################################
# Subroutine to transfer all files that are newer on the CLIENT into
# the appropriate location on the SERVER
#######################################################################
sub checkIn {
    # Clear help message from status display
    clearStatus();

    # Verify login and password
    if (authenticateUser()) {
        # Get current save state for this user on server
        getUserConfig();

        # For each supported game, find files that are newer than server
        # version and check them in
        foreach $game (sort keys %{$configHash->{'games'}}) {
            traverseIn($configHash->{'games'}->{$game}->{'client dir tree'},
                       $configHash->{'games'}->{$game}->{'server dir tree'});
        }
        statusOut('***** Check In Complete *****');
    }
} 


#######################################################################
# Subroutine to transfer all files that are newer on the SERVER into
# the appropriate location on the CLIENT
#######################################################################
sub checkOut {
    # Clear help message from status display
    clearStatus();

    # Verify login and password
    if (authenticateUser()) {
        # Get current save state for this user on server
        getUserConfig();

        # For each supported game, find files that are newer on server
        # and check them out
        foreach $game (sort keys %{$configHash->{'games'}}) {
            traverseOut($configHash->{'games'}->{$game}->{'client dir tree'},
                        $configHash->{'games'}->{$game}->{'server dir tree'});
        }
        statusOut('***** Check Out Complete *****');
    }
} 


#######################################################################
#######################################################################
# General subroutines
#######################################################################
#######################################################################

#######################################################################
# Subroutine to compare username and MD5 hash of password to DB entry
#######################################################################
sub authenticateUser {
    # Disable buttons--no double submissions, please
    $checkInButton ->configure(-state => 'disabled');
    $checkOutButton->configure(-state => 'disabled');
    $top->update;

    # Get user/pass from GUI
    $fomUser = $user->get;
    $fomPass = $password->get;

    # Make connection to database
    my $dbh = DBI->connect($connString, $dbUser, $dbPass);

    if (not $dbh) {
        statusOut("Unable to connect to the Cyberscape database. Reason: $DBI::errstr");

        # Re-enable buttons
        $checkInButton ->configure(-state => 'normal');
        $checkOutButton->configure(-state => 'normal');
        $exitButton    ->configure(-state => 'active');
        $top->update;

        return;
    }

    # We're using a PHP-Nuke user database for authentication, so
    # query for field user_password
    my ($passHash) = $dbh->selectrow_array( 
        "SELECT user_password FROM nuke_users WHERE username=\'$fomUser\'");

    # Tidy up
    $dbh->disconnect();

    # Compare against MD5 hash of user-supplied password
    if (defined $passHash and
        defined $fomPass and
        $passHash eq md5_hex($fomPass)) {
            statusOut('User authentication successful. . . ' .
                      'please wait for file transfer. . .');
            return 1;
    }
    else {
        statusOut('User Authentication failed!\n\n'.
                  'You must use the same username/password you have registered\n'.
                  'on the Cyberscape website (www.cyberscapearena.com)');

        # Re-enable buttons
        $checkInButton ->configure(-state => 'normal');
        $checkOutButton->configure(-state => 'normal');
        $user->focus;
        $top->update;

        return 0;
    }

}


#######################################################################
# Subroutine to fetch config hash of supported games, along with
# current file stats for this user
#######################################################################
sub getUserConfig {
    statusOut("Fetching game save states from server");

    # First fetch the current config file hash that defines supported games
    # and the locations of their files
    my $soapResponse = 
        SOAP::Lite
            -> uri('http://cyberscapearena.net/FomSaverServer')
            -> proxy('http://cyberscapearena.net/FomSaver/FomSaverServer.cgi')
            -> getCurrentConfig($fomUser);


    if ($soapResponse->fault) {
        statusOut('Server state fetch failed: '.
                  $soapResponse->faultcode.' '.$soapResponse->faultstring, "\n");

        # Re-enable buttons
        $checkInButton->configure(-state => 'normal');
        $checkOutButton->configure(-state => 'normal');
        $user->focus;
        $top->update;

        return;
    }

    # Response from server ok, so get current state on local computer
    else {
        #my $argHash = $soapResponse->method;
        #$configHash = $argHash->{config};
        $configHash = $soapResponse->method->{config};

        # For each supported game, insert client dir tree info in config hash  
        foreach $game (sort keys %{$configHash->{'games'}}) {
            # Localize any excluded targets already in the manifest
            foreach my $target (sort keys %{$configHash->{'games'}->{$game}->{'manifest'}}) {
                my $newTarget = $target;
                $newTarget =~ s/PCUSER/$Win32User/g;

                if ($newTarget ne $target) {
                    $configHash->{'games'}->{$game}->
                        {'manifest'}->{$newTarget} =
                            $configHash->{'games'}->{$game}->
                                {'manifest'}->{$target};

                    delete $configHash->{'games'}->{$game}->
                            {'manifest'}->{$target};
                }
            }

            # Generate client dir tree
            foreach my $target (sort keys %{$configHash->{'games'}->{$game}->{'manifest'}}) {
                # If it's a valid (non-blocked) target, add it to the dir tree
                if ($configHash->{'games'}->{$game}->{'manifest'}->{$target}) {
                    if (-d $target) {
                        $configHash->{'games'}->{$game}->{'client dir tree'}->
                            {$target}->{'subdir'} = getTree($target);
                    }
                    elsif (-f $target) {
                        $configHash->{'games'}->{$game}->{'client dir tree'}->
                        	{$target} = getTree($target);
                    }
                }
            }
        }
    }
}


#######################################################################
# Subroutine takes a directory path and returns a multi-level hash of
# all files and sub-directories under that path
#######################################################################
sub getTree
{
    my $target = shift;

    my %dirHash;

    if (-d $target) {
        opendir(DIRHANDLE, $target);
        foreach my $entity (readdir(DIRHANDLE)) {
            next if ($entity eq '.' or $entity eq '..');

            # Skip entities that are specifically designated invalid for xfer
            next if (defined $configHash->{'games'}->{$game}->{'manifest'}->
                                {"$target\\$entity"} &&
                     $configHash->{'games'}->{$game}->{'manifest'}->
                            {"$target\\$entity"} == 0);

            my %statHash;

            @statHash{('dev','ino','mode','nlink',
                       'uid','gid','rdev','size',
                       'atime','mtime','ctime',
                       'blksize','blocks')} = (stat("$target\\$entity"));

            $dirHash{"$target\\$entity"} = \%statHash;

            if (-d "$target\\$entity") {
                $dirHash{"$target\\$entity"}->{'subdir'} = 
                    getTree("$target\\$entity");
            }
        }
    }

    # If we're doing a valid file, just store the stat for this file
    elsif ((not defined $configHash->{'games'}->{$game}->
                {'manifest'}->{$target} or
            $configHash->{'games'}->{$game}->{'manifest'}->{$target}) and
           -f $target) {

        my %statHash;

        @statHash{('dev','ino','mode','nlink',
                   'uid','gid','rdev','size',
                   'atime','mtime','ctime',
                   'blksize','blocks')} = (stat($target));

        $dirHash{$target} = \%statHash;
    }

    return(\%dirHash);
}



#######################################################################
# Subroutine to traverse CLIENT config hash, checking IN files that
# are newer
#######################################################################
sub traverseIn {
    my ($clientDirHash, $serverDirHash) = @_;

    $serverDirHash = {} if $serverDirHash eq '';

    foreach my $entity (sort keys %$clientDirHash) {
        my $clientEntity = $entity;
        my $serverEntity = mapClientToServer($entity);

        # If a file exists on the client but not on the server, 
        # or the local version is newer, check it in
        if (not exists $clientDirHash->{$clientEntity}->{'subdir'} and
            (not exists $serverDirHash->{$serverEntity} or 
             $clientDirHash->{$clientEntity}->{'mtime'} > 
               $serverDirHash->{$serverEntity}->{'mtime'}))
        {
             putFile($clientEntity, $serverEntity);   
        }

        # If we have a directory, recursively traverse it
        elsif (exists $clientDirHash->{$clientEntity}->{'subdir'}) {
            if (not exists $serverDirHash->{$serverEntity}) {
                mkdirOnServer($serverEntity);

                # Add a dir hash stub so we don't get undef on further
                # recursive traversal
                $serverDirHash->{$serverEntity}->{'subdir'} = {};
            }
            
            traverseIn ($clientDirHash->{$clientEntity}->{'subdir'},
                        $serverDirHash->{$serverEntity}->{'subdir'});
        }
    }
}



#######################################################################
# Subroutine to traverse SERVER config hash, checking OUT files that
# are newer
#######################################################################
sub traverseOut {
    my ($clientDirHash, $serverDirHash) = @_;

    $serverDirHash = {} if $serverDirHash eq '';

    foreach my $entity (sort keys %$serverDirHash) {
        my $clientEntity = mapServerToClient($entity);
        my $serverEntity = $entity;

        # Skip forbidden entities (items in manifest with zero value)
        next if (exists $configHash->{"games"}->{$game}->{'manifest'}->
                            {$clientEntity} and
                      not $configHash->{"games"}->{$game}->{'manifest'}->
                            {$clientEntity});

        # If a file exists on the server but not on the client, 
        # or the server version is newer, check it out
        if (not exists $serverDirHash->{$serverEntity}->{"subdir"} and
            (not exists $clientDirHash->{$clientEntity} or 
             $serverDirHash->{$serverEntity}->{'mtime'} > 
               $clientDirHash->{$clientEntity}->{'mtime'}))
        {
            getFile($serverEntity, $clientEntity);   

            # Set current access and modification times to match server
            utime ($serverDirHash->{$serverEntity}->{'atime'},
                   $serverDirHash->{$serverEntity}->{'mtime'},
                   $clientEntity);
        }

        # We have a directory, recursively traverse it
        elsif (exists $serverDirHash->{$serverEntity}->{'subdir'}) {
            if (not exists $clientDirHash->{$clientEntity}) {
                if (not -d $clientEntity and not mkdirOnClient($clientEntity)) {
                    return;
                }

                # Add a dir hash stub so we don't get undef on further
                # recursive traversal
                $clientDirHash->{$clientEntity}->{'subdir'} = {};
            }

            traverseOut ($clientDirHash->{$clientEntity}->{'subdir'},
                         $serverDirHash->{$serverEntity}->{'subdir'});
        }
    }
}


#######################################################################
# Subroutine to translate CLIENT path for this user and game to
# generic SERVER path
#######################################################################
sub mapClientToServer {
    my ($newTarget) = @_;

    my $ftpRoot = $configHash->{'ftp root'};

    $newTarget =~ s/C:/$ftpRoot\/$fomUser\/$game/;
    $newTarget =~ s/\\/\//g;
    $newTarget =~ s/$Win32User/PCUSER/g;

    return $newTarget;
}


#######################################################################
# Subroutine to translate SERVER path for this user and game to
# CLIENT path
#######################################################################
sub mapServerToClient {
    my ($newTarget) = @_;

    my $serverRoot = $configHash->{'server root'};

    $newTarget =~ s/$serverRoot\/$fomUser\/$game/C:/;
    $newTarget =~ s/\//\\/g;
    $newTarget =~ s/PCUSER/$Win32User/g;

    return $newTarget;
}


#######################################################################
# Subroutine to FTP a file from the server to the client
#######################################################################
sub getFile {
    my ($serverFile, $clientFile) = @_;

    my ($clientDir) = $clientFile =~ m{(.*\\)};

    # map serverDir to chrooted ftp root
    my $serverRoot = $configHash->{'server root'};
    my $ftpRoot = $configHash->{'ftp root'};
    $serverFile =~ s/$serverRoot/$ftpRoot/;

    # Make sure dir for this file exists before trying a put
    mkdirOnClient($clientDir);

    if (openFTP()) {
        statusOut(
         "Get file from $serverFile to $clientFile");

        # Get file
        if (not $FTP->Get($serverFile, $clientFile, 0)) {
            statusOut("Failed to fetch $serverFile");
        }

    }
}


#######################################################################
# Subroutine to FTP a file from the client to the server
#######################################################################
sub putFile {
    my ($clientFile, $serverFile) = @_;

    my ($serverDir) = $serverFile =~ m{(.*/)};

    # map serverDir to chrooted ftp root
    my $serverRoot = $configHash->{'server root'};
    my $ftpRoot = $configHash->{'ftp root'};
    $serverFile =~ s/$serverRoot/$ftpRoot/;

    # Make sure dir for this file exists before trying a put
    mkdirOnServer($serverDir);

    if (openFTP()) {
        statusOut("Put file from $clientFile to $serverFile");

        # Put file
        if (not $FTP->Put($clientFile, $serverFile)) {
            statusOut("Failed to put $clientFile");
        }
    }
}


#######################################################################
# Subroutine to create a new dir on client
#######################################################################
sub mkdirOnClient {
    my $clientDir = shift;

    my @subdirList = split(/\\/, $clientDir);

    my $oldPath = Win32::GetCwd();

    my $pathSoFar;

    my $createFlag = 0;
    foreach my $dir (@subdirList) {
        $pathSoFar .= $dir."\\";
        if (!Win32::SetCwd($pathSoFar)) {
            $createFlag = 1;

            if (!mkdir($pathSoFar)) {
                statusOut("Failed to to create dir $clientDir on client");
                Win32::SetCwd($oldPath);
                return 0;
            }
            elsif (!Win32::SetCwd($dir)) {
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


#######################################################################
# Subroutine to create a new directory on server, building all
# required parents
#######################################################################
sub mkdirOnServer
{
    my $serverDir = shift;

    # map serverDir to chrooted ftp root
    my $serverRoot = $configHash->{'server root'};
    my $ftpRoot = $configHash->{'ftp root'};
    $serverDir =~ s/$serverRoot/$ftpRoot/;

    my @subdirList = split(/\//, $serverDir);

    if (openFTP()) {
        my $oldPath = $FTP->Pwd();

        $FTP->Cd('/');
        my $pathSoFar;

        my $createFlag = 0;
        foreach my $dir (@subdirList) 
        {
            next if !$dir;
            next if $dir eq ".";

            # believe it or not, Cd() lies, so we have to check using Pwd
            $pathSoFar .= "/".$dir;
            if (!$FTP->Cd($dir) || $FTP->Pwd() ne $pathSoFar) {
                $createFlag = 1;

                if (!$FTP->Mkdir($dir)) {
                    statusOut("Failed to to create dir $serverDir on server");
                    $FTP->Cd($oldPath);
                    return 0;
                }
                elsif (!$FTP->Cd($dir)) {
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


#######################################################################
# Subroutine to add lines to the end of the GUI status display
#######################################################################
sub statusOut {
    $status->insert("end", join('\n', @_)."\n\n");
    $status->yviewMoveto(1);
    $top->update;
}


#######################################################################
# Subroutine to clear all text from GUI status display
#######################################################################
sub clearStatus {
    $status->delete('1.0', 'end');
}



#######################################################################
# Subroutine to open an FTP connection if it doesn't yet exist
#######################################################################
sub openFTP {
    if (not defined $FTP) {
        $INET = new Win32::Internet();
        my $result = $INET->FTP($FTP,
                                $ftpServer,
                                $ftpUser,
                                $ftpPass);
        if (not defined $result) {
            statusOut("Unable to connect to the Cyberscape FTP server");
            return 0;
        }
        else {
            statusOut("Connection to FTP server successful");
            return 1;
        }
    }
    else {
        return 1;
    }
}



#######################################################################
# Embedded graphics data generated using bintoscalar.pl utility
# button images generated at 
#  http://www.coolarchive.com/buttons.cfm?parameter=show&style=24
# (Resize to 60%, 19pt font)
#######################################################################

sub recycle_gif {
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


sub checkin_gif {
    my $binary_data = <<EOD;
R0lGODlhUgAVANUAAG5pcNjU2pqa6VNTaMbG79ra90xMVhQUFb29xlNVicvM+AAIvQAHrQAFVBAY
vRMarScwuCEonDU8zkNLzgAMuQANqAALlQALhQAIcwAIYxMhxhQhuQkMMyUupUJKvUpTxi81dlZe
1m546G513jI0UbS48fDx/gUWxiU2zjRByY+X50ZW1kpThGhuisnR90pTY////////wAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACH5BAEAADEALAAAAABSABUAAAb/QNPB
MCgaj8ikcslsFl+Dl9RArVqrJBIncBAUTOCweCwumM/otFrBbrsUrrh8Hi/Z7/h8SSDikEpkgYKB
aoVrbnB0igR6eQIjCQlfJi52ApeYmZqXKp2en6ChoqOkpCMjIRMtYC6oIa+wsbKztLW2t7i0Kysf
LQUKJSO7w8TFxsfIycrLyhMeCZUqKxLU1dYSMNkw1dnX3t/W3eDi4OUSKRAJdsLm2trU5Obl8df0
8tbo6sHt2/D93fHc1evnDxtBbv+22fOGrgOLEipGSEBBsWLFbBcvuoNBESMKjhq1deTo0aLHjSAt
qkQBIcIAiCNSrNQ48yRImyNzfhS5EufO+ZkqIVgY0CkECg1IkybNtnQpDKRMNaCE+lSpVHdWr1Ld
mtXqBgsgIq7o6rRq1LNmqypFS1VbVrZaySJ18ADsqbFyr2KNCzeqXrZu16blKtdBhQsgUEnQcKKx
48cntD3O1phyZcmTLUeGURny5sugPTteQOEwiBArUJxYwLq169ewY8ueTbt2bAoULGDAsEu17d/A
gwtvjVs3BooaSONezry58+fQo0uf/pzBYQwNGOOuwL279+/eLYgfT768+fPo06e/sLvBgRPb1ctH
f6G+/fv42e/ez7+////7cYBAA/UB+F8GCCao4IINNOjggxBGKOGEFDbAAQBBAAA7
EOD
    return($binary_data);
} # END checkin_gif...


sub checkout_gif {
    my $binary_data = <<EOD;
R0lGODlhUgAVANUAAG5pcNjU2pqa6VNTaMbG79ra90xMVhQUFb29xlNVicvM+AAIvQAHrQAFVBAY
vRMarScwuCEonDU8zkNLzgAMuQANqAALlQALhQAIcwAIYxMhxhQhuQkMMyUupUJKvUpTxi81dlZe
1m546G513jI0UbS48fDx/gUWxiU2zjRByY+X50ZW1kpThGhuisnR90pTY////////wAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACH5BAEAADEALAAAAABSABUAAAb/QNPB
MCgaj8ikcslsFl+Dl9RArVqrJBIncBAUTOCweCwumM/otFrBbrsUrrh8Hi/Z7/h8SSDikEpkgYKB
aoVrbnB0igR6eQIjCQlfJi52ApeYmZqXKp2en6ChoqOkpCMjIRMtYC6oIa+wsbKztLW2t7i0Kysf
LQUKJSO7w8TFxsfIycrLyhMeCZUqKxLU1TDXMNbZ1dzd3trf3Njb4dTX3ykQCXbC3ePnEvDl8/Hk
3+/29/nU6evB7uTgnZNXj2A9cdkMFjQncNtAbN3SdWBRQsUICSgyorimEUbHdxk5btS4cVxIjyJJ
pix5siVLkhkhRBhQcUQKlR5hvhTJM2fP/5MrP+J0+VMnBAsDOoVAoaGphmtOYUSV+pQqvqZQnWId
p3Wr1qxgrVLtusECCIsrumLzWpVt1q9it65VGzZu27taHTwweyotXa53w7KtOhfqXLiACRd+29RB
hQsgUEnQcKKyZWyWT1yrvJkz5syfNcPgnBl0aM+iL4+2vIDCYxAhVqA4saC27du4c+vezbu3b90U
KFjAgGHX7N/Ikytfbjv4cAwZNbQOTr269evYs2vfzh07g8cYGlAOXqG8+fPoz1tYz769+/fw48uX
f4F4gwMnyM/fH/+C//8ABlgfcQQWaOCBCBLIAQIN+JcgghlEKOGEFDZg4YUYZqjhhhx22AUABwAE
AQA7
EOD
    return($binary_data);
} # END checkout_gif...


sub exit_gif {
    my $binary_data = <<EOD;
R0lGODlhUgAVANUAAOmanfjLze/Gx4lTVr0ADq0ADb0QHa0TIM41Qs5DT/7w8bkAE6gAEpUAEIUA
D3MAC1QACMYTJrkUJzMJDbgnNZwhLaUlMsk0Rb1CTsZKV3YvN9ZWYuhufN5ueVEyNfG0umMADMYF
HM4lO9ZGWuePmoRKVIpob/fJ0mNKU3BtadrX1GhTU/fa2lZMTBUUFMa9vf///////wAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACH5BAEAADEALAAAAABSABUAAAb/QIWr
tSoaj8ikcslsFlErlLRFrVqrHs9E5QKwFOCweCxmmc/otDrAbp8Cp7h8Hv/Y7/j8B8CZeD5kgYKB
aoVrbnB0igJ6eQAdAwNfCid2AJeYmZqXJJ2en6ChoqOkpB0dGwkmYCeoG6+wsbKztLW2t7i0IyMZ
JiwBHx27w8TFxsfIycrLygkYA5UkIwjU1dbX2NUw29zZ1NvfMN7j5NUXFAN2wuXsCNzd3uDu4u31
1Ofpwfbk8tf0/+Le7WN3zkKJDyQ6IBDBsKHDhxAbboP4buJEERcjatzokEKFFQg7XOBIUuI7hycx
wmCYsaRLhhQarOi0QUSEmzhz6tyJsyKMz57cbm4T+pOn0aM6JTTQkHAE0qc5h+58R7Qq1Ks4DRxY
esopVqQ+iVKVGvQrVAMMHGhAhSBCiLdw48qdC9fn2213YYTAm5eu379wCSxIq2HDCBEhCChezLix
48eQI0ue/HjBggYPHuxCTLmz58+gF1vG/IBhBMGWU6tezbq169ewY7cukPYBBLeWGejezbs37wbA
gwsfTry48ePHHWSG4CJEbuTQjTuYTr26deWZs2vfzr179gkvIEz33h2E+fPo00NYz769+/fw48uH
MCFFEAA7
EOD
    return($binary_data);
} # END exit_gif...

