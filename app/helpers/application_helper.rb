module ApplicationHelper
  def format_field_area(area)
    return "—" if area.blank?

    square_meters = area.to_f
    if square_meters >= 10_000.0
      "#{format("%.2f", square_meters / 10_000.0)} ha"
    else
      "#{format("%.0f", square_meters)} m2"
    end
  end
end
