#!/usr/bin/perl -w
use strict;

# Hash used to convert process "signatures" into the code for each game
my %procSig = ('system\armyops.exe'                                => 'AA',
               'battlefield 1942\bf1942.exe'                       => 'BF1942E',
               'battlefield vietnam\bfvietnam.exe'                 => 'BFVE',
               'command and conquer generals\generals.exe'         => 'CCG',
               'command & conquer generals zero hour\generals.exe' => 'CCGZH',
               'diablo ii\game.exe'                                => 'Diablo',
               'everquest\eqgame.exe'                              => 'EQ',
               'halo\halo.exe'                                     => 'Halo',
               'counter-strike\hl.exe'                             => 'CS',
               'counter-strike\cstrike.exe'                        => 'CS',
               'day of defeat\hl.exe'                              => 'HL-DoD',
               'half-life\hl.exe'                                  => 'HLE',
               'opposing force\hl.exe'                             => 'HL-OF',
               'ricochet\hl.exe'                                   => 'HL-R',
               'team fortress classic\hl.exe'                      => 'HL-TFC',
               'planetside\planetside.exe'                         => 'PS',
               'starcraft\starcraft.exe'                           => 'SC',
               'starwarsgalaxies\swgclient_r.exe'                  => 'SWG',
               'system\ut2003.exe'                                 => 'UT2003',
               'warcraft iii\war3.exe'                             => 'WC3',
               'warcraft iii\frozen throne.exe'                    => 'WC3FT',
               
               'bearshare\bearshare.exe'                           => 'P2P',
               'desktop\morpheus.exe'                              => 'P2P',
               'kazaa k++\kazaa.kpp'                               => 'P2P',
               'kazaa lite k++\kazaa.kpp'                          => 'P2P',
               'kazaa lite k++\kazaalite.kpp'                      => 'P2P',
               'kazaa\kazaa.exe'                                   => 'P2P',
               'limeshop\limeshop.exe'                             => 'P2P',
               'morpheus\morpheus.exe'                             => 'P2P',
               'winmx\winmx.exe'                                   => 'P2P',
               
               'windows\explorer.exe'                              => 'Explorer',
              );

