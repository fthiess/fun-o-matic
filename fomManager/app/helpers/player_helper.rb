module PlayerHelper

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
  	render :partial => 'customer_select',
  	       :object => send_selection_to,
  	       :locals => { :action => action }
  end

end
