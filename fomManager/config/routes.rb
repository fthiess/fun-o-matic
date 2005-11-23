ActionController::Routing::Routes.draw do |map|
  # Add your own custom routes here.
  # The priority is based upon order of creation: first created -> highest priority.
  
  # Here's a sample route:
  # map.connect 'products/:id', :controller => 'catalog', :action => 'view'
  # Keep in mind you can assign values other than :controller and :action

  # You can have the root of your site routed by hooking up '' 
  # -- just remember to delete public/index.html.
  map.grid '', :controller => "player", :action => "grid"  # TEMPORARY

  # Allow downloading Web Service WSDL as a file with an extension
  # instead of a file named 'wsdl'
  map.connect ':controller/service.wsdl', :action => 'wsdl'

  # Drag & Drop route; we need to know both WHO was dragged and WHERE he was dropped.
  map.connect 'player/grid_drop/:where/:id'

  # Authorization-related: these routes are mostly just for convienience
  map.login      'login',  :controller => 'auth', :action => 'login'
  map.logout     'logout', :controller => 'auth', :action => 'logout'
  map.activation 'activate/:code', :controller => 'auth', :action => 'activate'

  # Install the default route as the lowest priority.
  map.connect ':controller/:action/:id'
end
