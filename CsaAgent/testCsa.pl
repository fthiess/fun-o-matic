#!/usr/local/ActivePerl-5.8/bin/perl -w
# $Header$

# This program is used to exercise functions in CsaAgent
# FJT 13 Jan 2004


use SOAP::Lite;
use Digest::SHA1 qw( sha1_base64 );
use Socket;
use Sys::Hostname;
use Time::HiRes qw( time );


#$ENV{HTTP_proxy} = "http://localhost:5049/";   # SOAPscope proxy; un-comment if using SOAPscope

my $password = 'CHANGE_ME';  # Default authentication password
my $csaPort  = 8013;                   # Default port csaAgent listens on

$myIP = inet_ntoa( scalar gethostbyname( hostname() ) );

my $targetIP = shift;
my $command  = $ARGV[0];

$targetIP = inet_ntoa( scalar gethostbyname($targetIP) ) if not ($targetIP =~ /\d+\.\d+\.\d+\.\d+/);

my $response;


my $soap = SOAP::Lite
    -> uri('http://cyberscapearena.com/CsaAgent')
    -> proxy("http://$targetIP:$csaPort",
             options => {compress_threshold => 5000}
             );


# Test ps function, which returns three arrays
if ($command eq 'ps') {
    print "*** Starting test of $command\n";
    
    $response = $soap->ps(&authentication);
    
    if ($response->fault) {
        print "$command failed: ", $response->faultstring, "\n";
    }

    my $arghash = $response->method;
    my @procId   = @{$arghash->{procId}};
    my @name     = @{$arghash->{name}};
    my @path     = @{$arghash->{path}};
    my @userTime = @{$arghash->{userTime}};
    my @memory   = @{$arghash->{memory}};

    print "Running Processes:\n",
        "PID   Name                   User Mode Time  Memory   Path to Executable\n";
    my @indexSortedByPid = sort {$procId[$a] <=> $procId[$b]} (0..scalar(@procId)-1);
    foreach my $index (@indexSortedByPid) {
        printf "%4d  %-20s   %11.6f    %6dK   %s\n",
            $procId[$index],
            $name[$index],
            $userTime[$index],
            int($memory[$index]/1024),
            $path[$index];
    }
    
    print "*** Test of $command finished\n";
}

# Test reportAll function
elsif ($command eq 'reportAll') {
    print "*** Starting test of $command\n";
    
    $response = $soap->ps(&authentication);
    
    if ($response->fault) {
        print "$command failed: ", $response->faultstring, "\n";
    }

    my $arghash = $response->method;
    my @procId     = @{$arghash->{procId}};
    my @name       = @{$arghash->{name}};
    my @path       = @{$arghash->{path}};
    my @userTime   = @{$arghash->{userTime}};
    my @memory     = @{$arghash->{memory}};
    my $left       = $arghash->{left};
    my $right      = $arghash->{right};
    my $idleTime   = $arghash->{idleTime};
    my $sinceStart = $arghash->{sinceStart};


    print "Running Processes:\n",
        "PID   Name                   User Mode Time  Memory   Path to Executable\n";
    my @indexSortedByPid = sort {$procId[$a] <=> $procId[$b]} (0..scalar(@procId)-1);
    foreach my $index (@indexSortedByPid) {
        printf "%4d  %-20s   %11.6f    %6dK   %s\n",
            $procId[$index],
            $name[$index],
            $userTime[$index],
            int($memory[$index]/1024),
            $path[$index];
    }
    
    print "Volume levels = $left/$right\n";
    print "Idle Time = $idleTime seconds, Time since last boot = $sinceStart seconds\n";
    
    print "*** Test of $command finished\n";
}

# Test killPID function

elsif ($command eq 'killPID') {
    print "*** Starting test of $command\n";
    
    shift;
    my @pidList = @ARGV;
    
    $response = $soap->killPID(&authentication, SOAP::Data->name(pidList => \@pidList));
    
    if ($response->fault) {
        print "$command failed: ", $response->faultstring, "\n";
    }
    
    print "*** Test of $command finished\n";
}

# Test killPID function

elsif ($command eq 'killName') {
    print "*** Starting test of $command\n";
    
    $response = $soap->killName(&authentication,
                                SOAP::Data->name(procName => $ARGV[1]));
    
    if ($response->fault) {
        print "$command failed: ", $response->faultstring, "\n";
    }
    
    print "*** Test of $command finished\n";
}

# Test volume function

elsif ($command eq 'volume') {
    print "*** Starting test of $command\n";
    
    my $newVol = $ARGV[1];

    $response = $soap->volume(
                    &authentication,
                    SOAP::Data->type('int')->name(newVolume => $newVol));

    if ($response->fault) {
        print "$command failed: ", $response->faultstring, "\n";
    }
    else {
        my ($left, $right) = @{$response->method}{qw(left right)};
        print "Server responds left=$left, right=$right\n";
    }
    
    print "*** Test of $command finished\n";
}

# Test play function

elsif ($command eq 'play') {
    print "*** Starting test of $command\n";
    
    my $sound = $ARGV[1];
    
    $response = $soap->play(&authentication,
                            SOAP::Data->type('string')->name(soundFile => $sound));

    if ($response->fault) {
        print "$command failed: ", $response->faultstring, "\n";
    }
    else {
        my @soundList = @{@{$response->method}{soundList}};
        print "Available sounds:\n";
        foreach my $soundFile (@soundList) {
            print "   $soundFile\n";
        }
    }
    
    print "*** Test of $command finished\n";
}


# Test version function
elsif ($command eq 'version') {
    print "*** Starting test of $command\n";

    $response = $soap->version(&authentication);

    if ($response->fault) {
        print "$command failed: ", $response->faultstring, "\n";
    }
    else {
        print "Response: ", $response->method->{csaVersion}, "\n";
    }
    
    print "*** Test of $command finished\n";
}

# Test authCheck function
elsif ($command eq 'authCheck') {
    print "*** Starting test of $command\n";

    $response = $soap->authCheck(&authentication);

    if ($response->fault) {
        print "$command failed: ", $response->faultstring, "\n";
    }
    else {
        print "Response:\n";
        print "     Epoch Time:  ", $response->method->{epochTime},  "\n";
        print "     Delta Time:  ", $response->method->{deltaTime},  "\n";
        print "    Auth Window:  ", $response->method->{authWindow}, "\n";
        print "  CsaAgent's IP:  ", $response->method->{agentIP},    "\n";
        print "        Peer IP:  ", $response->method->{peerIP},     "\n";
    }
    
    print "*** Test of $command finished\n";
}

# Test cmd function
elsif ($command eq 'cmd') {
    print "*** Starting test of $command\n";
    
    $response = $soap->cmd(
                    &authentication,
                    SOAP::Data->type('string')->name(command   => $ARGV[1]),
                    SOAP::Data->type('string')->name(directory => $ARGV[2])
                    );
    
    if ($response->fault) {
        print "$command failed: ", $response->faultstring, "\n";
    }
    else {
        print "Output generated by command:\n";
        my $output = $response->method->{resultText};
        print $output;
    }
    
    print "*** Test of $command finished\n";
}


# Test say function
elsif ($command eq 'say') {
    print "*** Starting test of $command\n";
    
    $response = $soap->say(
                    &authentication,
                    SOAP::Data->type('string')->name(message => $ARGV[1])
                    );
    
    if ($response->fault) {
        print "$command failed: ", $response->faultstring, "\n";
    }
    
    print "*** Test of $command finished\n";
}


# Test launch function
elsif ($command eq 'launch') {
    print "*** Starting test of $command\n";
    
    $response = $soap->launch(
                        &authentication,
                        SOAP::Data->type('string')->name(application => $ARGV[1]),
                        SOAP::Data->type('string')->name(arguments   => $ARGV[2]),
                        SOAP::Data->type('string')->name(directory   => $ARGV[3])
    );
    
    if ($response->fault) {
        print "$command failed: ", $response->faultstring, "\n";
    }

    print "*** Test of $command finished\n";
}

# Test reboot function
elsif ($command eq 'reboot') {
    print "*** Starting test of $command\n";
    
    $response = $soap->shutdown(
                        &authentication,
                        SOAP::Data->type('int')->name(action => 1));
    
    if ($response->fault) {
        print "$command failed: ", $response->faultstring, "\n";
    }
    
    print "*** Test of $command finished\n";
}

# Test shutdown function
elsif ($command eq 'shutdown') {
    print "*** Starting test of $command\n";
    
    $response = $soap->shutdown(
                        &authentication,
                        SOAP::Data->type('int')->name(action => 0));
    
    if ($response->fault) {
        print "$command failed: ", $response->faultstring, "\n";
    }
    
    print "*** Test of $command finished\n";
}

# Test putFiles function
elsif ($command eq 'putFiles') {
    print "*** Starting test of $command\n";

    $response = $soap->putFiles(
                        &authentication,
                        SOAP::Data->type('string')->name(login    => 'csa'),
                        SOAP::Data->type('string')->name(password => 'CHANGE_ME'),
                        SOAP::Data->type('string')->name(server   => 'louie.cyberscapearena.net'),
                        SOAP::Data->type('string')->name(srcPath  => $ARGV[1]),
                        SOAP::Data->type('string')->name(tgtPath  => $ARGV[2])
    );
    
    if ($response->fault) {
        print "$command failed: ", $response->faultstring, "\n";
    }
    else {
        print "Output generated by command:\n";
        my $output = $response->method->{resultText};
        print $output;
    }

    print "*** Test of $command finished\n";
}

# Test getFiles function
elsif ($command eq 'getFiles') {
    print "*** Starting test of $command\n";

    $response = $soap->getFiles(
                        &authentication,
                        SOAP::Data->type('string')->name(login    => 'csa'),
                        SOAP::Data->type('string')->name(password => 'CHANGE_ME'),
                        SOAP::Data->type('string')->name(server   => 'louie.cyberscapearena.net'),
                        SOAP::Data->type('string')->name(srcPath  => $ARGV[1]),
                        SOAP::Data->type('string')->name(tgtPath  => $ARGV[2])
    );
    
    if ($response->fault) {
        print "$command failed: ", $response->faultstring, "\n";
    }
    else {
        print "Output generated by command:\n";
        my $output = $response->method->{resultText};
        print $output;
    }
        
    print "*** Test of $command finished\n";
}



# Test drives function
elsif ($command eq 'drives') {
    print "*** Starting test of $command\n";
    
    $response = $soap->drives(&authentication);
    
    if ($response->fault) {
        print "$command failed: ", $response->faultstring, "\n";
    }
    
    my $arghash = $response->method;
    my @root         = @{$arghash->{root}};
    my @name         = @{$arghash->{name}};
    my @serialNumber = @{$arghash->{serialNumber}};
    my @fsType       = @{$arghash->{fsType}};
    my @driveType    = @{$arghash->{driveType}};

    print "Drives:\n",
        "ROOT   NAME          SERIAL NUMBER  FILE SYS    TYPE\n";
    foreach my $index (0..scalar(@root)-1) {
        printf "%3s  %-15s %12d   %-8s  %s\n",
            $root[$index],$name[$index],$serialNumber[$index],$fsType[$index],$driveType[$index];
    }
    print "*** Test of $command finished\n";
}

# Test config function
elsif ($command eq 'config') {
    print "*** Starting test of $command\n";
    if (defined $ARGV[1]) {
        my @p = ($ARGV[1]);
    
        if (defined $ARGV[2]) {
            my @v = ($ARGV[2]);
            $response = $soap->config(
                            &authentication,
                            SOAP::Data->name(parameters => \@p),
                            SOAP::Data->name(values     => \@v));
            $password = $v[0] if $p[0] == "AuthPassword";
        }
        else {
            $response = $soap->config(
                            &authentication,
                            SOAP::Data->name(parameters => \@p));
        }
    }
    else {
        $response = $soap->config(&authentication);
    }
    
    if ($response->fault) {
        print "$command failed: ", $response->faultstring, "\n";
    }
    
    my $arghash = $response->method;
    my @parameters = @{$arghash->{parameters}};
    my @values     = @{$arghash->{values}};

    foreach my $index (0..scalar(@parameters)-1) {
        print "$parameters[$index] = $values[$index]\n";
    }
    print "*** Test of $command finished\n";
}

# Test beep function
elsif ($command eq 'beep') {
    print "*** Starting test of $command\n";
    
    $response = $soap->beep(
                    &authentication,
                    SOAP::Data->type('int')->name(frequency => $ARGV[1]),
                    SOAP::Data->type('int')->name(duration  => $ARGV[2]),
                    SOAP::Data->type('int')->name(repeat    => $ARGV[3]));
    
    if ($response->fault) {
        print "$command failed: ", $response->faultstring, "\n";
    }
    
    print "*** Test of $command finished\n";
}

# Test idle function
elsif ($command eq 'idle') {
    print "*** Starting test of $command\n";

    $response = $soap->idle(&authentication);

    if ($response->fault) {
        print "$command failed: ", $response->faultstring, "\n";
    }
    else {
        print "Seconds since last input event: ", $response->method->{idleTime}, "\n";
        print "Seconds since system start: ", $response->method->{sinceStart}, "\n";
    }
    
    print "*** Test of $command finished\n";
}

# Test blockInput function
elsif ($command eq 'blockInput') {
    print "*** Starting test of $command\n";

    $response = $soap->blockInput(
                    &authentication,
                    SOAP::Data->type('int')->name(action  => 1));

    print "Input successfully blocked, now sleeping for 10 seconds. . .\n";
    sleep 10;
    $response = $soap->blockInput(
            &authentication,
            SOAP::Data->type('int')->name(action  => 0));
    
    print "Input now restored (whew!)\n";

    print "*** Test of $command finished\n";
}

# Test msgBox function
elsif ($command eq 'msgBox') {
    print "*** Starting test of $command\n";

    $response = $soap->msgBox(
            &authentication,
            SOAP::Data->type('string')->name(message  => $ARGV[1]),
            SOAP::Data->type('int')->name(flags  => $ARGV[2]),
            SOAP::Data->type('string')->name(title  => $ARGV[3]));
    
    if ($response->fault) {
        print "$command failed: ", $response->faultstring, "\n";
    }
    
    print "Returned result is: ", $response->method->{result}, "\n";
    
    print "*** Test of $command finished\n";
}


# No more tests

else {
    print "Didn't recognize name of function to execute.\n";
}

exit;

#######################################################################
# Returns a SOAP::Header object containing authentication information
sub authentication {
    return if $password eq "";
    
    my $timeStamp = time;
    my $authToken = sha1_base64($password, $timeStamp, $targetIP, $myIP).'=';
    return SOAP::Header->name(timeStamp => $timeStamp),
           SOAP::Header->name(authToken => $authToken);
}
#######################################################################



