# phpMyAdmin MySQL-Dump
# version 2.5.1
# http://www.phpmyadmin.net/ (download page)
#
# Host: www.cyberscapearena.net
# Generation Time: Apr 29, 2004 at 05:22 PM
# Server version: 3.23.58
# PHP Version: 4.2.2
# Database : `librarian`
# --------------------------------------------------------

#
# Table structure for table `Checkout`
#
# Creation: Nov 30, 2003 at 06:02 PM
# Last update: Nov 30, 2003 at 06:02 PM
#

CREATE TABLE `Checkout` (
  `titleID` int(10) unsigned NOT NULL default '0',
  `licenseID` int(10) unsigned NOT NULL default '0',
  `loanedTo` varchar(20) NOT NULL default '',
  `loanedTime` timestamp(14) NOT NULL,
  PRIMARY KEY  (`titleID`),
  KEY `licenseID` (`licenseID`)
) TYPE=MyISAM COMMENT='Records currently checked out licenses';

#
# Dumping data for table `Checkout`
#

# --------------------------------------------------------

#
# Table structure for table `Instructions`
#
# Creation: Nov 30, 2003 at 06:42 PM
# Last update: Nov 30, 2003 at 07:55 PM
# Last check: Nov 30, 2003 at 06:42 PM
#

CREATE TABLE `Instructions` (
  `index` int(10) unsigned NOT NULL auto_increment,
  `titleID` int(10) unsigned NOT NULL default '0',
  `licenseID` int(10) unsigned NOT NULL default '0',
  `flagInOut` varchar(5) NOT NULL default '',
  `sequence` smallint(5) unsigned NOT NULL default '0',
  `command` varchar(20) NOT NULL default '',
  `arg1` varchar(255) default NULL,
  `arg2` varchar(255) default NULL,
  `arg3` varchar(255) default NULL,
  PRIMARY KEY  (`titleID`,`index`),
  KEY `licenseID` (`licenseID`,`flagInOut`,`sequence`),
  KEY `titleID` (`titleID`),
  KEY `index` (`index`),
  KEY `titleID_2` (`titleID`)
) TYPE=MyISAM COMMENT='Librarian instructions for installing and removing licenses' AUTO_INCREMENT=7 ;

#
# Dumping data for table `Instructions`
#

# --------------------------------------------------------

#
# Table structure for table `Titles`
#
# Creation: Nov 30, 2003 at 07:22 PM
# Last update: Nov 30, 2003 at 07:23 PM
# Last check: Nov 30, 2003 at 07:22 PM
#

CREATE TABLE `Titles` (
  `titleID` int(10) unsigned NOT NULL auto_increment,
  `gameTitle` varchar(50) NOT NULL default '',
  `directory` varchar(255) default NULL,
  `runWith` varchar(255) NOT NULL default '',
  `signatureProcess` varchar(100) NOT NULL default '',
  PRIMARY KEY  (`titleID`),
  KEY `gameTitle` (`gameTitle`)
) TYPE=MyISAM COMMENT='Game Titles' AUTO_INCREMENT=2 ;

#
# Dumping data for table `Titles`
#

INSERT INTO `Titles` VALUES (1, 'C&C Generals: Zero Hour', 'ZeroHour', 'c:/Program Files/EA Games/Command & Conquer Generals Zero Hour/generals.exe', '.*Zero Hour\\\\game.dat');

