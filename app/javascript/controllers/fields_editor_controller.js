import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["map", "textarea"]
  static values = {
    geojson: Object
  }

  connect() {
    if (window.L && window.L.Control && window.L.Control.Draw) {
      this.initializeMap()
      return
    }

    this.onLeafletReady = () => this.initializeMap()
    window.addEventListener("leaflet:ready", this.onLeafletReady, { once: true })
  }

  disconnect() {
    if (this.onLeafletReady) {
      window.removeEventListener("leaflet:ready", this.onLeafletReady)
      this.onLeafletReady = null
    }
  }

  initializeMap() {
    if (this.map) return

    this.map = window.L.map(this.mapTarget)
    window.L.tileLayer("https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png", {
      maxZoom: 19,
      attribution: "&copy; OpenStreetMap contributors"
    }).addTo(this.map)

    this.drawnItems = new window.L.FeatureGroup()
    this.map.addLayer(this.drawnItems)

    this.loadInitialGeometry()

    const drawControl = new window.L.Control.Draw({
      draw: {
        polygon: true,
        rectangle: true,
        polyline: false,
        marker: false,
        circle: false,
        circlemarker: false
      },
      edit: {
        featureGroup: this.drawnItems,
        remove: true
      }
    })
    this.map.addControl(drawControl)

    this.map.on(window.L.Draw.Event.CREATED, (event) => {
      this.drawnItems.clearLayers()
      this.drawnItems.addLayer(event.layer)
      this.syncGeojson()
    })

    this.map.on(window.L.Draw.Event.EDITED, () => this.syncGeojson())
    this.map.on(window.L.Draw.Event.DELETED, () => this.syncGeojson())

    this.fitToGeometryOrDefault()
  }

  loadInitialGeometry() {
    try {
      const geometry = this.initialGeometry()
      if (!geometry) return

      const layer = window.L.geoJSON(geometry)
      layer.eachLayer((featureLayer) => this.drawnItems.addLayer(featureLayer))
    } catch (_error) {
      // Keep textarea value intact; user can fix invalid JSON manually.
    }
  }

  fitToGeometryOrDefault() {
    const bounds = this.drawnItems.getBounds()
    if (bounds.isValid()) {
      this.map.fitBounds(bounds, { padding: [20, 20] })
    } else {
      this.map.setView([43.255, -5.77], 12)
    }
  }

  syncGeojson() {
    const featureCollection = this.drawnItems.toGeoJSON()
    if (!featureCollection.features || featureCollection.features.length === 0) {
      this.textareaTarget.value = ""
      return
    }

    const geometry = this.normalizeGeometry(featureCollection.features[0].geometry)
    if (!geometry) {
      this.textareaTarget.value = ""
      return
    }

    this.textareaTarget.value = JSON.stringify(geometry)
  }

  initialGeometry() {
    const value = this.geojsonValue
    if (value && Object.keys(value).length > 0) {
      return this.normalizeGeometry(value)
    }

    const raw = (this.textareaTarget.value || "").trim()
    if (raw.length === 0) return null

    const parsed = JSON.parse(raw)
    return this.normalizeGeometry(parsed)
  }

  normalizeGeometry(value) {
    if (!value || typeof value !== "object") return null

    if (value.type === "Feature") {
      return this.normalizeGeometry(value.geometry)
    }

    if (value.type === "FeatureCollection") {
      const firstFeature = value.features?.[0]
      return this.normalizeGeometry(firstFeature?.geometry || firstFeature)
    }

    if (value.type === "Polygon") {
      return value
    }

    if (value.type === "MultiPolygon" && Array.isArray(value.coordinates) && value.coordinates[0]) {
      return {
        type: "Polygon",
        coordinates: value.coordinates[0]
      }
    }

    return null
  }
}
