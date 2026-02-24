require "test_helper"

class FieldTest < ActiveSupport::TestCase
  test "saves polygon geojson as multipolygon and computes area" do
    field = Field.create!(
      name: "Plot A",
      shape: polygon_geojson(
        [[30.0, 50.0], [30.0, 50.01], [30.01, 50.01], [30.01, 50.0], [30.0, 50.0]]
      )
    )

    assert field.shape.present?
    assert_equal RGeo::Feature::MultiPolygon, field.shape.geometry_type
    assert_not_nil field.area
    assert_operator field.area.to_f, :>, 0.0
    assert_not_nil field.center_lat
    assert_not_nil field.center_lng
    assert_kind_of Hash, field.bbox
    assert field.bbox["min_lng"].present?
    assert field.bbox["max_lng"].present?
  end

  test "is invalid with malformed geojson" do
    field = Field.new(name: "Broken", shape: "{invalid json}")

    assert_not field.valid?
    assert_includes field.errors[:shape], "must be valid GeoJSON or WKT"
  end

  test "accepts polygon wkt and normalizes it to multipolygon" do
    field = Field.create!(
      name: "WKT Plot",
      shape: "POLYGON((30 50, 30 50.01, 30.01 50.01, 30.01 50, 30 50))"
    )

    assert_equal RGeo::Feature::MultiPolygon, field.shape.geometry_type
    assert_operator field.area.to_f, :>, 0.0
  end

  test "is invalid with self-intersecting polygon geometry" do
    field = Field.new(
      name: "Self Intersecting",
      shape: polygon_geojson(
        [[30.0, 50.0], [30.01, 50.01], [30.01, 50.0], [30.0, 50.01], [30.0, 50.0]]
      )
    )

    assert_not field.valid?
    assert field.errors[:shape].any? { |message| message.start_with?("is invalid geometry:") }
  end

  test "recomputes area when shape changes" do
    field = Field.create!(
      name: "Plot B",
      shape: polygon_geojson(
        [[30.0, 50.0], [30.0, 50.01], [30.01, 50.01], [30.01, 50.0], [30.0, 50.0]]
      )
    )
    old_area = field.area.to_f

    field.update!(
      shape: polygon_geojson(
        [[30.0, 50.0], [30.0, 50.02], [30.02, 50.02], [30.02, 50.0], [30.0, 50.0]]
      )
    )

    assert_operator field.area.to_f, :>, old_area
  end

  private

  def polygon_geojson(ring)
    {
      type: "Polygon",
      coordinates: [ring]
    }.to_json
  end
end
