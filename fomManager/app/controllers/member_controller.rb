class MemberController < ApplicationController
	# The Member controller provides functions that are directly accessible
	# by customers. These function include creating a login account so
	# they can use fomManager, viewing their account history, changing
	# their password or account particulars, etc.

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
    @customer = User.find(session[:user_id]).customer
  end

  def update
  end
end
