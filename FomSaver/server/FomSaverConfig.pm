# $Header$

# FomSaverConfig.pm: Configuration for FomSaverServer.cgi, a component of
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


package FomSaverConfig;

sub new
{
    my $proto = shift;
    my $class = ref($proto) || $proto;

    ###########################################################################
    # The config hash controls what directory trees or individual files are
    # included or excluded from check-in and check-out
    #
    # Each element in the manifest will relate a target dir or file
    # on the client
    #
    # Elements having zero value are excluded, while non-zero valued items
    # are included in the backup
    #
    # NOTE: every instance of "PCUSER" in an entry will be replaced by
    # whatever user is currently logged into the client computer by the
    # client program, CsaSave.exe
    ###########################################################################


    my $config = {
        # Server root: location on server where CsaSave data is stored.
        # Note that because our FTP server chroots us to CsaSave's home
        # directory ("/var/CsaSave"), we set the server root to "/".
        "server root" => "/var/CsaSave",
        "ftp root" => ".",

        "games" => {
            "Battlefield 1942" => {
                "manifest" => {
                    "C:\\Program Files\\EA Games\\Battlefield 1942\\".
                        "Mods\\bf1942\\Settings" => 1,
                },
            },

            "Battlefield Vietnam" => {
                "manifest" => {
                    "C:\\Program Files\\EA Games\\Battlefield Vietnam\\".
                        "Mods\\BfVietnam\\Settings" => 1,
                },
            },

            "Battlefield 2" => {
                "manifest" => {
                    "C:\\Documents and Settings\\PCUSER\\My Documents\\".
                        "Battlefield 2\\Profiles" => 1,
                    "C:\\Program Files\\EA Games\\Battlefield 2\\".
                        "gp.info" => 1,
                    "C:\\Program Files\\EA Games\\Battlefield 2\\".
                        "mods\\bf2\\Settings\\Usersettings.con" => 1,
                },
            },

            "CNC Generals" => {
                "manifest" => {
                    # blocked item example
                    #"C:\\Documents and Settings\\PCUSER\\My Documents\\".
                    #     "Command and Conquer Generals Data\\MapPreviews" => 0,

                    "C:\\Documents and Settings\\PCUSER\\My Documents\\".
                         "Command and Conquer Generals Data" => 1,
                },
            },
            
            "CNC Generals Zero Hour" => {
                "manifest" => {
                    "C:\\Documents and Settings\\PCUSER\\My Documents\\".
                         "Command and Conquer Generals Zero Hour Data" => 1,
                },
            },

            "Doom3" => {
                "manifest" => {
                    "C:\\Program Files\\Doom 3\\base\\savegames" => 1,
                },
            },

            "Halo" => {
                "manifest" => {
                    "C:\\Documents and Settings\\PCUSER\\My Documents\\".
                        "My Games\\Halo" => 1,
                },
            },

            "Starcraft" => {
                "manifest" => {
                    "C:\\Program Files\\Starcraft\\characters" => 1,
                },
            },

            "Painkiller SP Demo 2" => {
                "manifest" => {
                    "C:\\Program Files\\DreamCatcher\\Painkiller SP Demo 2\\".
                        "Bin\\config.ini" => 1,
                    "C:\\Program Files\\DreamCatcher\\Painkiller SP Demo 2\\".
                        "SaveGames" => 1,
                },
            },

            "Painkiller" => {
                "manifest" => {
                    "C:\\Program Files\\DreamCatcher\\Painkiller\\".
                        "Bin\\config.ini" => 1,
                    "C:\\Program Files\\DreamCatcher\\Painkiller\\".
                        "SaveGames" => 1,
                },
            },

            # This doesn't work--the real config files are saved in a different
            # place, under a directory named for the license assigned by CAS.
            # To get Steam to work will require a special mechanism, such
            # as a STEAMLICENSE pseudo-directory
            #"Steam" => {
            #    "manifest" => {
            #        "C:\\Program Files\\Steam\\config" => 1,
            #    },
            #},

            "UT 2003" => {
                "manifest" => {
                    "C:\\Program Files\\UT2003\\Cache" => 1,
                    "C:\\Program Files\\UT2003\\System\\UT2003.ini" => 1,
                    "C:\\Program Files\\UT2003\\System\\User.ini" => 1,
                },
            },

            "Warcraft III" => {
                "manifest" => {
                    "C:\\Program Files\\Warcraft III\\bncache.dat" => 1,
                    "C:\\Program Files\\Warcraft III\\save" => 1,
                    "C:\\Program Files\\Warcraft III\\replay" => 1,
                },
            },
            
            "Diablo II" => {
                "manifest" => {
                    "C:\\Program Files\\Diablo II\\save" => 1,
                },
            },
            
            "Sims 2" => {
                "manifest" => {
                    "C:\\Documents and Settings\\PCUSER\\My Documents\\".
                        "EA Games\\The Sims 2" => 1,
                },
            },
            
            "Rise of Nations" => {
                "manifest" => {
                    "C:\\Documents and Settings\\PCUSER\\My Documents\\".
                        "My Games\\Rise of Nations" => 1,
                },
            },
            
            "AVP2" => {
                "manifest" => {
                    "C:\\Program Files\\Fox\\Aliens vs. Predator 2\\".
                        "Save" => 1,
                    "C:\\Program Files\\Fox\\Aliens vs. Predator 2\\".
                        "Profiles" => 1,
                },
            },
            
            "Star Wars Battlefront" => {
                "manifest" => {
                    "C:\\Program Files\\Lucas Arts\\Star Wars Battlefront\\".
                        "GameData\\SaveGames" => 1,
                },
            },
            
            "Full Spectrum Warrior" => {
                "manifest" => {
                    "C:\\Program Files\\THQ\\Pandemic Studios\\".
                        "Full Spectrum Warrior\\Saves" => 1,
                    "C:\\Program Files\\THQ\\Pandemic Studios\\".
                        "Full Spectrum Warrior\\Profiles-Settings" => 1,
                },
            },
            
            "Ventrilo" => {
                "manifest" => {
                    "C:\\Documents and Settings\\PCUSER\\Application Data\\".
                        "Ventrilo" => 1,
                },
            },
            
            "mIRC" => {
                "manifest" => {
                    "C:\\Program Files\\mIRC\\mirc.ini" => 1,
                },
            },
            
#            "AIM" => {
#                "manifest" => {
#                    "C:\\Documents and Settings\\PCUSER\\Application Data\\".
#                        "Aim" => 1,
#                },
#            },
            
            "MSN Messenger" => {
                "manifest" => {
                    "C:\\Documents and Settings\\PCUSER\\Application Data\\".
                        "Microsoft\\Windows Messenger" => 1,
                },
            },
            
            "Gaim" => {
                "manifest" => {
                    "C:\\Documents and Settings\\PCUSER\\Application Data\\".
                        ".gaim" => 1,
                },
            },
            
            "EE2" => {
                "manifest" => {
                    "C:\\Documents and Settings\\PCUSER\\Application Data\\".
                        "Sierra\\Empire Earth II\\settings" => 1,
                    "C:\\Documents and Settings\\PCUSER\\Application Data\\".
                        "Sierra\\Empire Earth II\\savegame_SP" => 1,
                    "C:\\Documents and Settings\\PCUSER\\Application Data\\".
                        "Sierra\\Empire Earth II\\savegame_MP" => 1,
                },
            },
            
            "Star Wars Republic Commando" => {
                "manifest" => {
                    "C:\\Program Files\\LucasArts\\".
                        "Star Wars Republic Commando\\GameData\\Save" => 1,
                },
            },
            
            "Battle for Middle Earth" => {
                "manifest" => {
                    "C:\\Documents and Settings\\PCUSER\\Application Data\\".
                        "My Battle for Middle-earth Files" => 1,
                },
            },

            "Black & White 2" => {
                "manifest" => {
                    "C:\\Documents and Settings\\PCUSER\\My Documents\\".
                        "Black & White 2" => 1,
                },
            },
            
            "Roller Coaster Tycoon 3" => {
                "manifest" => {
                    "C:\\Documents and Settings\\PCUSER\\My Documents\\".
                        "RCT3" => 1,
                    "C:\\Documents and Settings\\PCUSER\\Application Data\\".
                        "Atari\\RCT3" => 1,
                },
            },
            
        },
    };

    bless ($config, $class);
    return $config;
}

1;
