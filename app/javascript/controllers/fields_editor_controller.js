import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["map", "textarea"]
  static values = {
    geojson: Object
  }

  connect() {
    this.connectAttempts = 0
    this.initializeMap()
  }

  initializeMap() {
    if (!window.L || !window.L.Control || !window.L.Control.Draw) {
      this.connectAttempts += 1
      if (this.connectAttempts <= 20) {
        this.retryTimer = setTimeout(() => this.initializeMap(), 100)
      }
      return
    }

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
    const raw = (this.textareaTarget.value || "").trim()
    if (raw.length === 0) return

    try {
      const parsed = JSON.parse(raw)
      const layer = window.L.geoJSON(parsed)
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

    const geometry = featureCollection.features[0].geometry
    this.textareaTarget.value = JSON.stringify(geometry)
  }
}
