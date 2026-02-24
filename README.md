# Cropwise Fields App

Rails application for managing agricultural fields with:
- CRUD for `Field` records
- Geometry storage in PostGIS (`MultiPolygon`, SRID 4326)
- Automatic area calculation before save
- Leaflet maps on:
  - `GET /fields` (all field contours)
  - `GET /fields/:id` (single field contour)

## Tech Stack

- Ruby 3.2.2
- Rails 8.1
- PostgreSQL + PostGIS
- `activerecord-postgis-adapter`, `rgeo-geojson`
- Leaflet.js for map rendering

## Quick Start (Docker, one command)

Prerequisite: Docker Desktop installed and running.

From project root:

```bash
docker compose up --build
```

App will be available at:

- `http://localhost:3000/fields`

Notes:
- Database is prepared automatically on container start (`db:prepare`).
- Postgres data is persisted in the `postgres_data` Docker volume.
- Gems are cached in the `bundle_data` Docker volume.
- `docker-compose.yml` uses `Dockerfile.dev` with source bind mount (`.:/rails`) for fast development.

## Local Development (without Docker)

Prerequisites:
- Ruby 3.2.2
- PostgreSQL with PostGIS extension

Install and run:

```bash
bundle install
bin/rails db:prepare
bin/rails server
```

Open:

- `http://localhost:3000/fields`

## Running Tests

Run all tests:

```bash
bin/rails test
```

Run key suites:

```bash
bin/rails test test/models/field_test.rb
bin/rails test test/integration/fields_test.rb
```

## GeoJSON Example for a Field

Use this in the `Shape (GeoJSON)` form field:

```json
{"type":"Polygon","coordinates":[[[-5.7800,43.2550],[-5.7800,43.2650],[-5.7600,43.2650],[-5.7600,43.2550],[-5.7800,43.2550]]]}
```

Important:
- Coordinate order is `[longitude, latitude]`
- First and last points in the ring must be identical
