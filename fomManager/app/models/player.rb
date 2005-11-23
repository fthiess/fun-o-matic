class Player < ActiveRecord::Base
  belongs_to :customer
  belongs_to :payor, :class_name => "Customer", :foreign_key => "payor_id"
  
  validates_uniqueness_of :customer_id


  def time_up_on
    # Pseudo-attribute that calculates and returns when a player's time will
    # be up.
    return self.check_in_on + self.payor.time_balance
  end

  def time_left
    # Pseudo-attribute that calculates and returns how much time a player has left.
    return self.time_up_on - Time.now
  end

  def icon_name
    name = self.customer.tooltip_name
    name += " paid by #{self.payor.tooltip_name}" if self.customer.id != self.payor.id
    return name
  end
  
end
