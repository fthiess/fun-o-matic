/*
MySQL Backup
Source Host:           localhost
Source Server Version: 4.1.13a-nt
Source Database:       hoover_dev
Date:                  2006/01/25 13:47:31
*/

SET FOREIGN_KEY_CHECKS=0;
set character_set_client=utf8;
set character_set_connection=utf8;
use hoover_dev;
#----------------------------
# Table structure for appearances
#----------------------------
drop table if exists appearances;
CREATE TABLE `appearances` (
  `id` int(11) NOT NULL auto_increment,
  `asset_id` int(11) NOT NULL default '0',
  `date_used` date NOT NULL default '0000-00-00',
  `how_used` varchar(30) NOT NULL default '',
  `comments` mediumtext,
  PRIMARY KEY  (`id`)
) ENGINE=MyISAM DEFAULT CHARSET=latin1;
#----------------------------
# No records for table appearances
#----------------------------

#----------------------------
# Table structure for assets
#----------------------------
drop table if exists assets;
CREATE TABLE `assets` (
  `id` int(11) NOT NULL auto_increment,
  `original_file_name` varchar(50) NOT NULL default '',
  `asset_file_name` varchar(255) NOT NULL default '',
  `source_id` int(11) default NULL,
  `dc_title` varchar(30) default NULL,
  `dc_type` varchar(255) NOT NULL default '',
  `dc_subject` varchar(255) default NULL,
  `dc_date` date default NULL,
  `dc_format` varchar(30) default NULL,
  `dc_description` mediumtext,
  `dc_url` varchar(50) default NULL,
  `dc_source` varchar(40) default NULL,
  `dc_language` char(2) default NULL,
  `dc_coverage` varchar(40) default NULL,
  `dc_rights` varchar(40) default NULL,
  `grade` int(11) default NULL,
  `comments` mediumtext,
  `created_on` datetime NOT NULL default '0000-00-00 00:00:00',
  PRIMARY KEY  (`id`)
) ENGINE=MyISAM DEFAULT CHARSET=latin1;
#----------------------------
# No records for table assets
#----------------------------

#----------------------------
# Table structure for sessions
#----------------------------
drop table if exists sessions;
CREATE TABLE `sessions` (
  `id` int(11) NOT NULL auto_increment,
  `sessid` varchar(255) default NULL,
  `data` text,
  `created_at` datetime default NULL,
  PRIMARY KEY  (`id`),
  KEY `session_index` (`sessid`)
) ENGINE=MyISAM DEFAULT CHARSET=latin1;
#----------------------------
# No records for table sessions
#----------------------------

#----------------------------
# Table structure for sources
#----------------------------
drop table if exists sources;
CREATE TABLE `sources` (
  `id` int(11) NOT NULL auto_increment,
  `vcard_n_family_name` varchar(30) default NULL,
  `vcard_n_given_name` varchar(30) default NULL,
  `n_family_name_metaphone` varchar(30) default NULL,
  `n_given_name_metaphone` varchar(30) default NULL,
  `vcard_email` varchar(40) default NULL,
  `vcard_adr_street_address` varchar(30) default NULL,
  `vcard_adr_extended_address` varchar(30) default NULL,
  `vcard_adr_locality` varchar(30) default NULL,
  `vcard_adr_region` varchar(30) default NULL,
  `vcard_adr_postal_code` varchar(30) default NULL,
  `vcard_adr_country_name` varchar(30) default NULL,
  `vcard_tel_work` varchar(30) default NULL,
  `vcard_tel_home` varchar(30) default NULL,
  `vcard_tel_cell` varchar(30) default NULL,
  `vcard_url` varchar(50) default NULL,
  `comments` mediumtext,
  `created_on` datetime default NULL,
  PRIMARY KEY  (`id`)
) ENGINE=MyISAM DEFAULT CHARSET=latin1;
#----------------------------
# No records for table sources
#----------------------------

#----------------------------
# Table structure for tags
#----------------------------
drop table if exists tags;
CREATE TABLE `tags` (
  `id` int(11) NOT NULL auto_increment,
  `name` varchar(255) NOT NULL default '',
  PRIMARY KEY  (`id`),
  KEY `name` (`name`)
) ENGINE=MyISAM DEFAULT CHARSET=latin1;
#----------------------------
# No records for table tags
#----------------------------

#----------------------------
# Table structure for tags_assets
#----------------------------
drop table if exists tags_assets;
CREATE TABLE `tags_assets` (
  `asset_id` int(11) NOT NULL default '0',
  `tag_id` int(11) NOT NULL default '0',
  KEY `asset_id` (`asset_id`),
  KEY `tag_id` (`tag_id`)
) ENGINE=MyISAM DEFAULT CHARSET=latin1;
#----------------------------
# No records for table tags_assets
#----------------------------

#----------------------------
# Table structure for users
#----------------------------
drop table if exists users;
CREATE TABLE `users` (
  `id` int(11) NOT NULL auto_increment,
  `login_name` varchar(15) NOT NULL default '',
  `password_salt` varchar(50) NOT NULL default '',
  `password_hash` varchar(50) NOT NULL default '',
  `email_address` varchar(40) NOT NULL default '',
  `activation_code` varchar(50) default NULL,
  `created_on` datetime NOT NULL default '0000-00-00 00:00:00',
  `updated_on` datetime default NULL,
  `last_login_on` datetime default NULL,
  `last_ip_address` varchar(20) default NULL,
  PRIMARY KEY  (`id`)
) ENGINE=MyISAM DEFAULT CHARSET=latin1;
#----------------------------
# No records for table users
#----------------------------


