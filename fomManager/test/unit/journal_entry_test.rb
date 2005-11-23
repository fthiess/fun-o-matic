require File.dirname(__FILE__) + '/../test_helper'

class JournalEntryTest < Test::Unit::TestCase
  fixtures :journal_entries

  def setup
    @journal_entry = JournalEntry.find(1)
  end

  # Replace this with your real tests.
  def test_truth
    assert_kind_of JournalEntry,  @journal_entry
  end
end
