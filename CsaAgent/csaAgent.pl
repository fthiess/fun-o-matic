#!perl -w

# CSA Client Version
my $VERSION = "2.00a1";


use strict;
use File::Listing;
use Net::FTP;
use Fcntl qw(:seek);
use Data::Dumper;
use Win32::Service;
#use HTTP::Daemon;
#use HTTP::Status;  
#use URI::Escape;
#use CGI qw/:standard/;
#use CGI::URI2param qw(uri2param);
use Win32;    
use Win32::Process;
use Win32::Process::Info;
use Win32::Sound;
use Win32API::Registry 0.21 qw( :ALL );
use Win32::TieRegistry 0.20 qw(
        TiedRef $Registry
        Delimiter /  ArrayValues 1  SplitMultis 1  AllowLoad 1
        REG_SZ REG_EXPAND_SZ REG_DWORD REG_BINARY REG_MULTI_SZ
        KEY_READ KEY_WRITE KEY_ALL_ACCESS
    );
use SOAP::Transport::HTTP;


package PerlSvc;

our $serviceState = {};
our $stateService = [];

our %Config;

my $daemon;

sub init
{
    $daemon = SOAP::Transport::HTTP::Daemon
      -> new (LocalPort => 8012)
      -> dispatch_to('Csa')
      -> handle
      || die;
}

sub Startup 
{
    init();

    # main loop
    while (ContinueRun(5))
    {
        main::doCSA();
    }
}

sub Interactive 
{
    init();

    do
    {
        main::doCSA();
    } while (PerlSvc::Sleep(5));
}

sub Install 
{
    $Config{ServiceName} = 'CSAAgent';
    $Config{DisplayName} = "CSA Agent Service $VERSION";
    $Config{Interactive} = 'TRUE';
#    $Config{UserName} = 'Cyber-01\\Manager';
#    $Config{Password} = 'CHANGE_ME';
}

sub Remove 
{
    $Config{ServiceName} = 'CSAAgent';
}

sub Help 
{
    print <<EOF;
\nThis service provides a SOAP server that offers cybercafe management functions.
\n\n
EOF

}

#####################################################
# CSA Methods
#####################################################

package Csa;

# ps: Returns information about currently running processes
#     in two hashes, with the keys to both being the path to
#     a running executable: %procID contains the process IDs,
#     and %userTime contains the number of seconds of user
#     time used by each process.
sub ps {

   my %procId;
   my %userTime;

   my $pi = Win32::Process::Info->new();
   my @info = $pi->GetProcInfo();

   foreach my $proc (@info) {
        if (defined $proc->{ExecutablePath}) {
            $procId{$proc->{ExecutablePath}} = $proc->{Handle};
            $userTime{$proc->{ExecutablePath}} = $proc->{UserModeTime};
        }
    }

   return (1,%procId,%userTime);
}

# kill: Send kill signal to all processes in input parameter list.
#       Returns 1 if all kill messages were successful, otherwise 0.
sub kill {
    my ($class, @proclist) = @_;
    my $success = 1;
    
    foreach my $proc (@proclist) {
        my $dead = Win32::Process::kill(9, $proc);
        if ($dead) {
            $success = 0;
        }
    }
    return $success;
}

# volume: If called with one parameter, sets the volume to the level
#         specified.  Regardless of whether a new volume level is
#         specified or not, returns two values giving the current
#         left and right volume settings, or -1 if the operation failed.
sub volume {
 
my ($class,$newVol) = @_;
if (@_ gt 1)
{
    $newVol = 0 if $newVol < 0;
    $newVol = 255 if $newVol > 255;

    if (not defined Win32::Sound::Volume($newVol))
    {
        $content .= "Can't set volume to $newVol<br>\n";
    }

}

if( not defined Win32::Sound::Volume() ) 
{
    $content .= "Can't get volume: $!";
}
my ($left, $right) = 
    Win32::Sound::Volume();
return ($left,$right);
                
            } 
}

# play: If called with a single parameter, will play a sound contained in
#       a file by that name in the csa\sounds directory.  If called with
#       no parameter, will return an array containing the names of the
#       sounds available to be played (which are, the names of the files
#       in the csa\sounds directory).
sub play {
    my ($class,$whichSound) = @_;
    if (@_ gt 1) {
        my $soundFile = "C:/Program Files/CSA Client/Sounds/".$whichSound;

        if (! -f $soundFile)
        {
            $content .= "Soundfile $soundFile not found!<br>\n";
        }
        else
        {
            if (not defined Win32::Sound::Play($soundFile, SND_ASYNC))
            {
                $content .= "Can't play $soundFile!<br>\n";
            }
            else
            {
                $content .= "<h2>$soundFile played</h2>\n";
            }
        }
    }

    opendir(SOUNDS, "C:/Program Files/CSA Client/Sounds");
    my @sounds = grep (/\.wav/, readdir(SOUNDS));
    foreach my $sound (@sounds)
    {
        $content .= "<li>$sound<br>\n";
    }

}

sub reboot
{
}

sub shutdown
{
}

sub launch
{
}

sub cmd
{
}

sub version
{
    return "CSA Agent Version $VERSION";
}

sub putfiles
{
}

sub getfiles
{
}


########################## OLD CSA STUFF ############################
#
#package main;
#
#
#
#sub doCSA
#{
#    while (PerlSvc::ContinueRun() && (my $connection = $httpd->accept)) 
#    {
#        my $content;
#
#        while (PerlSvc::ContinueRun() && (my $request = $connection->get_request))
#        {
#            my %form = $request->uri->query_form();
##########################################################################
#            elsif ($request->method eq 'GET' 
#                and $request->url->path eq "/reboot") 
#            {
#
#                $content .= "<h1>".
#                            ($form{reboot} ? "Rebooting" : "Shutting Down").
#                            "</h1>";
#
#
#                my $okay = AllowPriv("SeShutdownPrivilege", 1);
#                if ($okay)
#                {
#                    $content .= "Set SeShutdownPrivilege successful<p>\n";
#                }
#                else
#                {
#                    $content .= "Unable to set SeShutdownPrivilege<p>\n";
#                }
#
#
#                my $localMachine = "";
#                my $downType = ($form{reboot} ? "reboot " : "shutdown ");
#                $form{delay} = 0 unless $form{delay};
#                $form{force} = 0 unless $form{force};
#                $form{message} = "System $downType in $form{delay} seconds" 
#                                     unless $form{message};
#                
#                $okay = InitiateSystemShutdown($localMachine,  
#                                               $form{message}, 
#                                               $form{delay},
#                                               $form{force}, 
#                                               $form{reboot} );
#
#                if ($okay)
#                {
#                    $content .= "System $downType successfully initiated<p>\n";
#                }
#                else
#                {
#                    $content .= "System $downType failed: $^E<p>\n";
#                }
#                
#
#                $content .= end_html();
#                sendContent($connection, $content);
#                
#            } 
###########################################################################
#            elsif ($request->method eq 'GET' 
#                and $request->url->path eq "/launch") 
#            {
#
#                $content .= "<h1>Launching</h1>\n";
#
#                $content .= end_html();
#
#                
#                if (exists $form{process})
#                {
#
#                    if (!exists $form{dir})
#                    {
#                        $form{dir} = ".";
#                    }
#                        
#$content .= "Launching ".uri_unescape($form{process})." ".uri_unescape($form{arguments})." in dir ".uri_unescape($form{dir})."<p>\n";
#
#                    my $okay = Win32::Process::Create(my $ProcessObj,
#                                    uri_unescape($form{process}),
#                                    uri_unescape($form{arguments}),
#                                    0,
#                                    NORMAL_PRIORITY_CLASS,
#                                    uri_unescape($form{dir}));
#                    if ($okay)
#                    {
#                        $content .= "Process $form{process} launched<p>\n".
#                                    "In dir: $form{dir}<p>\n".
#                                    "With arguments: $form{arguments}<p>\n";
#                    }
#                    else
#                    {
#                        $content .= "Launch failed for $form{process}: ".
#                                   Win32::FormatMessage(Win32::GetLastError());
#                    }
#                }
#                else
#                {
#                    $content .= "Can't launch: No process requested<p>\n";
#                }
#
#                sendContent($connection, $content);
#            } 
#############################################################################
#            elsif ($request->method eq 'GET' 
#                and $request->url->path eq "/cmd") 
#            {
#
#                $content .= "<h1>Executing $form{line}</h1>\n";
#
#                $content .= end_html();
#
#                
#                if (exists $form{line})
#                {
#                    if (!exists $form{dir})
#                    {
#                        $form{dir} = ".";
#                    }
#                    $content .= "<pre>\n";
#
#                    $content .= uri_escape(join("\n", qx/pushd $form{dir} && $form{line}/));
#                    $content .= "</pre>\n";
#                        
#                }
#                else
#                {
#                    $content .= "No command requested<p>\n";
#                }
#
#                sendContent($connection, $content);
#            } 
#############################################################################
#            elsif ($request->method eq 'GET' 
#                and $request->url->path eq "/version") 
#            {
#
#                $content .= "<h1>".
#                            "CSA Client Version $VERSION".
#                            "</h1>";
#                sendContent($connection, $content);
#            }
#
###############################################################################
#            # put files to client from FTP server
#            elsif ($request->method eq 'GET' 
#                and $request->url->path eq "/putfiles") 
#            {
#
#                $content .= "<h1>Receiving files</h1>\n";
#
#                $content .= end_html();
#
#                
#                if (!exists $form{ftpserver})
#                {
#
#                    $content .= "<h1>No ftp server specified</h1>\n";
#                }
#                elsif (!exists $form{sourcepath})
#                {
#
#                    $content .= "<h1>No FTP source file/path specified</h1>\n";
#                }
#                elsif (!exists $form{targetpath})
#                {
#
#                    $content .= "<h1>No client target path specified</h1>\n";
#                }
#                else
#                {
#                    $form{ftpserver} =~ m{(^[^:]*):([^@]*)@(.*)};
#                    my ($login, $password, $server) = ($1, $2, $3);
#                    if (!$login || !$password || !$server)
#                    {
#                        $content .= 
#                            "<h1>login:password\@server required</h1>\n";
#                    }
#
#                    my  $ftp = Net::FTP->new("$server", Debug => 0);
#                    $ftp->login("$login","$password");
#
#                    $content = ftpFetch($ftp, $form{sourcepath}, 
#                                        $form{targetpath}, $content);
#
#                    $ftp->quit();
#                        
#                }
#
#                sendContent($connection, $content);
#            } 
#################################################################################            
#            else 
#            {
#                $connection->send_error(RC_FORBIDDEN)
#            }
#      }
#      $connection->close;
#      undef($connection);
#    }
#}
#
##print "huh?\n";
#
#
#sub sendContent
#{
#    my ($connection, $content) = @_;
#    my $response = HTTP::Response->new(200);
#    $response->header("Content-type" => 'text/html',
#                      "Expires" => 'now');
#    $response->content($content);
#    $connection->send_response($response);
#}
#
#
## recursively fetch $source to $target using $ftp session
#sub ftpFetch
#{
#    my ($ftp, $source, $target, $content) = @_;
#
#    for (parse_dir($ftp->dir($source)))
#    {
#        my ($name, $type, $size, $mtime, $mode) = @$_;
#
#        if ($type eq 'd')
#        {
#            mkdir ("$target/$name");
#            $content .= "source dir: $source/$name ".
#                        "new target dir: $target/$name<br>\n";
#            $content = ftpFetch($ftp, "$source/$name", 
#                                "$target/$name", $content);
#        }
#        elsif($type eq 'f')
#        {
#            $content .= "source file: $source/$name ".
#                        "new target file: $target/$name<br>\n";
#            $ftp->get("$source/$name", "$target/$name");
#        }
#    }
#
#    return $content;
#}
