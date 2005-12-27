class AuthController < ApplicationController
	# The auth controller handles the authentication interface: logins, logouts,
	# password resets, etc. These are in their own controller because they are
	# the only actions that can be accomplished without being authenticated.
	
	layout 'application'

	def login
	  # WORK NEEDED: This is getting really busy; can we simplify?
	  if request.get?
	    self.logout if session[:user_id]
		else
		  # Come here for POST--users filled in form and submitted it
		  purge_expired_accounts  # So we don't need to check if activation code has expired
		  @user = User.find_by_login_name(params[:login_name])
		  if @user and @user.password_is?(params[:password]) and not @user.customer.disabled_on?
		    if @user.activation_code?
		      flash[:notice] = 'Your account has not been activated; login failed.'
			  	flash[:notice_type] = 'failed'
			  	render :action => 'not_activated'
			  	return
				else
		      jumpto = session[:jumpto]
		      reset_session                   # To block session fixation attacks
		      session[:user_id]      = @user.id
		      session[:user_address] = request.remote_ip
		      session[:expiration]   = Time.now + SESSION_EXPIRE  # OBSOLETE
		    
		      # Establish "home" page and menu based on authority level
		      # WORK NEEDED: This ought to be configured from environment.rb
		      session[:privilege_level] = @user.privilege_level
		      if @user.privilege_level < 20      # User is a member
		        session[:home] = {:controller => 'member'}
				  elsif @user.privilege_level < 30   # User is an employee
				    session[:home] = {:controller => 'player', :action => 'grid'}
				  else                               # User is a manager
				    session[:home] = {:controller => 'player', :action => 'grid'}
				  end

				  @user.last_login_on   = Time.now
				  @user.last_ip_address = request.remote_ip
				  @user.save
				
		      flash[:notice] = "You are now logged in as #{@user.login_name}"
		      flash[:notice_type] = 'done'
		      # WORK NEEDED: This needs to route people to the change password
		      # page if they logged in with a temporary password.
		      if jumpto
		        redirect_to jumpto
	        else
				    redirect_to session[:home]
				  end
		    end
        
			else
			  flash[:notice] = 'Invalid user/password combination'
			  flash[:notice_type] = 'failed'
		  end
	  end
	end
	
	def logout
    reset_session
    flash[:notice] = "You are now logged out"
    flash[:notice_type] = 'done'
    redirect_to login_url
  end

  def reset
    # Reset a member's password and mail the new password to them
    if request.post?
      purge_expired_accounts       # So we don't need to check if code has expired
      @user = User.find_by_login_name(params[:login_name])
      if @user
        if @user.activation_code?
		      flash[:notice] = 'Your account has not been activated; login failed.'
			  	flash[:notice_type] = 'failed'
			  	render :action => 'not_activated'
			  	return
			  end
        # Generate a random password
        temporary_password = random_string(7)
        @user.password = temporary_password
        #logger.silence {user.save}  # Silence logging so password isn't recorded
        @user.save
        
        AuthMailer.deliver_reset( @user,
                                  temporary_password,
                                  request.remote_ip,
                                  login_url )

        flash[:notice] = "Your password has been reset."
        flash[:notice_type] = 'done'
        render :action => 'reset_complete'
      else
        flash[:notice] = "There is no such user name."
        flash[:notice_type] = 'failed'
      end
  	end
  end

  def new
    # Create a new login account
    purge_expired_accounts      # So they can try again if their code has expired
	  if request.get?
	    @customer = Customer.new
	    @user     = User.new
		else
		  # We get here if user did a POST
      @customer = Customer.new(params[:customer])
      @user = User.new(params[:user])
      @customer.user = @user

      # Pick a random activation code; the "until" insures it is unique
      activation_code = random_string(10) until not User.find_by_activation_code(activation_code)
      @user.activation_code = activation_code
      
      if @customer.save        # Also saves associated User object
        flash[:notice] = "Account \"#{@user.login_name}\" was successfully created."
        flash[:notice_type] = 'done'

        AuthMailer.deliver_activate( @user,
                                     request.remote_ip,
                                     activation_url(:code => activation_code) )
        
        render :action => 'new_complete'
      end
		end
	end

	def activate
	  # Process a member activation request, when they click on the link emailed
	  # to them by the "new" action
	  purge_expired_accounts       # So we don't need to check if code has expired
	  activation_code = params[:code]
	  @user = User.find_by_activation_code(activation_code)  # DO WE REALLY WANT TO CALL THE COLUMN THAT?
	  if @user
			# Everything's cool, activate the account!
			@user.activation_code = nil
			@user.save
	      
			flash[:notice] = "Your account has been activated!"
			flash[:notice_type] = 'done'
		else
		  # No such activation code
		  flash[:notice] = "Activation failed."
		  flash[:notice_type] = 'failed'
		  render :action => 'activate_failure'
	  end
	end

	###################################################################
  # AJAX methods -- called from inside of webpages

  auto_complete_for :customer, :city
  auto_complete_for :customer, :school
  

	###################################################################
	# Utility methods
	
	private
	
	def purge_expired_accounts
	  # Delete any accounts that have not been activated, and are past
	  # their expiration time. Note that this finds the expired user objects,
	  # then destroys their associated customers; we rely on dependencies set
	  # up in ActiveRecord (and perhaps foreign key constraints in the DBMS)
	  # to delete the user objects. IMPORTANT: We are assuming here there is no
	  # way a non-activated account could generate any associated journal entries.
	  expired = User.find(:all,
	                      :conditions => ["activation_code IS NOT NULL
	                                       AND created_on < ?",
	                                       Time.now - ACTIVATION_TIME_LIMIT])
	  expired.each {|user| user.customer.destroy}
	end
	
end