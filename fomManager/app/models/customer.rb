require 'metaphone'

class Customer < ActiveRecord::Base
  # Objects of this ActiveRecord model class represent game center customers
  # and keeps track of their personal information. These objects do NOT
  # contain any information about the customer's login account, since
  # only some customers will create a login--look in the User model for
  # that information. They also do not contain dynamic information related
  # to a customer's current visit to the cafe--look at the Player model
  # for that information.
  
  has_one    :player,           :dependent => true
  has_one    :photo,            :dependent => true
  has_one    :user,             :dependent => true
  has_many   :journal_entries
  belongs_to :default_payor,   # Points back into the Customer model
                  :class_name  => "Customer",
                  :foreign_key => "default_payor_id"
  acts_as_taggable

  attr_protected :mailing_list, :is_anonymous, :registered_on, :time_balance,
  							 :free_hour_used_on, :created_on, :banned_on, :disabled_on

	after_create :link_default_payor
	before_save  :compute_metaphone
		
	validates_associated :photo
	validates_associated :user
	
  validates_presence_of  :last_name, :first_name
  
  validates_length_of    :last_name, :first_name, :city, :state,
                         :maximum => 30, :allow_nil => true
  validates_length_of    :school, :maximum => 20, :allow_nil => true
  
  validates_inclusion_of :grad_year, :within => 1900..2050,
                         :message => 'must be between 2000 and 2050',
                         :if => Proc.new {|c| not c.grad_year.blank?}
  
  validates_format_of    :zip,       :with => %r{(^\d{5}(-\d{4})?$)|(^$)}
  validates_format_of    :telephone, :with => %r{(^(\+\d+-)?(\(\d{3}\)|\d{3}-)\d{3}-\d{4}$)|(^$)}

  
  def login_name
    # Pseudo-attribute to make it easier to get at login_name
    return self.user.login_name if self.has_user?
    return ''
  end
  
  def display_name
    # Pseudo-attribute that returns an HTML fragment that displays customer
    # name  in the form: "last name, first name (login name)", or just
    # "first name" if they are anonymous, with special formatting added if
    # they are anonymous or banned.
	  if self.is_anonymous?
	    return '<span class="anon-name">%s</span>' % [self.first_name]
		else
		  if self.banned_on?
		    return '<span class="banned-name">%s, %s (%s)</span>' % [self.last_name, self.first_name, self.login_name]
			else
			  return "%s, %s (%s)" % [self.last_name, self.first_name, self.login_name]
			end
	  end
	end

	def tooltip_name
	  # Pseudo-attribute that returns customer name in form "last name, first name (login name)"
	  return "%s, %s (%s)" % [self.last_name, self.first_name, self.login_name]
	end

	def short_name
	  # Pseudo-attribute that returns an HTML fragment
	  # displaying the customer's login_name, unless blank, in which case first_name.
	  # If the customer is anonymous, wrap the string in a span of class "anon-name".
	  name = self.login_name.blank? ? self.first_name : self.login_name
	  if self.is_anonymous?
	    return %!<span class="anon-name">#{name}</span>!
		else
		  return name
		end
	end

	def full_name
	  # Pseudo-attribute that returns first name and last name combined
	  return nil if self.first_name.blank?
	  return "#{self.first_name} #{self.last_name}"
	end
	
	def photo_image_tag
	  # Pseudo-attribute that returns the URL to use to display the customer's
	  # photo--and if they don't have a photo on file, then the URL of a generic
	  # photo instead.
	  # *** Is the model the correct place to put this? ***
	  # *** Add some code here to get the same effect as the asset_timestamping
	  #     plugin, to avoid client caching of old images.
	  if self.has_photo?
	    return %!<img src="/customer/photo/#{self.id}" alt="customer photo" />!   # Can't use url_for in a model
		else
		  return %!<img src="/images/default_customer.png" alt="customer photo" />!  # Make this configurable?
	  end
	end

	def pix=(picture_field)
	  # Pseudo-attribute that allows a customer's photo to be bulk-updated along
	  # with all other customer attributes using update_attributes.
	  return if picture_field.original_filename.blank?
		self.photo = Photo.new if self.photo.nil?
		self.photo.picture = picture_field
	end

	def tag_string=(new_tags)
  # Pseudo-attribute for setting the tags associated with a customer
  	self.tag new_tags, :clear => true
	end
	
	def tag_string
  # Pseudo-attribute that retrieves the tags associated with a customer
   return self.tag_names.join(' ')
	end
	
	def total_time_remaining
    # Pseudo-attribute that calculates and returns the amount of time
    # (in seconds) remaining in a customer account. Takes into account
    # any other players charging to that same account, too; the time
    # returned is the total time remaining unused in the account.
    # WORK NEEDED: factor common code out of Player.time_left
    # and Customer.total_time_remaining.
  	balance = self.time_balance
    players = Player.find_all_by_payor_id(self.id)
    players.each do |player|
      used = Time.now - player.check_in_on
      balance -= used
    end
    return balance
  end
  
  def priviledge_name
    if self.has_user?
      return PRIVILEDGE_LEVELS[self.user.priviledge_level]
    else
      return PRIVILEDGE_LEVELS[10]  # This should be cleaned up later
    end
  end
	
	private

	def compute_metaphone
    # When saving a record, this callback causes the Metaphone value of
    # the customer's first & last name to automatically be computed and stored.
  	self.last_name_metaphone = Metaphone::metaphone_word(self.last_name)
  	self.first_name_metaphone = Metaphone::metaphone_word(self.first_name)
	end

	def link_default_payor
	  # After_create callback that makes sure that every customer's default payor
	  # is him/herself, unless it has been set to another customer. We have to do
	  # handle this this way  because until an ActiveRecord object is saved, it
	  # doesn't have an id to use to populate default_payor with.

	  if self.default_payor.nil?
	    self.update_attributes(:default_payor => self)
		end
	end
	
end
