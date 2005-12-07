/*
MySQL Backup
Source Host:           localhost
Source Server Version: 4.1.13a-nt
Source Database:       fommanager_dev
Date:                  2005/12/07 12:54:22
*/

SET FOREIGN_KEY_CHECKS=0;
set character_set_client=utf8;
set character_set_connection=utf8;
use fommanager_dev;
#----------------------------
# Table structure for customers
#----------------------------
drop table if exists customers;
CREATE TABLE `customers` (
  `id` int(11) NOT NULL auto_increment,
  `last_name` varchar(30) NOT NULL default '',
  `first_name` varchar(30) NOT NULL default '',
  `last_name_metaphone` varchar(30) NOT NULL default '',
  `first_name_metaphone` varchar(30) default NULL,
  `mailing_list` int(11) NOT NULL default '0',
  `is_anonymous` int(11) NOT NULL default '0',
  `default_payor_id` int(11) default '0',
  `time_balance` int(11) NOT NULL default '0',
  `free_hour_used_on` datetime default NULL,
  `street_address_1` varchar(30) default NULL,
  `street_address_2` varchar(30) default NULL,
  `city` varchar(30) default NULL,
  `state` varchar(30) default NULL,
  `zip` varchar(10) default NULL,
  `country` varchar(30) default NULL,
  `telephone` varchar(15) default NULL,
  `school` varchar(20) default NULL,
  `grad_year` int(11) default NULL,
  `website` varchar(50) default NULL,
  `icq_account` varchar(30) default NULL,
  `aim_account` varchar(30) default NULL,
  `yim_account` varchar(30) default NULL,
  `msnm_account` varchar(30) default NULL,
  `jabber_account` varchar(30) default NULL,
  `googletalk_account` varchar(30) default NULL,
  `comments` mediumtext,
  `created_on` datetime NOT NULL default '0000-00-00 00:00:00',
  `banned_on` datetime default NULL,
  `disabled_on` datetime default NULL,
  PRIMARY KEY  (`id`),
  KEY `last_name` (`last_name`),
  KEY `first_name` (`first_name`),
  KEY `default_payor_id` (`default_payor_id`)
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COMMENT='InnoDB free: 3072 kB; InnoDB free: 3072 kB; InnoDB free: 307';
#----------------------------
# Records for table customers
#----------------------------


#----------------------------
# Table structure for journal
#----------------------------
drop table if exists journal;
CREATE TABLE `journal` (
  `id` int(11) NOT NULL auto_increment,
  `created_on` datetime NOT NULL default '0000-00-00 00:00:00',
  `customer_id` int(11) NOT NULL default '0',
  `payor_id` int(11) NOT NULL default '0',
  `entry_type` varchar(10) NOT NULL default '',
  `time_balance_delta` int(11) default '0',
  `old_station` int(11) NOT NULL default '0',
  `new_station` int(11) NOT NULL default '0',
  `employee_id` int(11) NOT NULL default '0',
  `comments` mediumtext,
  PRIMARY KEY  (`id`),
  KEY `customer_id` (`customer_id`),
  KEY `payor_id` (`payor_id`),
  KEY `employee_id` (`employee_id`),
  CONSTRAINT `journal_ibfk_4` FOREIGN KEY (`payor_id`) REFERENCES `customers` (`id`),
  CONSTRAINT `journal_ibfk_5` FOREIGN KEY (`employee_id`) REFERENCES `users` (`user_id`),
  CONSTRAINT `journal_ibfk_7` FOREIGN KEY (`customer_id`) REFERENCES `customers` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COMMENT='InnoDB free: 3072 kB; InnoDB free: 3072 kB; InnoDB free: 307';
#----------------------------
# Records for table journal
#----------------------------


#----------------------------
# Table structure for photos
#----------------------------
drop table if exists photos;
CREATE TABLE `photos` (
  `customer_id` int(11) NOT NULL default '0',
  `image` mediumblob,
  `content_type` varchar(20) default NULL,
  PRIMARY KEY  (`customer_id`),
  UNIQUE KEY `cust_id` (`customer_id`),
  CONSTRAINT `photos_ibfk_2` FOREIGN KEY (`customer_id`) REFERENCES `customers` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COMMENT='InnoDB free: 3072 kB; (`customer_id`) REFER `fommanager_dev/';
#----------------------------
# Records for table photos
#----------------------------


#----------------------------
# Table structure for players
#----------------------------
drop table if exists players;
CREATE TABLE `players` (
  `id` int(11) NOT NULL auto_increment,
  `customer_id` int(11) NOT NULL default '0',
  `payor_id` int(11) NOT NULL default '0',
  `check_in_on` datetime NOT NULL default '0000-00-00 00:00:00',
  `station` int(11) default '0',
  `comments` mediumtext,
  PRIMARY KEY  (`id`),
  UNIQUE KEY `customer_id` (`customer_id`),
  KEY `payor_id` (`payor_id`),
  CONSTRAINT `players_ibfk_1` FOREIGN KEY (`customer_id`) REFERENCES `customers` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COMMENT='InnoDB free: 4096 kB; InnoDB free: 3072 kB; InnoDB free: 307';
#----------------------------
# No records for table players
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
# Records for table sessions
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
) ENGINE=InnoDB DEFAULT CHARSET=latin1;
#----------------------------
# Records for table tags
#----------------------------


#----------------------------
# Table structure for tags_customers
#----------------------------
drop table if exists tags_customers;
CREATE TABLE `tags_customers` (
  `customer_id` int(11) NOT NULL default '0',
  `tag_id` int(11) NOT NULL default '0',
  KEY `customer_id` (`customer_id`),
  KEY `tag_id` (`tag_id`),
  CONSTRAINT `tags_customers_ibfk_1` FOREIGN KEY (`customer_id`) REFERENCES `customers` (`id`),
  CONSTRAINT `tags_customers_ibfk_2` FOREIGN KEY (`tag_id`) REFERENCES `tags` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COMMENT='InnoDB free: 11264 kB; (`customer_id`) REFER `fommanager_dev';
#----------------------------
# Records for table tags_customers
#----------------------------


#----------------------------
# Table structure for users
#----------------------------
drop table if exists users;
CREATE TABLE `users` (
  `user_id` int(11) NOT NULL auto_increment,
  `customer_id` int(11) NOT NULL default '0',
  `login_name` varchar(15) NOT NULL default '',
  `password_salt` varchar(50) NOT NULL default '',
  `password_hash` varchar(50) NOT NULL default '',
  `priviledge_level` int(11) NOT NULL default '10',
  `email_address` varchar(40) NOT NULL default '',
  `activation_code` varchar(50) default NULL COMMENT 'Code to activate if not activated; NULL otherwise',
  `created_on` datetime NOT NULL default '0000-00-00 00:00:00' COMMENT 'Also known as "registration date"',
  `updated_on` datetime default '0000-00-00 00:00:00',
  `last_login_on` datetime default NULL,
  `last_ip_address` varchar(20) default NULL,
  PRIMARY KEY  (`user_id`),
  UNIQUE KEY `customer_id` (`customer_id`),
  UNIQUE KEY `login_name` (`login_name`),
  UNIQUE KEY `user_id` (`user_id`),
  CONSTRAINT `users_ibfk_1` FOREIGN KEY (`customer_id`) REFERENCES `customers` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COMMENT='InnoDB free: 11264 kB; (`customer_id`) REFER `fommanager_dev';
#----------------------------
# Records for table users
#----------------------------



