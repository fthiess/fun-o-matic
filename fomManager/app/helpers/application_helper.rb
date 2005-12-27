# Methods added to this helper will be available to all templates in the application.
module ApplicationHelper
  
  def display_time(seconds)
	  # Displays a time measured in seconds at the equivalent hours:minutes.
	  # We can't use standard time functions, because the number of hours might
	  # be more than 24.
	  sign = seconds > -1 ? "+" : "-"
	  sign = "" if seconds == 0
	  hours = (seconds.abs / 3600).to_i
	  minutes = ((seconds.abs - 3600 * hours) / 60).to_i
	  
	  return '%s%d:%02d' % [sign, hours, minutes]
	end

	def color_time(text, time)
	  # Add a span around some text with its class set based on seconds remaining
	  spanclass = "time-gt15"
	  spanclass = "time-le15" if time <= 15.minutes
	  spanclass = "time-le5"  if time <= 5.minutes
	  spanclass = "time-le0"  if time <= 0

	  return "<span class=\"#{spanclass}\">#{text}</span>"
	end

	def display_date(date)
	  # Display a date in a standard format; just change the format in the code here
	  # to cause all date formats in the application to change.
		return if date.nil?
		return date.strftime("%Y-%b-%d %a %I:%M%p")
	end

	def display_alert(type, message)
	  # Returns HTML for use in flashes embedding an icon image in front of some text.
	  # Type determines icon to use (must all be 16x16 PNGs) and background color.
	  # This helper will generally be used from layouts.
	  return if message.blank?
	  if type.blank?
	    return message
		else
		  return "<div class=\"notice notice-#{type}\">" +
		  			 image_tag(type, :size => '16x16', :alt => '') +
		  			 "#{message}</div>"
		end
	end

	def focus(field_id)
	  # Set focus to the field on the page with the specified DOM id
	  javascript_tag( "Field.focus('#{field_id}')" )
	end
	
	def absolute_url(file)
    # Returns an absolute URL to a specified file in the application's
    # public directory. Used to provide a correct link to favicon.ico.
    return "#{request.protocol}#{request.host_with_port}/#{file}"
  end

  def customer_select(send_selection_to, action)
    # Reusable helper to render a customer selection "widget".
    # action is a javascript that is executed when the "select" button is pressend.
    # object is a either a URL to post to, or a field to fill.
    # There are 4 pieces to this widget:
    #   - This helper (just provides an easy API)
    #   - The customer_select partial (displays the widget)
    #   - The customer_search_auto method in PlayerController (does the search)
    #   - The customer_search_auto partial (displays search results)
    # It would be nice to find a way to package these pieces together, rather
    # than having them mixed in with unrelated Player stuff.
  	render :partial => 'shared/customer_select',
  	       :object => send_selection_to,
  	       :locals => { :action => action }
  end
  
	def error_messages_for_multiple(model_list, options = {})
	  # Clone of the Rails error_messages_for helper, except that it checks
	  # for errors across multiple models. The wording is generated using
	  # the assumption that the first model listed is the primary one.
	  options = options.symbolize_keys
    object = instance_variable_get("@#{object_name}")
    unless object.errors.empty?
    	content_tag("div",
	    	content_tag(
          options[:header_tag] || "h2",
          "#{pluralize(object.errors.count, "error")} prohibited this #{object_name.to_s.gsub("_", " ")} from being saved"
	    		) +
        content_tag("p", "There were problems with the following fields:") +
        content_tag("ul", object.errors.full_messages.collect { |msg| content_tag("li", msg) }),
        "id" => options[:id] || "errorExplanation", "class" => options[:class] || "errorExplanation"
    	)
    end
  end

	
end
