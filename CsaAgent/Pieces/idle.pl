#!/usr/bin/perl -w
use strict;

use Win32;
use Win32::API;

Win32::API::Struct->typedef('LASTINPUTINFO', qw(
                                UINT cbSize;
                                DWORD dwTime;
                            ));

Win32::API->Import('user32', 'BOOL GetLastInputInfo (LASTINPUTINFO plii)')
    or die "Failed to import GetLastInputInfo";

my $inputInfo = Win32::API::Struct->new('LASTINPUTINFO');

GetLastInputInfo($inputInfo);

print 

exit;

# BOOL GetLastInputInfo( PLASTINPUTINFO plii );
#
# Library: user32.lib
#
# plii is Pointer to a LASTINPUTINFO structure that
# receives the time of the last input event.
#
# typedef struct tagLASTINPUTINFO {
#     UINT cbSize;
#     DWORD dwTime;
# } LASTINPUTINFO, *PLASTINPUTINFO;
#
# cbSize: Must be set to sizeof(LASTINPUTINFO). 
# dwTime: Tick count when the last input event was received.


# DWORD GetTickCount(void);
# Returns milliseconds since system's last restart.
#
# Library: kernel32.lib

