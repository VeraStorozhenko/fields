class Field < ApplicationRecord
  validates :name, presence: true
  validates :shape, presence: true

  before_validation :normalize_shape
  validate :validate_and_process_shape

  private

  def normalize_shape
    raw_shape = shape_before_type_cast
    return unless raw_shape.is_a?(String)
    return if raw_shape.strip.empty?

    geometry = parse_shape(raw_shape)
    self.shape = normalize_geometry_type(geometry)
  rescue JSON::ParserError, MultiJson::ParseError, RGeo::Error::ParseError, RGeo::Error::InvalidGeometry, ArgumentError
    errors.add(:shape, "must be valid GeoJSON or WKT")
  end

  def validate_and_process_shape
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

  def parse_shape(raw_shape)
    shape_text = raw_shape.strip
    if shape_text.start_with?("{", "[")
      RGeo::GeoJSON.decode(shape_text, json_parser: :json, geo_factory: geo_factory)
    else
      wkt_parser.parse(shape_text)
    end
  end

  def normalize_geometry_type(geometry)
    case geometry&.geometry_type
    when RGeo::Feature::Polygon
      geo_factory.multi_polygon([geometry])
    when RGeo::Feature::MultiPolygon
      geometry
    else
      errors.add(:shape, "must be a Polygon or MultiPolygon")
      nil
    end
  end

  def geo_factory
    @geo_factory ||= RGeo::Geographic.spherical_factory(srid: 4326)
  end

  def wkt_parser
    @wkt_parser ||= RGeo::WKRep::WKTParser.new(geo_factory, support_ewkt: true)
  end
end
