require File.dirname(__FILE__) + '/../test_helper'

class SourceTest < Test::Unit::TestCase
  fixtures :sources

  # Replace this with your real tests.
  def test_truth
    assert_kind_of Source, sources(:first)
  end
end
