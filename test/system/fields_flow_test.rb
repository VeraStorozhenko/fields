require "application_system_test_case"

class FieldsFlowTest < ApplicationSystemTestCase
  test "user creates and updates a field through form flow" do
    visit new_field_path

    assert_selector "div[data-controller='fields-editor']"
    fill_in "Name", with: "System Plot"
    fill_in "Shape (GeoJSON)", with: polygon_geojson(
      [[30.0, 50.0], [30.0, 50.01], [30.01, 50.01], [30.01, 50.0], [30.0, 50.0]]
    )
    click_on "Create Field"

    assert_text "System Plot"
    assert_text "Area:"
    assert_text "Center:"
    assert_selector "div.fields-map[data-controller='fields-map']"

    click_on "Edit"
    fill_in "Name", with: "System Plot Updated"
    fill_in "Shape (GeoJSON)", with: polygon_geojson(
      [[30.0, 50.0], [30.0, 50.02], [30.02, 50.02], [30.02, 50.0], [30.0, 50.0]]
    )
    click_on "Update Field"

    assert_text "System Plot Updated"
  end

  test "user sees validation error for malformed geojson" do
    visit new_field_path

    fill_in "Name", with: "Broken System Plot"
    fill_in "Shape (GeoJSON)", with: "{invalid json}"
    click_on "Create Field"

    assert_text "prohibited this field from being saved"
    assert_text "Shape must be valid GeoJSON or WKT"
  end

  private

  def polygon_geojson(ring)
    {
      type: "Polygon",
      coordinates: [ring]
    }.to_json
  end
end
