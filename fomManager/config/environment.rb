# Be sure to restart your webserver when you modify this file.

# Uncomment below to force Rails into production mode
# (Use only when you can't set environment variables through your web/app server)
# ENV['RAILS_ENV'] = 'production'

# Bootstrap the Rails environment, frameworks, and default configuration
require File.join(File.dirname(__FILE__), 'boot')

Rails::Initializer.run do |config|
  # Skip frameworks you're not going to use
  # config.frameworks -= [ :action_web_service, :action_mailer ]

  # Add additional load paths for your own custom dirs
  # config.load_paths += %W( #{RAILS_ROOT}/app/services )

  # Force all environments to use the same logger level 
  # (by default production uses :info, the others :debug)
  # config.log_level = :debug

  # Use the database for sessions instead of the file system
  # (create the session table with 'rake create_sessions_table')
  # config.action_controller.session_store = :active_record_store
  config.action_controller.session_store = :active_record_store

  # Enable page/fragment caching by setting a file-based store
  # (remember to create the caching directory and make it readable to the application)
  # config.action_controller.fragment_cache_store = :file_store, "#{RAILS_ROOT}/cache"

  # Activate observers that should always be running
  # config.active_record.observers = :cacher, :garbage_collector

  # Make Active Record use UTC-base instead of local time
  # config.active_record.default_timezone = :utc
  
  # Use Active Record's schema dumper instead of SQL when creating the test database
  # (enables use of different database adapters for development and test environments)
  # config.active_record.schema_format = :ruby

  # See Rails::Configuration for more options

  config.active_record.colorize_logging = false
  
  # Slight performance gain by only loading the database adaptor we're
  # going to use.
  # http://railsexpress.de/blog/articles/2005/11/29/dont-load-stuff-you-dont-need
  # This appears to be the correct way to do this, but generates an "already
  # initialized constant" warning--see Rails bug #2346. Don't use until fixed.
  #config.connection_adapters = %w(mysql)

  config.action_mailer.delivery_method = :smtp
  config.action_mailer.raise_delivery_errors = false
  config.action_mailer.server_settings = {
		:address        => "smtp.cyberscapearena.com",
		:port           => 25,
		:domain         => "cyberscapearena.com",        # Name of local machine
		:authentication => :plain,
		:user_name      => "clipboard",                  # For testing only
		:password       => "CHANGE_ME",
	}
end

# Add new inflection rules using the following format 
# (all these examples are active by default):
# Inflector.inflections do |inflect|
#   inflect.plural /^(ox)$/i, '\1en'
#   inflect.singular /^(ox)en/i, '\1'
#   inflect.irregular 'person', 'people'
#   inflect.uncountable %w( fish sheep )
# end

require_gem 'acts_as_taggable'   # See about making this into a plugin, later


# Include your application configuration below

# Layout of game stations in game center. This is a 2D grid with positive
# integer being the station number, and zero being grid positions with
# no station.
GRID = [
    [ 1,  0,  0,  0],
    [ 2,  9, 16, 23],
    [ 3, 10, 17, 24],
    [ 4, 11, 18,  0],
    [ 5, 12, 19, 25],
    [ 6, 13, 20, 26],
    [ 7, 14, 21,  0],
    [ 8, 15, 22, 27],
    ]

# Data on stations in game center (note that station '0' can not be used)
# [0] = station name, [1] = IP address, [2] = MAC address
STATION_INFO = [
            [],               # No station 0
            ['Cyber-01', '66.80.219.161', '00:20:ED:71:15:E7'],
            ['Cyber-02', '66.80.219.162', '00:20:ED:67:3F:CC'],
            ['Cyber-03', '66.80.219.163', '00:20:ED:71:21:57'],
            ['Cyber-04', '66.80.219.164', '00:20:ED:6F:55:FF'],
            ['Cyber-05', '66.80.219.165', '00:20:ED:75:DA:55'],
            ['Cyber-06', '66.80.219.166', '00:20:ED:71:21:56'],
            ['Cyber-07', '66.80.219.167', '00:20:ED:71:15:E5'],
            ['Cyber-08', '66.80.219.168', '00:20:ED:77:0A:33'],
            ['Cyber-09', '66.80.219.169', '00:20:ED:72:64:85'],
            ['Cyber-10', '66.80.219.170', '00:20:ED:6F:CF:A9'],
            ['Cyber-11', '66.80.219.171', '00:20:ED:77:0A:48'],
            ['Cyber-12', '66.80.219.172', '00:20:ED:6F:6A:21'],
            ['Cyber-13', '66.80.219.173', '00:20:ED:77:05:E3'],
            ['Cyber-14', '66.80.219.174', '00:20:ED:71:15:F2'],
            ['Cyber-15', '66.80.219.175', '00:20:ED:71:21:55'],
            ['Cyber-16', '66.80.219.176', '00:20:ED:6F:CF:A8'],
            ['Cyber-17', '66.80.219.177', '00:20:ED:71:21:5C'],
            ['Cyber-18', '66.80.219.178', '00:04:5A:8D:05:8F'],
            ['Cyber-19', '66.80.219.179', '00:20:ED:75:DA:4B'],
            ['Cyber-20', '66.80.219.180', '00:20:ED:71:21:5E'],
            ['Cyber-21', '66.80.219.181', '00:20:ED:75:DA:45'],
            ['Cyber-22', '66.80.219.182', '00:20:ED:6A:1A:DA'],
            ['Cyber-23', '66.80.219.183', '00:20:ED:77:0A:2B'],
            ['Cyber-24', '66.80.219.184', '00:20:ED:6F:56:01'],
            ['Cyber-25', '66.80.219.185', '00:20:ED:71:21:4D'],
            ['Cyber-26', '66.80.219.186', '00:20:ED:71:15:E6'],
            ['Cyber-27', '66.80.219.187', '00:20:ED:71:15:E8'],
]

# Read "bad" words into an array constant; used by auth controller
BAD_WORDS_FILE = File.join(File.dirname(__FILE__), 'bad_words.txt')
bad_words = []
File.open(BAD_WORDS_FILE, 'r') do |file|
  file.each_line {|word| bad_words << word.strip}
end
BAD_WORDS = bad_words

# Contact information to use in automatically-generated emails
CAFE_NAME    = 'Cyberscape Arena'
CAFE_EMAIL   = 'info@cyberscapearena.com'
CAFE_WEBSITE = 'cyberscapearena.com'
CAFE_LOGO    = 'cafe_logo.png'

SESSION_EXPIRE        = 12.hours           # Maximum lifetime of a session
RANDOM_ALPHABET       = ('a'..'z').to_a + ('0'..'9').to_a  # For passwords, etc.
ACTIVATION_TIME_LIMIT = 24.hours   # After which unactivated accounts are deleted

UNSUBSCRIBE_SALT      = 'CHANGE_ME'  # Something random, but unchanging

GRID_REFRESH = 5.minutes  # How frequently grid display will auto-refresh

# Menus displayed across the top of each page; the keys in this hash are
# the priviledge level for which each menu will be displayed. The arrays for
# each menu item are the parameters that will be fed to the link_to helper.
MENUS = {10 => [['Home', {:controller => 'member'}],
                ['Account History', {:action => 'edit'}],
                ['Change My Info', {:controller => 'member', :action => 'edit'}],
                ['Change My Password', {:controller => 'member', :action => 'password'}],
                ['Log Out', {:controller => 'logout'}],
                ],
         20 => [['Grid', {:controller => 'player', :action => 'grid'}],
                ['Cust Action', {:controller => 'player', :action => 'action_select'}],
                #['Cust Checkin', {:controller => 'player', :action => 'checkin_select'}],
                ['Check-In Anon', {:controller => 'player', :action => 'checkin_anon'}],
                ['New Cust', {:controller => 'customer', :action => 'new'}],
                ['Cust List', {:controller => 'customer', :action => 'list'}],
                ['Change My Info', {:controller => 'member', :action => 'edit'}],
                ['Change My Password', {:controller => 'member', :action => 'password'}],
                ['Log Out', {:controller => 'logout'}],
                ],
         30 => [['Grid', {:controller => 'player', :action => 'grid'}],
                ['Cust Action', {:controller => 'player', :action => 'action_select'}],
                #['Cust Checkin', {:controller => 'player', :action => 'checkin_select'}],
                ['Check-In Anon', {:controller => 'player', :action => 'checkin_anon'}],
                ['New Cust', {:controller => 'customer', :action => 'new'}],
                ['Cust List', {:controller => 'customer', :action => 'list'}],
                ['Change My Info', {:controller => 'member', :action => 'edit'}],
                ['Change My Password', {:controller => 'member', :action => 'password'}],
                ['Log Out', {:controller => 'logout'}],
                ],
       }

