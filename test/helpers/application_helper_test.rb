require "test_helper"

class ApplicationHelperTest < ActionView::TestCase
  test "formats blank area as dash" do
    assert_equal "—", format_field_area(nil)
  end

  test "formats area in square meters when less than one hectare" do
    assert_equal "9999 m2", format_field_area(9999)
    assert_equal "15 m2", format_field_area(15.4)
  end

  test "formats area in hectares when ten thousand square meters or more" do
    assert_equal "1.00 ha", format_field_area(10_000)
    assert_equal "2.35 ha", format_field_area(23_500.9)
  end
end
