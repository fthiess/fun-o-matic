#!/usr/bin/perl -w

# $Header$

# FomSaverServer.cgi: Server side of FomSaver game state saver, a component of
# the Fun-o-Matic Cafe Management System.  Info at fun-o-matic.org

# Copyright (c) 2004-2005 Cyberscape Enterprises, Inc.
# SPDX-License-Identifier: MIT
#
# Released under the MIT License; see the LICENSE file at the top of the
# Fun-o-Matic repository.
#
# Contributor(s):
#   Gregory Bloom (Gregory.Bloom@gmail.com)
#   Forrest Thiessen (thiessen@cyberscapearena.com)


use strict;
use SOAP::Transport::HTTP;

SOAP::Transport::HTTP::CGI   
    -> dispatch_to('FomSaverServer')     
    -> handle;

### DEBUG ###
#use Data::Dumper;
#print Dumper(FomSaverServer::getCurrentConfig("zzz", "woody"));




use FomSaverConfig;


package FomSaverServer;

our ($configHash, $game);


#######################################################################
# SOAP target method to return manifest and current file status for each
# target in the manifest
#######################################################################
sub getCurrentConfig {
    my ($progname, $user) = @_;

    $configHash = new FomSaverConfig($user);

    my $ftpRoot = $configHash->{'ftp root'}.'/'.$user;
    my $serverRoot = $configHash->{'server root'}.'/'.$user;

    # populate directory tree hash for all dirs and files in manifest
    # for each game we support
    foreach $game (sort keys %{$configHash->{games}})
    {
        $configHash->{'games'}->{$game}->{'server dir tree'} = {};

        foreach my $clientTarget 
            (sort keys %{$configHash->{'games'}->{$game}->{'manifest'}})
        {
            my $serverTarget = FomSaverUtil::mapClientToServer("$serverRoot/$game", 
                                                 $clientTarget);

            if (-d $serverTarget)
            {
                $configHash->{'games'}->{$game}->{'server dir tree'}->
                    {$serverTarget}->{'subdir'} = 
                        FomSaverUtil::getTree($serverTarget);
            }
            elsif (-f $serverTarget)
            {
                $configHash->{'games'}->{$game}->{'server dir tree'}->
                    {$serverTarget} = FomSaverUtil::getTree($serverTarget);
            }
        }
    }

    return SOAP::Data ->name('config')->value($configHash);
}


#######################################################################
# This package contains private subroutines used by FomSaver; they
# have to be in a separate package so that they aren't exposed as
# externally SOAP-callable methods
#######################################################################

package FomSaverUtil;


#######################################################################
# Subroutine to convert a Windows path to a UNIX path for this user's
# save game space
#######################################################################
sub mapClientToServer {
    my ($serverRoot, $clientTarget) = @_;

    $clientTarget =~ s/^C://;
    $clientTarget =~ s/\\/\//g;

    return "$serverRoot$clientTarget";
}


#######################################################################
# Subroutine to return multi-level hash for all valid files and
# subdirs contained under that path, for passed file or directory path
#######################################################################
sub getTree {
    my $target = shift;

    my %dirHash;

    # if we're doing a directory, create hash for all entries in the dir
    # and recurse on any subdirs found
    if (-d $target) {
        opendir(DIRHANDLE, $target);
        foreach my $entity (readdir(DIRHANDLE)) {
            next if ($entity eq '.' || $entity eq '..');

            my %statHash;

            @statHash{('dev','ino','mode','nlink',
                       'uid','gid','rdev','size',
                       'atime','mtime','ctime',
                       'blksize','blocks')} = (stat("$target/$entity"));

            $dirHash{$target.'/'.$entity} = \%statHash;

            if (-d $target.'/'.$entity) {
                $dirHash{$target.'/'.$entity}->{'subdir'} = 
                    getTree($target.'/'.$entity);
            }
        }
    }

    # if we're doing a file, just store the stat
    elsif (-f $target) {
        my %statHash;
        @statHash{('dev','ino','mode','nlink',
                   'uid','gid','rdev','size',
                   'atime','mtime','ctime',
                   'blksize','blocks')} = (stat($target));
        $dirHash{$target} = \%statHash;
    }

    return \%dirHash;
}
