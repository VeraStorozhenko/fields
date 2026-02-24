class FieldsController < ApplicationController
  before_action :set_field, only: %i[show edit update destroy]

  def index
    @fields = Field.order(:name)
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

    JSON.parse(RGeo::GeoJSON.encode(geometry).to_json)
  end
end
