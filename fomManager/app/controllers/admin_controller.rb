class AdminController < ApplicationController
	# The Admin controller provides actions that only managers are allowed
	# to perform, such as setting user priviledge levels, manipulating customer
	# records, etc.

	before_filter :authorize_manager
	
  def index
    list
    render :action => 'list'
  end

  def list
    @employee_pages, @employees = paginate :users, :per_page => 10
  end

  def show
    @employee = Employee.find(params[:id])
  end

  def new
    @employee = Employee.new
  end

  def create
    @employee = Employee.new(params[:employee])
    if @employee.save
      flash[:notice] = 'Employee was successfully created.'
      redirect_to :action => 'list'
    else
      render :action => 'new'
    end
  end

  def edit
    @employee = Employee.find(params[:id])
  end

  def update
    @employee = Employee.find(params[:id])
    if @employee.update_attributes(params[:employee])
      flash[:notice] = 'Employee was successfully updated.'
      redirect_to :action => 'show', :id => @employee
    else
      render :action => 'edit'
    end
  end

  def destroy
    Employee.find(params[:id]).destroy
    redirect_to :action => 'list'
  end
end
