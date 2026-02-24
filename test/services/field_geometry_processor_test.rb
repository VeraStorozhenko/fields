require "test_helper"

class FieldGeometryProcessorTest < ActiveSupport::TestCase
  test "returns computed area, center, and bbox for valid geometry" do
    shape = to_multipolygon(
      [[30.0, 50.0], [30.0, 50.01], [30.01, 50.01], [30.01, 50.0], [30.0, 50.0]]
    )

    result = FieldGeometryProcessor.new(model_class: Field, shape: shape).call

    assert result.valid
    assert_operator result.area.to_f, :>, 0.0
    assert_in_delta 50.005, result.center_lat, 0.001
    assert_in_delta 30.005, result.center_lng, 0.001
    assert_in_delta 30.0, result.bbox[:min_lng], 0.0001
    assert_in_delta 50.0, result.bbox[:min_lat], 0.0001
    assert_in_delta 30.01, result.bbox[:max_lng], 0.0001
    assert_in_delta 50.01, result.bbox[:max_lat], 0.0001
  end

  test "returns invalid for self-intersecting geometry" do
    shape = to_multipolygon(
      [[30.0, 50.0], [30.01, 50.01], [30.01, 50.0], [30.0, 50.01], [30.0, 50.0]]
    )

    result = FieldGeometryProcessor.new(model_class: Field, shape: shape).call

    assert_not result.valid
    assert_match "is invalid geometry:", result.error
  end

  test "returns invalid for blank shape" do
    result = FieldGeometryProcessor.new(model_class: Field, shape: nil).call

    assert_not result.valid
    assert_equal "can't be blank", result.error
  end

  private

  def to_multipolygon(ring)
    factory = RGeo::Geographic.spherical_factory(srid: 4326)
    polygon = RGeo::GeoJSON.decode(
      { type: "Polygon", coordinates: [ring] }.to_json,
      json_parser: :json,
      geo_factory: factory
    )
    factory.multi_polygon([polygon])
  end
end
