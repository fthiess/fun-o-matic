# Methods added to this helper will be available to all templates in the application.
module ApplicationHelper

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
  
end
