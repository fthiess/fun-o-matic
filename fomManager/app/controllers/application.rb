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