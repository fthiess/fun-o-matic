#!/usr/bin/perl -w
use strict;

use Win32::API;

Win32::API->Import("user32", "LONG Beep (LONG freq, LONG duration)")
    or die "Failed to import beep";
    
Beep($ARGV[0],$ARGV[1]);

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

