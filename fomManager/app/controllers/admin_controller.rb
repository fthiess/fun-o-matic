class AdminController < ApplicationController
	# The Admin controller provides actions that only managers are allowed
	# to perform, such as setting user privilege levels, manipulating customer
	# records, etc.
	
	layout 'application'

	before_filter :authorize_manager
	
	def change_privilege
    @customer = Customer.find(params[:id])
    if @customer.has_user?
      @user = @customer.user
      if request.post?
        @user.privilege_level = params[:user][:privilege_level]  # Protected from bulk operations
        if @user.save
    	    flash[:notice] = "#{@customer.display_name} privilege successfully changed."
			    flash[:notice_type] = 'done'
			    redirect_to :grid_url
        else
          # Not sure how you could get here, but just in case. . .
      	  flash[:notice] = "Privilege change failed."
			    flash[:notice_type] = 'failed'
        end
      end
    else
      # Selected customer has no associated user--so no change allowed
      flash[:notice] = "#{@customer.full_name} has no login, so no privilege change is possible."
			flash[:notice_type] = 'failed'
			redirect_to :grid_url
    end
    
  end
  
end
