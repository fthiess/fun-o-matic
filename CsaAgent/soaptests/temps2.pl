#!/usr/local/ActivePerl-5.8/bin/perl -w

use SOAP::Transport::HTTP;

my $daemon = SOAP::Transport::HTTP::Daemon
  -> new (LocalPort => 8012)
  -> dispatch_to('Temperatures')
  -> handle;


package Temperatures;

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

