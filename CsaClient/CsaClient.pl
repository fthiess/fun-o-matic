#!perl -w

# CSA Client Version
our $VERSION = 1.36;


use strict;
use File::Listing;
use Net::FTP;
use Fcntl qw(:seek);
use Data::Dumper;
use Win32::Service;
use HTTP::Daemon;
use HTTP::Status;  
use URI::Escape;
use CGI qw/:standard/;
use CGI::URI2param qw(uri2param);
use Win32;    
use Win32::Process;
use Win32::Process::Info;
use Win32::Sound;
use Win32::OLE;
use Win32API::Registry 0.21 qw( :ALL );
use Win32::TieRegistry 0.20 qw(
        TiedRef $Registry
        Delimiter /  ArrayValues 1  SplitMultis 1  AllowLoad 1
        REG_SZ REG_EXPAND_SZ REG_DWORD REG_BINARY REG_MULTI_SZ
        KEY_READ KEY_WRITE KEY_ALL_ACCESS
    );


package PerlSvc;

our $serviceState = {};
our $stateService = [];

our %Config;

my $httpd;

sub init
{
    $httpd = HTTP::Daemon->new(LocalPort => 8012) || die;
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
    $Config{ServiceName} = 'CSAClient';
    $Config{DisplayName} = "CSA Client Service $VERSION";
    $Config{Interactive} = 'TRUE';
#    $Config{UserName} = 'Cyber-01\\Manager';
#    $Config{Password} = 'CHANGE_ME';
}

sub Remove 
{
    $Config{ServiceName} = 'CSAClient';
}

sub Help 
{
    print <<EOF;
\nThis service maintains a simple HTTP server that accepts requests for
getting and setting registry values and for providing current process lists.
\n\n
EOF

}


package main;



sub doCSA
{
    while (PerlSvc::ContinueRun() && (my $connection = $httpd->accept)) 
    {
        my $content;

        while (PerlSvc::ContinueRun() && (my $request = $connection->get_request))
        {
            my %form = $request->uri->query_form();

            if ($request->method eq 'GET' 
                and $request->url->path eq "/ps") 
            {

                my $pi = Win32::Process::Info->new();

                my @info = $pi->GetProcInfo ();

                my $content = start_html("Process Status");
                $content .= "<table border=0><tr><td>PID</TD><TD>Process</TD>".
                            "<TD>User Seconds</TD></TR>\n";
                foreach my $proc (@info)
                {
                    if (defined $proc->{ExecutablePath})
                    {
                        $content .= "<tr><td>".$proc->{Handle}."</td>".
                               "<td>".$proc->{ExecutablePath}."</td>".
                               "<td>".$proc->{UserModeTime}."</td></tr>\n";
                    }
                }
                $content .= "</table>\n";

                $content .= end_html();

                sendContent($connection, $content);
                
            } 
            elsif ($request->method eq 'GET' 
                and $request->url->path eq "/kill") 
            {

                my $content = start_html("Kill Processes");
                foreach my $proc (split(' ', $form{proclist}))
                {
                    my $dead = kill(9, $proc);
                    if ($dead)
                    {
                        $content .= "Kill signal 9 sent to process $proc<br>\n";
                    }
                    else
                    {
                        $content .= "Failed to kill process $proc, ".
                                    "Err: $^E<br>\n";
                    }
                }
                $content .= end_html();

                sendContent($connection, $content);
            } 
            elsif ($request->method eq 'GET' 
                and $request->url->path eq "/volume") 
            {

                my $content = start_html("Volume");


                if (exists $form{level})
                {
                    my $newVol = 0+$form{level};

                    if ($newVol < 0)
                    {
                        $newVol = 0;
                    }
                    elsif ($newVol > 255)
                    {
                        $newVol = 255;
                    }

                    $content .= "<h2>Setting volume ".sprintf("%3s ", $newVol).
                                "</h2>\n";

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


                $content .= sprintf("<h1>Volume L: %2d R: %2d </h1>\n",
                            $left, $right);

                $content .= end_html();

                sendContent($connection, $content);
                
            } 

            elsif ($request->method eq 'GET' 
                and $request->url->path eq "/say") 
            {
                my $content = start_html("Say Message");

                if (exists $form{message})
                {
                    my $voice = Win32::OLE->new('SAPI.SpVoice');
                    $voice->Speak($form{message});
                }
                $content .= "Said: ".$form{message}."<br>";
            }

            elsif ($request->method eq 'GET' 
                and $request->url->path eq "/play") 
            {

                my $content = start_html("Play Sound");

                if (exists $form{whichsound})
                {
                    my $soundFile = "C:/Program Files/CSA Client/Sounds/".
                                    $form{whichsound};

                    if (! -f $soundFile)
                    {
                        $content .= "Soundfile $soundFile not found!<br>\n";
                    }
                    else
                    {
                        $content .= "<h2>Playing $soundFile</h2>\n";

                        if (not defined Win32::Sound::Play($soundFile, 
                                                           SND_ASYNC))
                        {
                            $content .= "Can't play $soundFile!<br>\n";
                        }
                        else
                        {
                            $content .= "<h2>$soundFile played</h2>\n";
                        }
                    }
                }

                $content .= "<h2>Available Sounds:</h2><ol>\n";
                opendir(SOUNDS, "C:/Program Files/CSA Client/Sounds");
                my @sounds = grep (/\.wav/, readdir(SOUNDS));
                foreach my $sound (@sounds)
                {
                    $content .= "<li>$sound<br>\n";
                }

                $content .= end_html();

                sendContent($connection, $content);
                
            } 
            elsif ($request->method eq 'GET' 
                and $request->url->path eq "/reboot") 
            {

                $content .= "<h1>".
                            ($form{reboot} ? "Rebooting" : "Shutting Down").
                            "</h1>";


                my $okay = AllowPriv("SeShutdownPrivilege", 1);
                if ($okay)
                {
                    $content .= "Set SeShutdownPrivilege successful<p>\n";
                }
                else
                {
                    $content .= "Unable to set SeShutdownPrivilege<p>\n";
                }


                my $localMachine = "";
                my $downType = ($form{reboot} ? "reboot " : "shutdown ");
                $form{delay} = 0 unless $form{delay};
                $form{force} = 0 unless $form{force};
                $form{message} = "System $downType in $form{delay} seconds" 
                                     unless $form{message};
                
                $okay = InitiateSystemShutdown($localMachine,  
                                               $form{message}, 
                                               $form{delay},
                                               $form{force}, 
                                               $form{reboot} );

                if ($okay)
                {
                    $content .= "System $downType successfully initiated<p>\n";
                }
                else
                {
                    $content .= "System $downType failed: $^E<p>\n";
                }
                

                $content .= end_html();
                sendContent($connection, $content);
                
            } 

            elsif ($request->method eq 'GET' 
                and $request->url->path eq "/launch") 
            {

                $content .= "<h1>Launching</h1>\n";

                $content .= end_html();

                
                if (exists $form{process})
                {

                    if (!exists $form{dir})
                    {
                        $form{dir} = ".";
                    }
                        
$content .= "Launching ".uri_unescape($form{process})." ".uri_unescape($form{arguments})." in dir ".uri_unescape($form{dir})."<p>\n";

                    my $okay = Win32::Process::Create(my $ProcessObj,
                                    uri_unescape($form{process}),
                                    uri_unescape($form{arguments}),
                                    0,
                                    NORMAL_PRIORITY_CLASS,
                                    uri_unescape($form{dir}));
                    if ($okay)
                    {
                        $content .= "Process $form{process} launched<p>\n".
                                    "In dir: $form{dir}<p>\n".
                                    "With arguments: $form{arguments}<p>\n";
                    }
                    else
                    {
                        $content .= "Launch failed for $form{process}: ".
                                   Win32::FormatMessage(Win32::GetLastError());
                    }
                }
                else
                {
                    $content .= "Can't launch: No process requested<p>\n";
                }

                sendContent($connection, $content);
            } 

            elsif ($request->method eq 'GET' 
                and $request->url->path eq "/cmd") 
            {

                $content .= "<h1>Executing $form{line}</h1>\n";

                $content .= end_html();

                
                if (exists $form{line})
                {
                    if (!exists $form{dir})
                    {
                        $form{dir} = ".";
                    }
                    $content .= "<pre>\n";

                    $content .= uri_escape(join("\n", qx/pushd $form{dir} && $form{line}/));
                    $content .= "</pre>\n";
                        
                }
                else
                {
                    $content .= "No command requested<p>\n";
                }

                sendContent($connection, $content);
            } 

            elsif ($request->method eq 'GET' 
                and $request->url->path eq "/version") 
            {

                $content .= "<h1>".
                            "CSA Client Version $VERSION".
                            "</h1>";
                sendContent($connection, $content);
            }


            # put files to client from FTP server
            elsif ($request->method eq 'GET' 
                and $request->url->path eq "/putfiles") 
            {

                $content .= "<h1>Receiving files</h1>\n";

                $content .= end_html();

                
                if (!exists $form{ftpserver})
                {

                    $content .= "<h1>No ftp server specified</h1>\n";
                }
                elsif (!exists $form{sourcepath})
                {

                    $content .= "<h1>No FTP source file/path specified</h1>\n";
                }
                elsif (!exists $form{targetpath})
                {

                    $content .= "<h1>No client target path specified</h1>\n";
                }
                else
                {
                    $form{ftpserver} =~ m{(^[^:]*):([^@]*)@(.*)};
                    my ($login, $password, $server) = ($1, $2, $3);
                    if (!$login || !$password || !$server)
                    {
                        $content .= 
                            "<h1>login:password\@server required</h1>\n";
                    }

                    my  $ftp = Net::FTP->new("$server", Debug => 0);
                    $ftp->login("$login","$password");

                    $content = ftpFetch($ftp, $form{sourcepath}, 
                                        $form{targetpath}, $content);

                    $ftp->quit();
                        
                }

                sendContent($connection, $content);
            } 
            
            else 
            {
                $connection->send_error(RC_FORBIDDEN)
            }
      }
      $connection->close;
      undef($connection);
    }
}

#print "huh?\n";


sub sendContent
{
    my ($connection, $content) = @_;
    my $response = HTTP::Response->new(200);
    $response->header("Content-type" => 'text/html',
                      "Expires" => 'now');
    $response->content($content);
    $connection->send_response($response);
}


# recursively fetch $source to $target using $ftp session
sub ftpFetch
{
    my ($ftp, $source, $target, $content) = @_;

    for (parse_dir($ftp->dir($source)))
    {
        my ($name, $type, $size, $mtime, $mode) = @$_;

        if ($type eq 'd')
        {
            mkdir ("$target/$name");
            $content .= "source dir: $source/$name ".
                        "new target dir: $target/$name<br>\n";
            $content = ftpFetch($ftp, "$source/$name", 
                                "$target/$name", $content);
        }
        elsif($type eq 'f')
        {
            $content .= "source file: $source/$name ".
                        "new target file: $target/$name<br>\n";
            $ftp->get("$source/$name", "$target/$name");
        }
    }

    return $content;
}
