# phpMyAdmin MySQL-Dump
# version 2.5.1
# http://www.phpmyadmin.net/ (download page)
#
# Host: www.cyberscapearena.net
# Generation Time: Apr 11, 2004 at 02:20 PM
# Server version: 3.23.58
# PHP Version: 4.2.2
# Database : `bfXML`
# --------------------------------------------------------

#
# Table structure for table `aliases`
#
# Creation: Mar 23, 2004 at 08:54 PM
# Last update: Mar 23, 2004 at 08:54 PM
#

CREATE TABLE aliases (
  aliasID int(11) NOT NULL auto_increment,
  playerID int(11) NOT NULL default '0',
  alias varchar(50) NOT NULL default '',
  PRIMARY KEY  (aliasID),
  UNIQUE KEY alias (alias),
  KEY playerID (playerID)
) TYPE=MyISAM AUTO_INCREMENT=1 ;
# --------------------------------------------------------

#
# Table structure for table `clans`
#
# Creation: Mar 27, 2004 at 02:17 PM
# Last update: Mar 27, 2004 at 02:17 PM
#

CREATE TABLE clans (
  clanID int(11) NOT NULL auto_increment,
  name varchar(50) NOT NULL default '',
  members int(11) NOT NULL default '0',
  lastSeen int(11) default NULL,
  score int(11) NOT NULL default '0',
  hk int(11) NOT NULL default '0',
  bk int(11) NOT NULL default '0',
  sk int(11) NOT NULL default '0',
  tk int(11) NOT NULL default '0',
  deaths int(11) NOT NULL default '0',
  fc int(11) NOT NULL default '0',
  fd int(11) NOT NULL default '0',
  ctf int(11) NOT NULL default '0',
  aliveTeam1 float NOT NULL default '0',
  aliveTeam2 float NOT NULL default '0',
  skill float NOT NULL default '0',
  rounds int(11) NOT NULL default '0',
  PRIMARY KEY  (clanID),
  UNIQUE KEY name (name)
) TYPE=MyISAM AUTO_INCREMENT=1 ;
# --------------------------------------------------------

#
# Table structure for table `kills`
#
# Creation: Apr 03, 2004 at 08:47 PM
# Last update: Apr 08, 2004 at 09:08 PM
#

CREATE TABLE kills (
  SN int(11) NOT NULL auto_increment,
  roundID int(11) NOT NULL default '0',
  timestamp float NOT NULL default '0',
  killerID int(11) NOT NULL default '0',
  killerTeam tinyint(4) NOT NULL default '0',
  killerCoord varchar(50) NOT NULL default '',
  victimID int(11) NOT NULL default '0',
  victimTeam tinyint(4) NOT NULL default '0',
  victimCoord varchar(50) NOT NULL default '',
  weapon varchar(50) NOT NULL default '',
  PRIMARY KEY  (SN),
  KEY roundID (roundID),
  KEY killerID (killerID),
  KEY victimID (victimID)
) TYPE=MyISAM AUTO_INCREMENT=1832 ;
# --------------------------------------------------------

#
# Table structure for table `maps`
#
# Creation: Apr 10, 2004 at 05:29 PM
# Last update: Apr 10, 2004 at 05:29 PM
# Last check: Apr 10, 2004 at 05:29 PM
#

CREATE TABLE maps (
  SN int(11) NOT NULL auto_increment,
  map varchar(50) NOT NULL default '',
  mod varchar(50) NOT NULL default '',
  mapPicFile varchar(50) NOT NULL default '',
  xzScale int(11) NOT NULL default '0',
  yScale float NOT NULL default '0',
  xOffset int(11) NOT NULL default '0',
  zOffset int(11) NOT NULL default '0',
  PRIMARY KEY  (SN),
  KEY map (mod,map)
) TYPE=MyISAM AUTO_INCREMENT=170 ;
# --------------------------------------------------------

#
# Table structure for table `players`
#
# Creation: Apr 03, 2004 at 08:48 PM
# Last update: Apr 08, 2004 at 09:08 PM
#

CREATE TABLE players (
  playerID int(11) NOT NULL auto_increment,
  name varchar(50) NOT NULL default '',
  clanID int(11) default NULL,
  lastSeen int(11) default NULL,
  score int(11) NOT NULL default '0',
  hk int(11) NOT NULL default '0',
  bk int(11) NOT NULL default '0',
  sk int(11) NOT NULL default '0',
  tk int(11) NOT NULL default '0',
  deaths int(11) NOT NULL default '0',
  fc int(11) NOT NULL default '0',
  fd int(11) NOT NULL default '0',
  ctf int(11) NOT NULL default '0',
  aliveTeam1 float NOT NULL default '0',
  aliveTeam2 float NOT NULL default '0',
  skill float NOT NULL default '0',
  rounds int(11) NOT NULL default '0',
  PRIMARY KEY  (playerID),
  UNIQUE KEY name (name)
) TYPE=MyISAM AUTO_INCREMENT=30 ;
# --------------------------------------------------------

#
# Table structure for table `results`
#
# Creation: Apr 03, 2004 at 08:48 PM
# Last update: Apr 08, 2004 at 09:08 PM
#

CREATE TABLE results (
  SN int(11) NOT NULL auto_increment,
  roundID int(11) NOT NULL default '0',
  playerID int(11) NOT NULL default '0',
  aliasID int(11) default NULL,
  keyHash varchar(32) NOT NULL default '',
  pbGUID varchar(32) default NULL,
  IP varchar(16) default NULL,
  ping int(11) default NULL,
  score int(11) NOT NULL default '0',
  hk int(11) NOT NULL default '0',
  bk int(11) NOT NULL default '0',
  sk int(11) NOT NULL default '0',
  tk int(11) NOT NULL default '0',
  deaths int(11) NOT NULL default '0',
  fc int(11) NOT NULL default '0',
  fd int(11) NOT NULL default '0',
  ctf int(11) NOT NULL default '0',
  aliveTeam1 float NOT NULL default '0',
  aliveTeam2 float NOT NULL default '0',
  skill float NOT NULL default '0',
  station varchar(50) default NULL,
  PRIMARY KEY  (SN),
  KEY playerID (playerID),
  KEY keyHash (keyHash),
  KEY pbGUID (pbGUID),
  KEY roundID (roundID)
) TYPE=MyISAM AUTO_INCREMENT=85 ;
# --------------------------------------------------------

#
# Table structure for table `rounds`
#
# Creation: Apr 03, 2004 at 08:48 PM
# Last update: Apr 08, 2004 at 09:08 PM
#

CREATE TABLE rounds (
  roundID int(11) NOT NULL auto_increment,
  logFile varchar(75) default NULL,
  logBaseTime int(11) NOT NULL default '0',
  engine varchar(15) NOT NULL default '',
  roundStartTime float NOT NULL default '0',
  roundEndTime float NOT NULL default '0',
  chatLog mediumtext,
  serverName varchar(50) default NULL,
  mod varchar(50) default NULL,
  map varchar(50) default NULL,
  gameMode varchar(50) default NULL,
  timeLimit int(11) NOT NULL default '0',
  scoreLimit int(11) NOT NULL default '0',
  spawnTime int(11) NOT NULL default '0',
  spawnDelay int(11) NOT NULL default '0',
  gameStartDelay int(11) NOT NULL default '0',
  soldierFF int(11) NOT NULL default '0',
  vehicleFF int(11) NOT NULL default '0',
  ticketRatio int(11) NOT NULL default '0',
  alliedTR int(11) NOT NULL default '0',
  coopSkill int(11) NOT NULL default '0',
  coopCPU int(11) NOT NULL default '0',
  tagDistance int(11) NOT NULL default '0',
  tagDistanceScope int(11) NOT NULL default '0',
  kickBack int(11) NOT NULL default '0',
  kickBackSplash int(11) NOT NULL default '0',
  soldierFFonSplash int(11) NOT NULL default '0',
  vehicleFFonSplash int(11) NOT NULL default '0',
  punkbuster int(11) NOT NULL default '0',
  finalTicketsTeam1 int(11) NOT NULL default '0',
  finalTicketsTeam2 int(11) NOT NULL default '0',
  winningTeam int(11) NOT NULL default '0',
  victoryType int(11) NOT NULL default '0',
  PRIMARY KEY  (roundID)
) TYPE=MyISAM AUTO_INCREMENT=9 ;

