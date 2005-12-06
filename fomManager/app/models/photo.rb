class Photo < ActiveRecord::Base
  # This model class just contains photos of customers represented by
  # Customer objects. We put customer photos in a model separate from
  # Customer for performance reasons--that way we can do all the
  # manipulations on Customer we want without having to move big image
  # binaries around, unless we really want them.

  # Table's so simple we share the primary and foreign key
  set_primary_key 'customer_id'
  
  belongs_to :Customer

  validates_format_of :content_type, :with => /^image/

  
  def picture=(photo_field)
    # Takes an uploaded picture, parses out it's type and image data
    # and saves them.
    self.content_type = photo_field.content_type.chomp
    self.image = photo_field.read
  end

end
