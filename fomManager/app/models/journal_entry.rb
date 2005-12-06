class JournalEntry < ActiveRecord::Base
  # Objects of this ActiveRecord model class are "journal entires" that record
  # activites that affect a customer's time balance, or that we just want to
  # keep a historical record of.
  
	set_table_name "journal"  # The "journal" table contains "JournalEntry" objects
	
  belongs_to :customer
  belongs_to :payor,    :class_name => "Customer", :foreign_key => "payor_id"      # 2nd foreign key into Customers
  belongs_to :employee, :class_name => "User",     :foreign_key => "employee_id"   # Employee who made journal entry
end
