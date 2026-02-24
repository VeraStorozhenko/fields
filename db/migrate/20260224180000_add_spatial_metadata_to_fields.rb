class AddSpatialMetadataToFields < ActiveRecord::Migration[8.1]
  def change
    add_column :fields, :center_lat, :decimal, precision: 10, scale: 6
    add_column :fields, :center_lng, :decimal, precision: 10, scale: 6
    add_column :fields, :bbox, :jsonb
  end
end
