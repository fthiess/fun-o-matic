#!/usr/local/ActivePerl-5.8/bin/perl -w
# $Header$

# Perl module to provide an object-oriented API to access CsaAgents (CsaAgent.pl)
# running on remote PCs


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
# The Original Code is CsaAgent.
#
# The Initial Developer of the Original Code is
# Cyberscape Enterprises, Inc.
# Portions created by the Initial Developer are Copyright (C) 2003-2004
# the Initial Developer. All Rights Reserved.
#
# Contributor(s):
#   Forrest Thiessen (thiessen@cyberscapearena.com)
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


# This API module doesn't do much argument checking: if you supply the wrong arguments
# you can expect to get errors back from the CsaAgent instance receiving your commands,
# rather than from the API.

# In general, parameters that are optional for CsaAgent (e.g. the directory
# parameter for cmd) should be specified in API calls as nulls when not needed,
# otherwise SOAP::Lite might complain: this API tries to send all parameters for
# each method, and SOAP::Lite is sometimes ungraceful about sending parameters
# with undef values.

use strict;

package CsaAgent;

use SOAP::Lite;
use Socket;
use Sys::Hostname;

#$ENV{HTTP_proxy} = "http://localhost:5049/";   # Un-comment if debugging with SOAPscope

#######################################################################
# Construct a new CsaAgent object
sub new {
    my $class    = shift;
  
    my $targetIP = shift;
    my $csaPort  = shift;
    my $password = shift;

    $targetIP = inet_ntoa( scalar gethostbyname($targetIP) ) if not ($targetIP =~ /\d+\.\d+\.\d+\.\d+/);
  
    my $myIP = inet_ntoa( scalar gethostbyname( hostname() ) );
  
    my $soapObj = SOAP::Lite
        -> uri('http://cyberscapearena.com/CsaAgent')
        -> proxy("http://$targetIP:$csaPort",
                 options => {compress_threshold => 5000}
                 );
  
    my $self = bless {soapObj  => $soapObj,
                      password => $password,
                      myIP     => $myIP,
                      targetIP => $targetIP,
                      }, $class;
  
    return $self;
}

#######################################################################
# Set parameters used by ftpPut and ftpGet
sub ftp {
    my $self = shift;
    
    $self->{ftpServer}   = $_[0];
    $self->{ftpLogin}    = $_[1];
    $self->{ftpPassword} = $_[2];

    return $self;
}


#######################################################################
#######################################################################
# API methods that invoke methods of remote CsaAgent instances
#######################################################################
sub version {
    my $self = shift;
    
    my $soapObj = $self->{soapObj};

    my $response = $soapObj->version( Utilities::authentication($self) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, $response->method->{csaVersion}) : 1;
}

#######################################################################
sub authCheck {
    my $self = shift;

    my $soapObj = $self->{soapObj};

    my $response = $soapObj->authCheck( Utilities::authentication($self) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, @{$response->method}
                                {qw(epochTime deltaTime authWindow agentIP peerIP)}) : 1;
}

#######################################################################
sub ps {
    my $self = shift;

    my $soapObj = $self->{soapObj};

    my $response = $soapObj->ps( Utilities::authentication($self) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    my $arghash = $response->method;
    return wantarray ? (1, $arghash->{procId},
                           $arghash->{name},
                           $arghash->{userTime},
                           $arghash->{memory},
                           $arghash->{path}) : 1;
}

#######################################################################
sub reportAll {
    my $self = shift;

    my $soapObj = $self->{soapObj};

    my $response = $soapObj->reportAll( Utilities::authentication($self) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    my $arghash = $response->method;
    return wantarray ? (1, $arghash->{procId},
                           $arghash->{name},
                           $arghash->{userTime},
                           $arghash->{memory},
                           $arghash->{path},
                           
                           $arghash->{left},
                           $arghash->{right},
                           
                           $arghash->{idleTime},
                           $arghash->{sinceStart},
                           ) : 1;
}

#######################################################################
sub killPID {
    my $self = shift;

    my $soapObj = $self->{soapObj};

    my $response = $soapObj->killPID( Utilities::authentication($self),
                                   SOAP::Data->name(pidList => \@_) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, '') : 1;
}

#######################################################################
sub killName {
    my $self = shift;

    my $soapObj = $self->{soapObj};

    my $response = $soapObj->kill( Utilities::authentication($self),
                                   SOAP::Data->type('string')->name(procName => $_[0]) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, '') : 1;
}

#######################################################################
sub idle {
    my $self = shift;
    
    my $soapObj = $self->{soapObj};
  
    my $response = $soapObj->idle( Utilities::authentication($self) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, $response->method->{idleTime}, $response->method->{sinceStart}) : 1;
}

#######################################################################
sub volume {
    my $self = shift;
    
    my $soapObj = $self->{soapObj};
  
    my $response = $soapObj->volume( Utilities::authentication($self),
                                     SOAP::Data->type('int')->name(newVolume => $_[0]) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, $response->method->{left}, $response->method->{right}) : 1;
}

#######################################################################
sub play {
    my $self = shift;

    my $soapObj = $self->{soapObj};

    my $response = $soapObj->play( Utilities::authentication($self),
                                   SOAP::Data->type('string')->name(soundFile => $_[0]) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, $response->method->{soundList}) : 1;
}

#######################################################################
sub say {
    my $self = shift;

    my $soapObj = $self->{soapObj};

    my $response = $soapObj->say( Utilities::authentication($self),
                                  SOAP::Data->type('string')->name(message => $_[0]) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, '') : 1;
}

#######################################################################
sub beep {
    my $self = shift;

    my $soapObj = $self->{soapObj};

    my $response = $soapObj->beep( Utilities::authentication($self),
                                   SOAP::Data->type('int')->name(frequency => $_[0]),
                                   SOAP::Data->type('int')->name(duration  => $_[1]),
                                   SOAP::Data->type('int')->name(repeat    => $_[2]) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, '') : 1;
}

#######################################################################
sub cmd {
    my $self = shift;

    my $soapObj = $self->{soapObj};

    my $response = $soapObj->cmd(
                        Utilities::authentication($self),
                        SOAP::Data->type('string')->name(command   => $_[0]),
                        SOAP::Data->type('string')->name(directory => $_[1])
                                   );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, $response->method->{resultText}) : 1;
}

#######################################################################
sub launch {
    my $self = shift;

    my $soapObj = $self->{soapObj};

    my $response = $soapObj->launch(
                        Utilities::authentication($self),
                        SOAP::Data->type('string')->name(application => $_[0]),
                        SOAP::Data->type('string')->name(arguments   => $_[1]),
                        SOAP::Data->type('string')->name(directory   => $_[2])
                                   );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, '') : 1;
}

#######################################################################
sub shutdown {
    my $self = shift;
    
    my $soapObj = $self->{soapObj};
  
    my $response = $soapObj->shutdown( Utilities::authentication($self),
                                       SOAP::Data->type('int')->name(action => 0) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, '') : 1;
}

#######################################################################
sub reboot {
    my $self = shift;
    
    my $soapObj = $self->{soapObj};
  
    my $response = $soapObj->shutdown( Utilities::authentication($self),
                                       SOAP::Data->type('int')->name(action => 1) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, '') : 1;
}

#######################################################################
sub blockInput {
    my $self = shift;
    
    my $soapObj = $self->{soapObj};
  
    my $response = $soapObj->blockInput( Utilities::authentication($self),
                                         SOAP::Data->type('int')->name(action => 1) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, '') : 1;
}

#######################################################################
sub unBlockInput {
    my $self = shift;
    
    my $soapObj = $self->{soapObj};
  
    my $response = $soapObj->blockInput( Utilities::authentication($self),
                                         SOAP::Data->type('int')->name(action => 0) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, '') : 1;
}

#######################################################################
sub drives {
    my $self = shift;

    my $soapObj = $self->{soapObj};

    my $response = $soapObj->drives( Utilities::authentication($self) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    my $arghash = $response->method;
    return wantarray ? (1, $arghash->{root},
                           $arghash->{name},
                           $arghash->{serialNumber},
                           $arghash->{fsType},
                           $arghash->{driveType},
                           ) : 1;
}

#######################################################################
sub putFiles {
    my $self = shift;

    my $soapObj = $self->{soapObj};

    my $response = $soapObj->putFiles( Utilities::authentication($self),
                                       SOAP::Data->type('string')->name(server   => $self->{ftpServer}),
                                       SOAP::Data->type('string')->name(login    => $self->{ftpLogin}),
                                       SOAP::Data->type('string')->name(password => $self->{ftpPassword}),
                                       SOAP::Data->type('string')->name(srcPath  => $_[0]),
                                       SOAP::Data->type('string')->name(tgtPath  => $_[1]) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, $response->method->{resultText}) : 1;
}

#######################################################################
sub getFiles {
    my $self = shift;

    my $soapObj = $self->{soapObj};

    my $response = $soapObj->getFiles( Utilities::authentication($self),
                                       SOAP::Data->type('string')->name(server   => $self->{ftpServer}),
                                       SOAP::Data->type('string')->name(login    => $self->{ftpLogin}),
                                       SOAP::Data->type('string')->name(password => $self->{ftpPassword}),
                                       SOAP::Data->type('string')->name(srcPath  => $_[0]),
                                       SOAP::Data->type('string')->name(tgtPath  => $_[1]) );

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, $response->method->{resultText}) : 1;
}

#######################################################################
sub config {
    my $self = shift;

    my $soapObj = $self->{soapObj};
    
    my $response;
    
    if (@_ == 0) {
        $response = $soapObj->config( Utilities::authentication($self) );
    }
    elsif (@_ == 1) {
        $response = $soapObj->config( Utilities::authentication($self),
                                      SOAP::Data->name(parameters => $_[0]) );
    }
    else {
        $response = $soapObj->config( Utilities::authentication($self),
                                      SOAP::Data->name(parameters => $_[0]),
                                      SOAP::Data->name(values     => $_[1]) );
    }

    if ($response->fault) {
        return wantarray ? (0, $response->faultstring) : 0;
        }
    return wantarray ? (1, $response->method->{parameters}, $response->method->{values}) : 1;

}


1;


#######################################################################
# Internal utility functions not accessible from outside
#######################################################################
package Utilities;

use SOAP::Lite;
use Digest::SHA1 qw( sha1_base64 );
use Time::HiRes qw( time );

#######################################################################
# Returns a SOAP::Header object containing authentication information
sub authentication {
    my $self = shift;
    
    my $password = $self->{password};
    my $myIP     = $self->{myIP};
    my $targetIP = $self->{targetIP};
    
    return if $password eq '';
    my $timeStamp = time;
    my $authToken = sha1_base64($password, $timeStamp, $targetIP, $myIP).'=';
    return SOAP::Header->name(timeStamp => $timeStamp),
           SOAP::Header->name(authToken => $authToken);
}
#######################################################################
