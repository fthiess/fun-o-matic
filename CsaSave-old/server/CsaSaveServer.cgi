#!/usr/bin/perl -w

# $Header$

# CsaSaveServer.cgi: Server side of CsaSave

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

use SOAP::Transport::HTTP;
use CsaSaveConfig;


SOAP::Transport::HTTP::CGI   
    -> dispatch_to('CsaSaveServer')     
    -> handle;

# Debugging: Comment-out above SOAP::Transport statement, uncomment the following:
# use Data::Dumper;
# print Dumper(CsaSaveServer::getCurrentConfig("zzz", "woody"));
# exit;


package CsaSaveServer;

our ($configHash, $game);


#######################################################################
# SOAP target method to return manifest and current file status for each
# target in the manifest.
#
# The returned data is essentially a glorified "ls -lR" for the user's
# directory on the server.
# What's the point of the $progname parameter? Doesn't appear to be used!
#######################################################################
sub getCurrentConfig {
    my ($progname, $user) = @_;

    $configHash = new CsaSaveConfig($user);

    my $serverRoot = $configHash->{'server root'}.'/'.$user;

    # Populate directory tree hash for all dirs and files in manifest
    # for each game we support
    foreach $game (sort keys %{$configHash->{games}})
    {
        $configHash->{'games'}->{$game}->{'server dir tree'} = {};

        foreach my $clientTarget 
            (sort keys %{$configHash->{'games'}->{$game}->{'manifest'}})
        {
            my $serverTarget = CsaSaveUtil::mapClientToServer("$serverRoot/$game", 
                                                 $clientTarget);

            if (-d $serverTarget)
            {
                $configHash->{'games'}
                           ->{$game}
                           ->{'server dir tree'}
                           ->{$serverTarget}
                           ->{'subdir'} = 
                        CsaSaveUtil::getTree($serverTarget);
            }
            elsif (-f $serverTarget)
            {
                $configHash->{'games'}
                           ->{$game}
                           ->{'server dir tree'}
                           ->{$serverTarget} =
                        CsaSaveUtil::getTree($serverTarget);
            }
        }
    }

    return SOAP::Data ->name('config')->value($configHash);
}


#######################################################################
# This package contains private subroutines used by CsaSave; they
# have to be in a separate package so that they aren't exposed as
# externally SOAP-callable methods
#######################################################################

package CsaSaveUtil;


#######################################################################
# Subroutine to convert a Windows path to a UNIX path for this user's
# save game space
#######################################################################
sub mapClientToServer {
    my ($serverRoot, $clientTarget) = @_;

    $clientTarget =~ s/^C://;
    $clientTarget =~ s/\\/\//g;

    return $serverRoot.$clientTarget;
}


#######################################################################
# Subroutine to return multi-level hash for all valid files and
# subdirs contained under that path, for passed file or directory path
#######################################################################
sub getTree {
    my $target = shift;

    my %dirHash;

    # If we're doing a directory, create hash for all entries in the dir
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

    # If we're doing a file, just store the stat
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
