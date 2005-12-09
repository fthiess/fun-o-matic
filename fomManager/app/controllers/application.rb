# Filters added to this controller will be run for all controllers in the application.
# Likewise, all the methods added will be available for all controllers.
class ApplicationController < ActionController::Base
  
  private

  # Authorization system: each controller whose use should be subject to
  # authorization declares a before_filter using one of the following
  # pre-set authority level checks. Higher levels always have access to
  # all controllers at their own level and lower, but not higher.
  
  def authorize_member
    authorize(10)
  end

  def authorize_employee
		authorize(20)
  end

  def authorize_manager
    authorize(30)
  end

  def authorize(min_priviledge)
    purge_expired_sessions
    # Check that user is logged in
		unless session[:user_id]
      flash[:notice]      = 'Please log in'
      flash[:notice_type] = 'warn'
      
      # Save request parameters so we can go where user wanted, after they login
      session[:jumpto] = request.parameters
      
      redirect_to(login_url)
      return false
    end

    # Check that user has sufficient priviledge level
    user = User.find(session[:user_id])
    unless user and user.priviledge_level >= min_priviledge
      flash[:notice] = 'You have insufficient priviledges to access that page'
      flash[:notice_type] = 'failed'
      redirect_to(:controller => 'auth', :action => 'auth_failure')
      return false
    end

    # Check that user is at same IP addresses they were on when they logged in
    unless session[:user_address] and session[:user_address] == request.remote_ip
      reset_session
      flash[:notice] = 'Authentication failure; you have been logged out.'
      flash[:notice_type] = 'failed'
      redirect_to(:controller => 'auth', action => 'auth_failure')
      return false
    end

    # Check that their session hasn't expired yet
    # This has been replaced by running purge_expired_sessions every time
    # we do an authorization check.
    #unless session[:expiration] and session[:expiration] > Time.now
      #reset_session
      #flash[:notice] = 'Your time limit has expired; please login again.'
      #flash[:notice_type] = 'info'
      #redirect_to(login_url)
    #end
    
    return true
  end

  ###################################################################
  # The following are copied verbatim from application_helper.rb.
  # How can we avoid this duplication? The problem is that these formatting
  # helpers are needed in BOTH views and controllers.
  
  def display_time(seconds)
	  # Displays a time measured in seconds at the equivalent hours:minutes.
	  # We can't use standard time functions, because the number of hours might
	  # be more than 24.
	  sign = seconds > -1 ? "+" : "-"
	  sign = "" if seconds == 0
	  hours = (seconds.abs / 3600).to_i
	  minutes = ((seconds.abs - 3600 * hours) / 60).to_i
	  
	  return '%s%d:%02d' % [sign, hours, minutes]
	end

	def color_time(text, time)
	  # Add a span around some text with its class set based on seconds remaining
	  spanclass = "time-gt15"
	  spanclass = "time-le15" if time <= 15.minutes
	  spanclass = "time-le5"  if time <= 5.minutes
	  spanclass = "time-le0"  if time <= 0

	  return "<span class=\"#{spanclass}\">#{text}</span>"
	end

	def display_date(date)
	  # Display a date in a standard format; just change the format in the code here
	  # to cause all date formats in the application to change.
		return if date.nil?
		return date.strftime("%Y-%b-%d %a %I:%M%p")
	end
	
	###################################################################
	# The "journalize" method was originally in the Player controller. When
	# add_time was moved from Player to Customer, it was moved here, so
	# both controllers could use it. It was then split in two temporarily
	# to facilitate getting the moved add_time action to work. We need
	# to refactor this back into a single method.
	
	def journalize_player(player, options={})
	  # Creates a journal entry
	  options.reverse_merge! :entry_type         => 'NOT SET',
	                         :customer_id        => player.customer_id,
	                         :payor_id           => player.payor_id,
                           :employee_id        => session[:user_id],
                           :time_balance_delta => 0,
                           :old_station        => player.station,
                           :new_station        => player.station,
                           :comments           => nil

    entry = JournalEntry.new(options)
		entry.save
	end
	
	def journalize_customer(customer, options={})
	  # Creates a journal entry
	  options.reverse_merge! :entry_type         => 'NOT SET',
	                         :customer_id        => customer.id,
	                         :payor_id           => customer.id,
                           :employee_id        => session[:user_id],
                           :time_balance_delta => 0,
                           :old_station        => nil,
                           :new_station        => nil,
                           :comments           => nil

    entry = JournalEntry.new(options)
		entry.save
	end
  
	###################################################################
	
	def get_time_to_add
    # Returns time, entered on form in hours and minutes, converted into seconds.
    hours = params[:date][:hour].to_i
    minutes = params[:date][:minute].to_i
    return 3600 * hours + 60 * minutes
  end
	
  ###################################################################
  
  def random_string( length, alphabet = RANDOM_ALPHABET )
    # Returns a string of specified length, composed of characters from
    # the specified alphabet
    string = ''
    length.times { string << alphabet[ rand(alphabet.length) ] }
    return string
  end

	def purge_expired_sessions
	  # Delete any old sessions; this is both for
	  # housekeeping (so we don't end up with thousands of records in the
	  # session table) and for security (to impose a limit on how long the
	  # application can be used before the user is automatically logged out).
	  # This only works if we are using the ActiveRecord session store.
	  ActiveRecord::Base.connection.delete(
	    "DELETE FROM sessions WHERE created_at < now() - #{SESSION_EXPIRE}")
	end
  
end