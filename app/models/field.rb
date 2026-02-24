class Field < ApplicationRecord
  validates :name, presence: true
  validates :shape, presence: true

  before_validation :normalize_shape
  before_save :compute_area

  private

  def normalize_shape
    raw_shape = shape_before_type_cast
    return unless raw_shape.is_a?(String)
    return if raw_shape.strip.empty?

    geometry = RGeo::GeoJSON.decode(raw_shape, json_parser: :json, geo_factory: geo_factory)
    if geometry&.geometry_type == RGeo::Feature::Polygon
      geometry = geo_factory.multi_polygon([geometry])
    end

    self.shape = geometry
  rescue JSON::ParserError, MultiJson::ParseError, RGeo::Error::ParseError
    errors.add(:shape, 'must be valid GeoJSON')
  end

  def compute_area
    return if shape.blank? || errors[:shape].present?

    wkt = shape.as_text
    srid = shape.srid || 4326
    wkt_with_srid = "SRID=#{srid};#{wkt}"
    sql = 'SELECT ST_Area(ST_GeogFromText(?))'
    value = self.class.connection.select_value(
      self.class.send(:sanitize_sql_array, [sql, wkt_with_srid])
    )
    self.area = value&.to_f
  end

  def geo_factory
    @geo_factory ||= RGeo::Geographic.spherical_factory(srid: 4326)
  end
end
