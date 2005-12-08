require 'metaphone'

class PlayerController < ApplicationController
	# The Player controller handles actions related to customers who are
	# currently checked in to the game center, including checking in and out,
	# adding time, changing station, etc.

	before_filter :authorize_employee

  def index
    list
    render :action => 'list'
  end

  def list
    # How can we sort this by name (in Customer) if players are listed on the same station?
    @player_pages, @players = paginate :player,
                                       :order_by => "station ASC",
    																	 :per_page => 20
  end
  
  def show
    @player = Player.find(params[:id])
  end

  ###################################################################
  # Grid display and operations
  
  def grid
    # "grid" is the equivalent of "list", except that list displays a textual
    # interface, and "grid" displays a GUI.
    
    # Create a hash that lets us index players by the station they are on
    @seat = {}
    @no_station = []
    Player.find_all.each do |player|
      if player.station == 0
        @no_station << player
      else
        @seat[player.station] = player
      end
    end
    render :layout => 'player_grid'  # Special layout includes meta "refresh"
  end

  def render_player
    # Called via AJAX to re-render a player into a grid cell after they move.
    player = Player.find(params[:id])
    render :partial => 'person', :locals => { :player => player }
  end
  
  
  ###################################################################
	# Action Select methods (experimental)
  
	def action_select
		@priviledge_level = session[:priviledge_level]
  	return if request.get?

		# POST
		# WORK NEEDED: Not happy with how this is coded; if you change the
		# button label in the view, this breaks because it relies on the text
		# in the button being sent back. Maybe better to set up something
		# like a dispatch table that is shared by the view and the controller?
		method = params[:commit]
		id = params[:id]
		if not id
			flash[:notice] = "No customer selected."
			flash[:notice_type] = 'failed'
			render :action => 'action_select'
		else
			@customer = Customer.find(id)
    	
			if method == 'Check-In'
				render :action => 'checkin_form'  # Would rather use redirect_to
			elsif method == 'Show'
        redirect_to :controller => 'customer', :action => 'show', :id => id
			elsif method == 'Add Time'
			elsif method == 'Transfer'
			elsif method == 'Correct Balance'
			elsif method == 'Merge'
			elsif method == 'Priviledges'
			elsif method == 'Ban'
			elsif method == 'Delete'
			else
				flash[:notice] = "Invalid action: #{method}"
				flash[:notice_type] = 'failed'
			end
		end
	end
  
	###################################################################
	# Check-in methods
	
	def checkin_select
		# Just render checkin_select if accessed via GET
  	return if request.get?
  	
  	# If accessed via POST then user has already selected a customer
  	@customer = Customer.find(params[:id])
  	if @customer.banned_on?
      flash[:notice] = "Not checked in: #{@customer.full_name} is banned."
      flash[:notice_type] = 'failed'
      redirect_to grid_url
    else
  		render :action => 'checkin_form'
		end
	end

  def checkin
		# Create a Player object for the customer
    @customer = Customer.find(params[:id])
    if @customer.banned_on?
      flash[:notice] = "Not checked in: #{@customer.full_name} is banned."
      flash[:notice_type] = 'failed'
      redirect_to grid_url
    else
      @payor = Customer.find(params[:payor])     # Set to default_payor in form
      @player = Player.new( :customer    => @customer,
                            :check_in_on => Time.now,       # had .int on Time.now, but doesn't work
                            :payor       => @payor,
                            :station     => 0,
                            :comments    => params[:player][:comments] )
      if not @player.save
        # We don't know what the problem was! We're assuming it was a duplicate record.
        flash[:notice] = "Customer is already checked-in; can't check-in again."
        flash[:notice_type] = 'warn'
        redirect_to :action => grid_url
      else
        # If the customer added time to their account, journal it and add to account
        time_delta = get_time_to_add()
        if time_delta != 0
          @player.payor.time_balance += time_delta
          @player.payor.save
        end

        # This creates a journal entry at check-in, even if we're not adding time
			  journalize( @player, :entry_type         => 'check_in',
    	                       :time_balance_delta => time_delta,
		                         :comments           => params[:player][:comments] )  # Player comments at check-in
    
			  flash[:notice] ="Customer #{@customer.display_name} checked in."
			  flash[:notice_type] = 'done'
        redirect_to grid_url
      end
    end
  end

  def checkin_anon
    # Check-in an anonymous player; just display the form.
  end

  def checkin_anon_now
    # Create a customer instance for the anonymous customer
    @customer = Customer.new( :is_anonymous => 1,  # for some reason this isn't working
                              :last_name    => '(anonymous)',
                              :first_name   => params[:customer][:first_name],
                              :mailing_list => 0,
                              :time_balance => 0 )
    @customer.is_anonymous = true  # This DOES work--why can't we set it above?
    @customer.save

		# Create a Player for the customer
    @player = Player.new( :customer    => @customer,
                          :check_in_on => Time.now,                    # had .int on Time.now, but doesn't work
                          :payor       => @customer,
                          :station     => 0,
                          :comments    => params[:player][:comments] )
    if not @player.save
      # We don't know what the problem was! We're assuming it was a duplicate record.
      flash[:notice] = "Customer is already checked-in; can't check-in again."
      flash[:notice_type] = 'warn'
      redirect_to :action => 'list'
    else
      # If the customer added time to their account, journal it and add to account
      time_delta = get_time_to_add()
      if time_delta != 0
        @player.payor.time_balance += time_delta
        @player.payor.save
      end

      # This creates a journal entry at check-in, even if we're not adding time
    	journalize( @player, :entry_type         => 'check_in',
    	                     :time_balance_delta => time_delta,
		                       :comments           =>  params[:player][:comments] )  # Player comments at check-in
    	
			flash[:notice] ="Anonymous customer #{@customer.display_name} checked in."
			flash[:notice_type] = 'done'
			redirect_to grid_url
		end
  end
  
  ###################################################################

  def checkout
  	player_id = params[:id].split("_")[-1]
		@player = Player.find(player_id)
		payor = @player.payor
		time_delta = @player.check_in_on - Time.now  # Negative means time used; had .int on Time.now, but doesn't work
		@time_remaining = payor.time_balance + time_delta
		
    #if request.post? or @time_remaining < 5.minutes
    if true       # Temporary until we decide if we want to do check out xfers
      # It's either a POST or customers has nothing left to
      # transfer, so complete the checkout.
		  @customer = @player.customer
      payor.update_attribute(:time_balance, @time_remaining)

		  journalize( @player, :entry_type         => 'check_out',
		                       :time_balance_delta => time_delta,
		                       :new_station        => 0,
		                       :comments           => @player.comments )

		  @player.destroy

		  total_time_remaining = payor.total_time_remaining
		  flash[:notice] = '%s checked out; time remaining in charged account: %s' %
										   [ @customer.display_name,
										     color_time(display_time(total_time_remaining), total_time_remaining) ]
		  flash[:notice_type] = 'done'
		  if @customer.is_anonymous?
		    @customer.update_attribute(:disabled_on, Time.now)
		  end
		  redirect_to grid_url
    end
	end

	###################################################################
	
  def add_time
    # We can be called normally ("add_time/17"), or by Javascript on the
    # grid ("add_time/player_17"), so this turns everything into a player id
    player_id = params[:id].split("_")[-1]
    @player = Player.find(player_id)
    
    if request.get?
      # Come here if it's a GET--just display the dialog page
      @customer = @player.customer   
      @time_remaining = @customer.total_time_remaining
    else
      # Come here if it's a POST--go ahead and add the time
      
      # Should we change player comments?
    
		  # If the customer added time to their account, journal it and add to account
		  time_delta = get_time_to_add()
		  if time_delta != 0
			  @player.payor.time_balance += time_delta
			  @player.payor.save

			  journalize( @player, :entry_type         => 'add_time',
		                         :time_balance_delta => time_delta,
		                         :comments           => params[:player][:comments] )

			  flash[:notice] =  "Time added to account of #{@player.payor.display_name}."
			  flash[:notice_type] = 'done'
        redirect_to grid_url
      end
		end
  end
  
  ###################################################################

  def transfer
    @player = Player.find(params[:id])
    @payor = @player.payor
    @time_remaining = @payor.time_balance - (Time.now - @player.check_in_on)
  end

  ###################################################################
  
  def convert
    @player = Player.find(params[:id])
    @customer = @player.customer
    render :template => 'customer/edit'
  end

  def convert_now
    
  end

  
  ###################################################################
  # AJAX methods -- called from inside of webpages
  
  in_place_edit_for :player, :comments

  def auto_customer_search
    # Used for generic customer search; returns HTML partial that fills in
    # a selection box based on search type (set by radio buttons) and name
    # filled in thus far in a text box.
    # NOTE: We use outer joins in these queries because while we want
    # the combined records from customers and users, we want to be sure to
    # get records from customers for which there is no corresponding user
    # record.
    @search_type = params[:search_type]
    name = params[:name].downcase
    if not params[:name].blank?  # Otherwise blank lists everyone
      if @search_type == "login_name"
        @matches = Customer.find(
           :all,
           :joins      => "AS c LEFT JOIN users AS u ON u.customer_id = c.id",
           :conditions => [ "LOWER(u.login_name) LIKE ?
                               AND c.disabled_on IS NULL
                               AND c.is_anonymous = 0",
                            name + "%" ],
           :order      => "u.login_name ASC",
           :limit      => 10)
      elsif @search_type == "last_name"
		    @matches = Customer.find(
           :all,
				   :conditions => [ "(LOWER(last_name_metaphone) LIKE ? OR
                              LOWER(last_name) LIKE ?)
															  AND disabled_on IS NULL
															  AND is_anonymous = 0",
													  "%" + Metaphone::metaphone_word(name) + "%",
														name + "%" ],
					 :order      => "last_name ASC",
					 :limit      => 10)
		  elsif @search_type == "first_name"
		    @matches = Customer.find(
           :all,
				   :conditions => [ "(LOWER(first_name_metaphone) LIKE ? OR
                              LOWER(first_name) LIKE ?)
															  AND disabled_on IS NULL
															  AND is_anonymous = 0",
													  "%" + Metaphone::metaphone_word(name) + "%",
														name + "%" ],
					 :order      => "first_name ASC",
					 :limit      => 10)
		  elsif @search_type == "tags"
		    @matches = Customer.find_tagged_with(
           :all => name,
				   :conditions => "disabled_on IS NULL AND is_anonymous = 0",
					 :order      => "last_name ASC",
					 :limit      => 10)
      end
      render :partial => 'shared/customer_search_auto'
    end
  end
  
  def station
    # Return an HTML partial displaying the contents of a station or
    # the no-station bin (station 0)
    players = Player.find_all_by_station(params[:id])
    render :partial => 'nostation', :locals => { :no_station => players }
  end

	def grid_drop
    # Called when a player icon is dropped on a grid square to change their station
    # NEED SOME ERROR CHECKING HERE! Not just for security, but also in case
    # a second user has changed the state from what's shown in the browser.
    # Some other outstanding issues:
    # 1. Change CSS for bin so time shows up on same line?
    # 2. Check that we're not dropping player on same station they start from
    player_id = params[:id].split("_")[1]   # Get record ID from DOM ID
    player = Player.find(player_id)         # player object who's icon is being dragged
    start_station = player.station          # where the icon was picked up
    end_station = params[:where].to_i       # where the icon was dragged and dropped to

    # If the station we're moving to is already occupied, move the occupant to the bin
    if end_station != 0
      occupant = Player.find_by_station(end_station)
      if occupant
        occupant.update_attributes(:station => 0)
				journalize( occupant, :entry_type  => 'move',
									            :old_station => end_station,
									            :new_station => 0 )
      end
    end

    # Move the player to the new station
    player.update_attributes(:station => end_station)

    # Journal the change
		journalize( player, :entry_type  => 'move',
		                    :old_station => start_station,
		                    :new_station => end_station )
		
    # Determine the correct partial template to send back to the AJAX requestor and send it
    if end_station == 0
      @no_station = Player.find_all_by_station(0)
      render :partial => 'nostation', :locals => { :no_station => @no_station }
    else
      render :partial => 'move_person', :locals => { :player => player,
                                                     :old_station => start_station,
                                                     :bumped => occupant }
    end
  end

  
  ###################################################################
  # Utility methods
  
  private

  def get_time_to_add
    # Returns time, entered on form in hours and minutes, converted into seconds.
    hours = @params[:date][:hour].to_i
    minutes = @params[:date][:minute].to_i
    return 3600 * hours + 60 * minutes
  end

	def journalize(player, options={})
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
  
end

