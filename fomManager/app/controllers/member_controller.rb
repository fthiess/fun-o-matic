class MemberController < ApplicationController
	# The Member controller provides functions that are directly accessible
	# by customers. These function include creating a login account so
	# they can use fomManager, viewing their account history, changing
	# their password or account particulars, etc.
	
	layout 'application'

	before_filter :authorize_member

	def index
	  # Display customer account information and history
	  @customer = User.find(session[:user_id]).customer
	end

	def password
	  # Change a member's password
	  if request.get?
	    @user = User.find(session[:user_id])
		else
		  @user = User.find(session[:user_id])
		  if not @user.password_is?(params[:old_password])
		    @user.errors.add_to_base('Current password is incorrect')  # Because we can't hilite it--it's not a DB field
			else
			  @user.attributes = params[:user]
			  if @user.save
			    flash[:notice] = 'Password change successful'
			    flash[:notice_type] ='done'
			    AuthMailer.deliver_notice(@user)
			    redirect_to(:controller => 'player') # Temporary
				else
				  @user.password = @user.password_confirmation = ''
				end
			end
		end
	end

  def edit
    # Change account particulars
    @user = User.find(session[:user_id])
    @customer = @user.customer
  end

  def update
  	@user = User.find(params[:id])
  	@customer = @user.customer
    # This next isn't right--how do we validate BOTH models, and not let anything change
    # if EITHER fails? Nested transactions?  How do you manually rollback a transaction?
    # Besides, this is all unspeakably horrible--need to rethink!
    success = false
    if @customer.update_attributes(params[:customer])
      if not @customer.user.nil?
        if @customer.user.update_attributes(params[:user])
          success = true
        end
        success = false
      end
			success = true
    end
    if success
    	flash[:notice] = "Your information has been successfully updated."
			flash[:notice_type] = 'done'
			redirect_to session[:home]
    else
      render :action => 'edit'
    end
  end


	###################################################################
  # AJAX methods -- called from inside of webpages

  auto_complete_for :customer, :city
  auto_complete_for :customer, :school
  
end