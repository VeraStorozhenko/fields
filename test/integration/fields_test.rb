require "test_helper"

class FieldsTest < ActionDispatch::IntegrationTest
  setup do
    @field = Field.create!(
      name: "North Plot",
      shape: polygon_geojson(
        [[30.0, 50.0], [30.0, 50.01], [30.01, 50.01], [30.01, 50.0], [30.0, 50.0]]
      )
    )
  end

  test "gets index" do
    get fields_url
    assert_response :success
    assert_select "h1", "Fields"
    assert_select "a[href=?]", field_path(@field), text: @field.name
    assert_select "div.fields-map[data-controller='fields-map'][data-fields-map-multiple-value='true']"
    assert_match "FeatureCollection", response.body
  end

  test "filters index by query and paginates" do
    extra = Field.create!(
      name: "South Plot",
      shape: polygon_geojson(
        [[30.02, 50.0], [30.02, 50.01], [30.03, 50.01], [30.03, 50.0], [30.02, 50.0]]
      )
    )

    get fields_url, params: { q: "north" }
    assert_response :success
    assert_select "a[href=?]", field_path(@field), text: @field.name
    assert_select "a[href=?]", field_path(extra), count: 0

    get fields_url, params: { per_page: 1, page: 2 }
    assert_response :success
    assert_select ".pagination-bar"
  end

  test "gets show" do
    get field_url(@field)
    assert_response :success
    assert_select "h1", @field.name
    assert_select "div.fields-map[data-controller='fields-map'][data-fields-map-multiple-value='false']"
    assert_match "MultiPolygon", response.body
  end

  test "gets new" do
    get new_field_url
    assert_response :success
    assert_select "form"
    assert_select "div[data-controller='fields-editor']"
    assert_select "div.fields-map-editor[data-fields-editor-target='map']"
  end

  test "gets edit" do
    get edit_field_url(@field)
    assert_response :success
    assert_select "form"
    assert_select "div[data-controller='fields-editor']"
    assert_select "div.fields-map-editor[data-fields-editor-target='map']"
  end

  test "creates field and computes area" do
    assert_difference("Field.count", 1) do
      post fields_url, params: {
        field: {
          name: "South Plot",
          shape: polygon_geojson(
            [[30.02, 50.0], [30.02, 50.01], [30.03, 50.01], [30.03, 50.0], [30.02, 50.0]]
          )
        }
      }
    end

    created = Field.order(:created_at).last
    assert_redirected_to field_url(created)
    assert_not_nil created.area
    assert_operator created.area.to_f, :>, 0.0
  end

  test "does not create field with invalid shape" do
    assert_no_difference("Field.count") do
      post fields_url, params: { field: { name: "Broken Plot", shape: "{invalid json}" } }
    end

    assert_response :unprocessable_entity
    assert_select "li", /Shape must be valid GeoJSON or WKT/
  end

  test "updates field and recomputes area" do
    old_area = @field.area.to_f

    patch field_url(@field), params: {
      field: {
        name: "North Plot Updated",
        shape: polygon_geojson(
          [[30.0, 50.0], [30.0, 50.02], [30.02, 50.02], [30.02, 50.0], [30.0, 50.0]]
        )
      }
    }

    assert_redirected_to field_url(@field)
    @field.reload
    assert_equal "North Plot Updated", @field.name
    assert_operator @field.area.to_f, :>, old_area
  end

  test "destroys field" do
    assert_difference("Field.count", -1) do
      delete field_url(@field)
    end

    assert_redirected_to fields_url
  end

  private

  def polygon_geojson(ring)
    {
      type: "Polygon",
      coordinates: [ring]
    }.to_json
  end
end
