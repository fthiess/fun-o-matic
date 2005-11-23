class JournalEntry < ActiveRecord::Base
	set_table_name "journal"
	
  belongs_to :customer
  belongs_to :payor,    :class_name => "Customer", :foreign_key => "payor_id"      # 2nd foreign key into Customers
  belongs_to :employee, :class_name => "User",     :foreign_key => "employee_id"   # Employee who made journal entry
end
