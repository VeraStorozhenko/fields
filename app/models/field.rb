class Field < ApplicationRecord
  validates :name, presence: true
  validates :shape, presence: true

  before_validation :normalize_shape
  before_validation :process_geometry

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

  def process_geometry
    return if shape.blank? || errors[:shape].present?

    result = ::FieldGeometryProcessor.new(model_class: self.class, shape: shape).call
    unless result.valid
      errors.add(:shape, result.error)
      return
    end

    self.area = result.area
    self.center_lat = result.center_lat
    self.center_lng = result.center_lng
    self.bbox = result.bbox
  end

  def geo_factory
    @geo_factory ||= RGeo::Geographic.spherical_factory(srid: 4326)
  end
end
