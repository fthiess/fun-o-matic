#!/usr/local/ActivePerl-5.8/bin/perl -w

use SOAP::Transport::HTTP;


my $daemon = SOAP::Transport::HTTP::Daemon
  -> new (LocalPort => 8012)
  -> dispatch_to('TestObject')
  -> handle;



package TestObject;

use vars qw(@ISA);

#@ISA = qw(SOAP::Server::Parameters);
use base qw(SOAP::Server::Parameters);

#use Data::Dumper;

# Test 1: Receive several named parameters from client

sub testMethod1 {
    print "testMethod1 invoked.\n";
    my $envelope=pop;
    my $argshash = $envelope->method;
    my $one = $argshash->{'one'};
    my $two = $argshash->{'two'};
    my $three = $argshash->{'three'};
#print Dumper($envelope);
#    my($one, $two, $three) = @{pop->method}{qw(one two three)};
    print "one=$one, two=$two, three=$three\n";
    return 100;
}

# Test 2: Send several named parameters to client

sub testMethod2 {
    return 1;
}


# Test 3: Receive a named list of items from client

sub testMethod3 {
    return 1;
}

# Test 4: Send a named list of items to client

sub testMethod4 {
    return 1;
}

# Test 5: Send a hash to the client as a named list, with the keys being
# the names of elements in the list

sub testMethod5 {
    return 1;
}


  sub f2c {
      my ($class, $f) = @_;
      return 5 / 9 * ($f - 32);
  }

  sub c2f {
      my ($class, $c) = @_;
      return 32 + $c * 9 / 5;
  }

  sub complex {
      my @array1 = qw(one two three);
      my @array2 = (1,2,3);
      my %data;
      $data{"first"} = 10;
      $data{"second"} = 20;
      return (1,%data);
  }

