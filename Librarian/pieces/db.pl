#!/usr/local/ActivePerl-5.8/bin/perl

# Quickie program to demonstrate retrieving
# data from a MySQL database

use strict;
use Getopt::Std;
use DBI;

my $server = 'localhost';
my $db = 'librarian';
my $username = 'librarian';
my $password = 'CHANGE_ME';

my $dbh = DBI->connect("dbi:mysql:$db:$server", $username, $password);

my $query = "SELECT * FROM test";
my $sth = $dbh->prepare($query);
$sth->execute();

while (my $row = $sth->fetchrow_arrayref) {
   print join("\t", @$row), "\n";
}

$dbh->disconnect;
