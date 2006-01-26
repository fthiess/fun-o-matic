require File.dirname(__FILE__) + '/../test_helper'

class AppearanceTest < Test::Unit::TestCase
  fixtures :appearances

  # Replace this with your real tests.
  def test_truth
    assert_kind_of Appearance, appearances(:first)
  end
end
