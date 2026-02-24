class FieldsController < ApplicationController
  before_action :set_field, only: %i[show edit update destroy]

  def index
    @q = params[:q].to_s.strip
    @per_page = params[:per_page].to_i
    @per_page = 10 if @per_page <= 0
    @per_page = 100 if @per_page > 100

    scope = Field.order(:name)
    if @q.present?
      scope = scope.where("name ILIKE ?", "%#{Field.sanitize_sql_like(@q)}%")
    end

    @total_count = scope.count
    @total_pages = [(@total_count.to_f / @per_page).ceil, 1].max
    requested_page = params[:page].to_i
    @page = requested_page > 0 ? requested_page : 1
    @page = @total_pages if @page > @total_pages

    @fields = scope.offset((@page - 1) * @per_page).limit(@per_page)
    @prev_page = @page > 1 ? (@page - 1) : nil
    @next_page = @page < @total_pages ? (@page + 1) : nil

    @fields_geojson = {
      type: "FeatureCollection",
      features: @fields.filter_map do |field|
        next if field.shape.blank?

        {
          type: "Feature",
          geometry: geometry_to_geojson_hash(field.shape),
          properties: {
            id: field.id,
            name: field.name
          }
        }
      end
    }
  end

  def show
    @field_geojson = geometry_to_geojson_hash(@field.shape)
  end

  def new
    @field = Field.new
  end

  def edit; end

  def create
    @field = Field.new(field_params)

    if @field.save
      redirect_to @field, notice: 'Field was successfully created.'
    else
      render :new, status: :unprocessable_entity
    end
  end

  def update
    if @field.update(field_params)
      redirect_to @field, notice: 'Field was successfully updated.'
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @field.destroy
    redirect_to fields_url, notice: 'Field was successfully deleted.'
  end

  private

  def set_field
    @field = Field.find(params[:id])
  end

  def field_params
    params.require(:field).permit(:name, :shape)
  end

  def geometry_to_geojson_hash(geometry)
    return if geometry.blank?

    encoded = RGeo::GeoJSON.encode(geometry)
    encoded.respond_to?(:as_json) ? encoded.as_json : JSON.parse(encoded.to_json)
  end
end
