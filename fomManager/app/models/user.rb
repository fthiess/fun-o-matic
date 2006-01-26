require "digest/sha1"

class User < ActiveRecord::Base
  # Objects of this ActiveRecord model class represent login accounts created
  # by customers. Note that a specific customer might have just a login
  # account (usually true only if they've never saved cafe carryover time),
  # or just a regular customer account (if they've never created a login
  # account), or both--in which case the customer's Customer object and
  # User object will be linked together.
  
	set_primary_key 'user_id'    # See Rails Ticket #2447
  
  belongs_to :customer
  has_many   :journal_entries

  attr_accessible :login_name,
                  :password,
                  :password_confirmation,
                  :email_address

  validates_presence_of     :login_name
  validates_uniqueness_of   :login_name
  validates_length_of       :login_name, :within => 3..15,
                                         :if => Proc.new {|u| not u.login_name.blank?}
  validates_format_of       :login_name, :with => %r{^([a-zA-Z0-9_-])*$},
                                         :message => 'may only contain letters, '+
                                                     'numbers, dashes, and '+
                                                     'underscores'
  validates_each            :login_name do |record, attr, value|
    word = value.downcase
    if BAD_WORDS.find {|bad_word| word.index(bad_word)}
  	  record.errors.add attr, 'is inappropriate.'
  	end
  end
  
  validates_presence_of     :password,   :if => Proc.new {|u| not u.password_hash.blank?}
  validates_length_of       :password,   :within => 5..15,
                                         :allow_nil => true,
                                         :if => Proc.new {|u| not u.password.blank?}
  validates_confirmation_of :password
  
  validates_uniqueness_of   :customer_id

  # NB: This doesn't check for the full range of valid RFC-822 addresses
  validates_presence_of     :email_address
  validates_length_of       :email_address, :maximum => 40
  validates_format_of       :email_address,
                            :with => %r{(^[\w-]+(\.[\w-]+)*@[\w-]+(\.[\w-]+)*$)|(^$)}


	def password=(password)
	  # Save a users's password; this is a "pseudo-attribute that, when called,
	  # generates a random "salt", hashes the combined salt/password, then write
	  # the salt and password hash into the underlying table.

	  @password = password  # Save the value for use by attribute reader method

    salt = random_string(10)
    hash = Digest::SHA1.hexdigest(salt + password)
    
		self.password_salt = salt
		self.password_hash = hash
	end

	def password
	  # Pseudo-attribute returns the password set by password=, if available,
	  # or nil if no password is set; otherwise, returns the word "password" as
	  # a proxy for the real password (we could return the hash, but it's so
	  # long it would prevent the object from passing validation).
	  return @password if @password
		return 'password' if not self.password_hash.blank?
	end

	def password_is?(password)
	  # Returns true if the password given is the correct password for this user.
	  return Digest::SHA1.hexdigest(self.password_salt + password) == self.password_hash
	end

	def pretty_email_address
	  # Pseudo-attribute that returns a sendable email address, including
	  # the customer's name, if one exists.
	  # CAN WE EVER HAVE A CUSTOMER WITH AN EMAIL ADDRESS BUT NO NAME?
	  # DO WE NEED TO CHECK WHETHER EMAIL ADDRESS EXISTS?
	  customer = self.customer
	  if customer.first_name.blank?
	    return self.email_address
		else
		  return "#{customer.first_name} #{customer.last_name} <#{self.email_address}>"
	  end
	end

	###################################################################
	
	private

	def random_string( length, alphabet = RANDOM_ALPHABET )
    # Returns a string of specified length, composed of characters from
    # the specified alphabet
    # PROBLEM: This is actually declared in application.rb, but isn't
    # accessible from models; how can we have a utility method that's
    # usable by both models and controllers? Maybe put it in the "lib"
    # directory and "require" it?
    string = ''
    length.times { string << alphabet[ rand(alphabet.length) ] }
    return string
  end

end
