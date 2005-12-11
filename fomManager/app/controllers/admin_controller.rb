class AdminController < ApplicationController
	# The Admin controller provides actions that only managers are allowed
	# to perform, such as setting user priviledge levels, manipulating customer
	# records, etc.

	before_filter :authorize_manager
	
	def change_priviledge
    @customer = Customer.find(params[:id])
    @user = @customer.user
    if request.post?
      @user.priviledge_level = params[:user][:priviledge_level]  # Protected from bulk operations
      if @user.save
    	  flash[:notice] = "#{@customer.display_name} priviledge successfully changed."
			  flash[:notice_type] = 'done'
			  redirect_to :grid_url
      else
        # Not sure how you could get here, but just in case. . .
      	flash[:notice] = "Priviledge change failed."
			  flash[:notice_type] = 'failed'
      end
    end
  end
  
end
