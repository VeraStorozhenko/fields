require "test_helper"

class ApiFieldsTest < ActionDispatch::IntegrationTest
  setup do
    @field = Field.create!(
      name: "North Plot",
      shape: polygon_geojson(
        [[30.0, 50.0], [30.0, 50.01], [30.01, 50.01], [30.01, 50.0], [30.0, 50.0]]
      )
    )
  end

  test "returns feature collection from api index" do
    get api_fields_url(format: :json)
    assert_response :success

    payload = JSON.parse(response.body)
    assert_equal "FeatureCollection", payload["type"]
    assert_equal 1, payload["features"].size
    assert_equal "Feature", payload["features"][0]["type"]
    assert_equal @field.name, payload["features"][0]["properties"]["name"]
    assert payload["features"][0]["properties"]["area"].present?
  end

  test "returns single feature from api show" do
    get api_field_url(@field, format: :json)
    assert_response :success

    payload = JSON.parse(response.body)
    assert_equal "Feature", payload["type"]
    assert_equal @field.id, payload["properties"]["id"]
    assert_equal @field.name, payload["properties"]["name"]
    assert_equal "MultiPolygon", payload["geometry"]["type"]
  end

  test "filters api index by query and paginates" do
    south = Field.create!(
      name: "South Plot",
      shape: polygon_geojson(
        [[30.02, 50.0], [30.02, 50.01], [30.03, 50.01], [30.03, 50.0], [30.02, 50.0]]
      )
    )

    get api_fields_url(format: :json), params: { q: "south" }
    assert_response :success
    filtered = JSON.parse(response.body)
    assert_equal 1, filtered["features"].size
    assert_equal south.id, filtered["features"][0]["properties"]["id"]

    get api_fields_url(format: :json), params: { q: "south", per_page: 1, page: 1 }
    assert_response :success
    paged = JSON.parse(response.body)
    assert_equal 1, paged["features"].size
    assert_equal south.id, paged["features"][0]["properties"]["id"]
  end

  test "returns 422 when geometry is missing for api show" do
    field_without_shape = Field.create!(
      name: "Temp Field",
      shape: polygon_geojson(
        [[30.1, 50.0], [30.1, 50.01], [30.11, 50.01], [30.11, 50.0], [30.1, 50.0]]
      )
    )
    field_without_shape.update_columns(shape: nil)

    get api_field_url(field_without_shape, format: :json)
    assert_response :unprocessable_entity
    payload = JSON.parse(response.body)
    assert_equal "Field geometry is missing", payload["error"]
  end

  private

  def polygon_geojson(ring)
    {
      type: "Polygon",
      coordinates: [ring]
    }.to_json
  end
end
