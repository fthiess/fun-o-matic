class AssetsController < ApplicationController
  def index
    list
    render :action => 'list'
  end

  def list
    @asset_pages, @assets = paginate :assets, :per_page => 10
  end

  def show
    @asset = Asset.find(params[:id])
  end

  def new
    @asset = Asset.new
  end

  def create
    @asset = Asset.new(params[:asset])
    if @asset.save
      flash[:notice] = 'Asset was successfully created.'
      redirect_to :action => 'list'
    else
      render :action => 'new'
    end
  end

  def edit
    @asset = Asset.find(params[:id])
  end

  def update
    @asset = Asset.find(params[:id])
    if @asset.update_attributes(params[:asset])
      flash[:notice] = 'Asset was successfully updated.'
      redirect_to :action => 'show', :id => @asset
    else
      render :action => 'edit'
    end
  end

  def destroy
    Asset.find(params[:id]).destroy
    redirect_to :action => 'list'
  end
end
