require File.dirname(__FILE__) + '/../test_helper'

class PlayerTest < Test::Unit::TestCase
  fixtures :players

  def setup
    @player = Player.find(1)
  end

  # Replace this with your real tests.
  def test_truth
    assert_kind_of Player,  @player
  end
end
