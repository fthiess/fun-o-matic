#!/usr/bin/perl -w
use strict;

use Net::Syslog;

# Default parameters are set up by "new" call, may be overridden
# in "send" call.
# Parameters: Name, Facility, Priority, SyslogPort, SyslogHost

#Valid Facilities are: kern, user, mail, daemon, auth, syslog, lpr,
#   news, uucp, cron, authpriv, ftp, local0, local1, local2,
#   local3, local4, local5, local6
#
#Valid Priorities are: emerg, alert, crit, err, warning,
#   notice, info, debug

my $syslog = new Net::Syslog(SyslogHost => "louie.cyberscapearena.net",
                             Name       => "CsaAgent",
                             Facility   => 'authpriv',
                             Priority   => 'debug');

$syslog->send('This is a test log message',Priority=>'info');
