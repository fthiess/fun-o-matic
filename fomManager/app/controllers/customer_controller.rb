class CustomerController < ApplicationController
	# The Customer controller handles actions related to the Customer model

	layout 'application'
	
	before_filter :authorize_employee

  def index
    list
    render :action => 'list'
  end

  def list
    # We used to have ""login_name ASC" as a sort criteria, but now it's in a different table
    @customer_pages, @customers = paginate :customer,
                                           :conditions => "disabled_on IS NULL AND is_anonymous = 0",
                                           :order_by => "last_name, first_name ASC",
    																			 :per_page => 20
  end

  def show
    # Show customer information.
    @customer = Customer.find(params[:id])
    @user = @customer.user
    if @user.nil?
    	@default_payor_id   = 0
    	@default_payor_name = 'Self'
    else
    	@default_payor_id   = @customer.default_payor.id
    	@default_payor_name = @customer.default_payor.display_name
    end
  end

  def history_player
    # Display the history of actions by this player. The "id" parameter for this
    # action can either be a customer id number, or it can be a string of the
    # form "player_##", where "##" is a player id number. The later form is
    # used when invoking this action from Javascript on the grid display.
    if params[:id].starts_with?('player_')
    	player_id = params[:id].split("_")[-1]
    	@customer = Player.find(player_id).customer
		else
    	@customer = Customer.find(params[:id])
    end
    
    @journal_entries = JournalEntry.find(:all,
                                         :conditions => [ "customer_id LIKE ?", @customer.id],
                                         :order => "created_on ASC")
    @alt_view = "Payor"
    @alt_action = :history_payor
    render :action => 'history'
  end

  def history_payor
    # Display the history of actions charged to this player
   	@customer = Customer.find(params[:id])
    @journal_entries = JournalEntry.find(:all,
                                         :conditions => [ "payor_id LIKE ?", @customer.id],
                                         :order => "created_on ASC")
    @alt_view = "Player"
    @alt_action = :history_player
    render :action => 'history'
  end

  def new
    @customer = Customer.new
    @default_payor_name = 'Self'
    @default_payor_id = 0
  end

  def create
    @customer = Customer.new(params[:customer])
    @customer.mailing_list = 0
    @customer.time_balance = 0
    if params[:payor] != 0
    	@customer.default_payor_id = params[:payor]
  	end
  	
    if @customer.save
      flash[:notice] = "#{@customer.display_name} successfully created."
      flash[:notice_type] = 'done'
      redirect_to :grid_url
    else
      render :action => 'new'
    end
  end

  def edit
    @customer = Customer.find(params[:id])
    @user = @customer.user
		if @user.nil?
    	@default_payor_id   = 0
    	@default_payor_name = 'Self'
    else
    	@default_payor_id   = @customer.default_payor.id
    	@default_payor_name = @customer.default_payor.display_name
    end
  end
  
	def update
    @customer = Customer.find(params[:id])
    # This next isn't right--how do we validate BOTH models, and not let anything change
    # if EITHER fails? Nested transactions?  How do you manually rollback a transaction?
    # Besides, this is all unspeakably horrible--need to rethink!
    params[:customer][:default_payor_id] = params[:payor]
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
    	flash[:notice] = "#{@customer.display_name} successfully updated."
			flash[:notice_type] = 'done'
			redirect_to :action => 'show', :id => @customer
    else
      render :action => 'edit'
    end
  end
  
  ###################################################################
	
  def add_time
    # We can be called normally ("add_time/5") to add time to a given
    # customer ID, or by Javascript on the grid ("add_time/player_17") to
    # add time to a player ID.
    if params[:id].starts_with?('player_')
      # Adding time to a player's payor's account
    	player_id = params[:id].split("_")[-1]
    	@player = Player.find(player_id)
    	@customer = @player.customer
    	@payor = @player.payor   # Add time to designated payor
    	@time_remaining = @payor.total_time_remaining
    else
      # Adding time to a customer's own account
      @customer = Customer.find(params[:id])
      @payor = @customer       # Add time to own account (is this what we want?)
      @time_remaining = @customer.total_time_remaining
    end

    if request.post?
      # Come here if it's a POST--go ahead and add the time; if it was a
      # GET, just drop through and display the form
      
      # Should we change player comments?
    
		  # If the customer added time to their account, journal it and add to account
		  time_delta = get_time_to_add()
		  if time_delta != 0
			  @payor.time_balance += time_delta
			  @payor.save

			  journalize_customer( @customer, :entry_type         => 'add_time',
		                                    :time_balance_delta => time_delta,
		                                    :comments           => params[:player][:comments] )

			  flash[:notice] =  "Time added to account of #{@payor.display_name}."
			  flash[:notice_type] = 'done'
        redirect_to grid_url
      end
		end
  end

  ###################################################################
  
  def photo
    # Display a customer photo stored in the database
    photo = Photo.find(params['id'])
    send_data photo.image,
              :type        => photo.content_type,
              :disposition => 'inline'
 	end

  ###################################################################
  # AJAX methods -- called from inside of webpages
  
  in_place_edit_for :customer, :comments
  auto_complete_for :customer, :city
  auto_complete_for :customer, :school

  
end