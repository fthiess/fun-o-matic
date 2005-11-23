require File.dirname(__FILE__) + '/../test_helper'

class EmployeeTest < Test::Unit::TestCase
  fixtures :employees

  def setup
    @employee = Employee.find(1)
  end

  # Replace this with your real tests.
  def test_truth
    assert_kind_of Employee,  @employee
  end
end
