class Player < ActiveRecord::Base
  # Objects of this ActiveRecord model class represent customers who are
  # currently checked in at the cafe, and store dynamic information related
  # to this specific visit.
  
  belongs_to :customer
  belongs_to :payor, :class_name => "Customer", :foreign_key => "payor_id"
  
  validates_uniqueness_of :customer_id


  def time_left
    # Pseudo-attribute that calculates and returns the amount of time
    # (in seconds) remaining in the account being charged to by a player
    # (not necessarily the player's own account). Takes into account
    # any other players charging to that same account, too; the time
    # returned tells how long until currently checked-in players exhaust
    # time in the account.
    balance = self.payor.time_balance
    players = Player.find_all_by_payor_id(self.payor.id)
    players.each do |player|
      used = Time.now - player.check_in_on
      balance -= used
    end
    return balance / players.length
  end
  
  def total_time_remaining
    # Pseudo-attribute that calculates and returns the amount of time
    # (in seconds) remaining in the account being charged to by a player
    # (not necessarily the player's own account). Takes into account
    # any other players charging to that same account, too; the time
    # returned is the total time remaining unused in the account.
    # WORK NEEDED: factor common code out of time_left and total_time_remaining.
  	balance = self.payor.time_balance
    players = Player.find_all_by_payor_id(self.payor.id)
    players.each do |player|
      used = Time.now - player.check_in_on
      balance -= used
    end
    return balance
  end
  
  def time_up_on
    # Pseudo-attribute that calculates and returns when a player's time will
    # be up. Calculation takes into account which account the player's time
    # is being charged to, and any other players charging to that same account.
    return Time.now + self.time_left
  end

  def icon_name
    name = self.customer.tooltip_name
    name += " paid by #{self.payor.tooltip_name}" if self.customer.id != self.payor.id
    return name
  end
  
end
