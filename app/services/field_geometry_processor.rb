class FieldGeometryProcessor
  Result = Struct.new(:valid, :error, :area, :center_lat, :center_lng, :bbox, keyword_init: true)

  def initialize(model_class:, shape:)
    @model_class = model_class
    @shape = shape
  end

  def call
    return Result.new(valid: false, error: "can't be blank") if @shape.blank?

    wkt = @shape.as_text
    srid = @shape.srid || 4326
    wkt_with_srid = "SRID=#{srid};#{wkt}"
    sql = <<~SQL
      SELECT
        ST_IsValidReason(geom) AS valid_reason,
        ST_Area(ST_GeogFromText(?)) AS area,
        ST_Y(ST_Centroid(geom)) AS center_lat,
        ST_X(ST_Centroid(geom)) AS center_lng,
        ST_XMin(geom) AS min_lng,
        ST_YMin(geom) AS min_lat,
        ST_XMax(geom) AS max_lng,
        ST_YMax(geom) AS max_lat
      FROM (SELECT ST_GeomFromText(?, ?) AS geom) AS g
    SQL

    row = @model_class.connection.select_one(
      @model_class.send(:sanitize_sql_array, [sql, wkt_with_srid, wkt, srid])
    )

    reason = row["valid_reason"]
    return invalid_result(reason.presence || "Unknown reason") unless reason == "Valid Geometry"

    Result.new(
      valid: true,
      area: row["area"]&.to_f,
      center_lat: row["center_lat"]&.to_f,
      center_lng: row["center_lng"]&.to_f,
      bbox: {
        min_lng: row["min_lng"]&.to_f,
        min_lat: row["min_lat"]&.to_f,
        max_lng: row["max_lng"]&.to_f,
        max_lat: row["max_lat"]&.to_f
      }
    )
  rescue RGeo::Error::InvalidGeometry, RGeo::Error::ParseError
    invalid_result("Invalid Geometry")
  rescue ActiveRecord::StatementInvalid
    invalid_result("Invalid Geometry")
  end

  private

  def invalid_result(reason)
    Result.new(valid: false, error: "is invalid geometry: #{reason}")
  end
end
