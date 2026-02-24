class CreateFields < ActiveRecord::Migration[8.1]
  def change
    create_table :fields do |t|
      t.string :name
      t.decimal :area
      t.multi_polygon :shape, geographic: true, srid: 4326

      t.timestamps
    end
  end
end
