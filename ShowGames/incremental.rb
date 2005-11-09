#!/usr/bin/ruby

# Quickie program to read ShowGames log files and extract the number of
# minutes of use by hour of the week.
# F. Thiessen, 6 November 2005

require 'yaml'

#############################################################################
# CONFIGURATION

# Directory where log files are located
LOG_DIRECTORY = '/var/www/html/ShowGames'

# Specify log files to process.
# (We really ought to generate these on the fly from the setting of
# WINDOW, below).
LOG_FILES     = [
                  'usage_2005_8.csv',
                  'usage_2005_9.csv',
                  'usage_2005_10.csv',
                  'usage_2005_11.csv',
                ]

# ShowGames sampling interval in minutes (must be a float)
#SAMPLE_INTERVAL = 10.0  # We might need this someday for further analysis

# Specify the date/time range within those log files to consider. Data for this
# time window should be contained within the log files specified above.
# For best results, this date range should start on Sunday and end on Saturday.
# Also note that if no time is specified, midnight is assumed.
WINDOW = DateTime.parse('14 Aug 2005')..DateTime.parse('5 Nov 2005 23:59')

# Dates to skip; these will generally be school vacation days or other
# days when gamecenter traffic could be abnormal (including days right before
# a school vacation).
SKIP = [ '14 Aug 2005',
         '15 Aug 2005',
         ' 5 Sep 2005',
         '23 Sep 2005',
         '13 Oct 2005',
         '14 Oct 2005',
         '17 Oct 2005',
         '18 Oct 2005',
         '19 Oct 2005',
         '20 Oct 2005',
         '21 Oct 2005',
         ' 3 Nov 2005',
         ' 4 Nov 2005',
        ]
#############################################################################

# Initialize arrays holding dates to skip and holding number of data points
# we will have for each day of the week
skip_dates = {}
SKIP.each do |date|
  date_to_skip = DateTime.parse(date)
  skip_dates.update( date_to_skip => true )
end

# Load game signature data. These should be the same lists used by ShowGames
# and Hog, but since they are changing all the time, we need to run them again
# ourself, since ShowGames logs might contain records for processes that weren't
# on the "ignore" list at the time the log was made, but are now.
yaml_docs = []
File.open('incremental.yaml') do |yf|
  YAML.load_documents(yf) {|ydoc| yaml_docs << ydoc}
end
#GAME_SIGNATURES   = yaml_docs[0]  # We don't use this right now
IGNORE_SIGNATURES = yaml_docs[1]


# We'll store information in two arrays of hashes; in_use has one hash for
# each hour of the week (0..167), with each hash containing an entry for
# each PC in use for a 10 minute interval; the hash keys are strings in the form
# "<station>-<time>".
# Because ShowGames 1.x sometimes skips sampling intervals (because it's
# single-threaded and so sometimes doesn't finish a scan before the next scan
# is supposed to start), we have to actually count the number of samples we
# find for each hour of the week; "samples" therefore also has one hash
# for each hour of the week, but contains an entry for each date and time in
# which in-use PCs were found; count the entries and
# you know how many samples were found for that hour of the week.
# (Note: We can't use the syntax
#     in_use = Array.new(168, Hash.new)
# to initialize in_use because Array.new only evaluates Hash.new once, causing
# every hash in the array to be the same object. Ugh.
in_use  = Array.new
samples = Array.new
0.upto(167) do |i|
  in_use[i]  = Hash.new
  samples[i] = Hash.new
end

# Read and process the log files
for log_file in LOG_FILES do
  File.open(File.join(LOG_DIRECTORY, log_file), 'r') do |file|
    for line in file do
      if line =~ /^((?:\d+, ){6})Station (\d+), (.+)$/
        date_string  = $1
        station      = $2    # This is a string, not a number
        process_path = $3
        
        date_string =~ /^(\d\d\d\d), \d+, (\d+), (\d+), (\d+), (\d+), /
        date_check = DateTime.new($1.to_i, $2.to_i, $3.to_i)

        # Ignore if the date is outside our window, or one of the
        # dates we're supposed to skip
        next if not WINDOW.include?(date_check) or skip_dates[date_check]
        timestamp = DateTime.new($1.to_i, $2.to_i, $3.to_i, $4.to_i, $5.to_i)
        hour_of_week = 24 * timestamp.wday + timestamp.hour
        
        # Mark that we've seen a sample for this interval
        if not samples[hour_of_week][date_string]
          samples[hour_of_week].update(date_string => true)
        end
        
        # Ignore stations that aren't available for customer use
        next if process_path.match(/^(Inactive|Maintenance|Off|No Charge)/)
        
        # Ignore some generic stuff
        next if process_path.match(/\.(tmp|dat|scr|\d+)$/)
        
        # Convert process path into a "signature" (last 2 components of path)
        signature = process_path.downcase.sub(/.*\\(.*?\\.*?)$/, '\1')
        
        # Ignore anything on our ignore list
        next if IGNORE_SIGNATURES[signature]
        
        # Whew! Ok, mark the station in use for this sampling interval.
        # Multiple entries per station per interval will just overwrite each
        # other, so we end up with each hour's hash containing one entry
        # for each 10 minute period that each station was in use.
        key = station + "-" + timestamp.to_s
        in_use[hour_of_week].update(key => true)
        if timestamp.wday == 1
        end
      end
    end
  end
end

# Now output the data we've collected
in_use.each_index do |hour_of_week|
  day_of_week    = (hour_of_week / 24).to_i   # 0..6 with Sunday = 0
  hour_of_day    = hour_of_week % 24          # 0..23
  
  # The heart: average revenue-generating minutes of use for each hour
  # of the week
  hits          = in_use[hour_of_week].length.to_f
  samples_taken = samples[hour_of_week].length.to_f
  if samples_taken != 0.0
    avg_min_of_use = hits / samples_taken * 60.0
  else
    avg_min_of_use = 0.0
  end
  
  puts "#{Date::DAYNAMES[day_of_week]} #{hour_of_day}:00 #{avg_min_of_use} ( #{hits} #{samples_taken} )"
end
