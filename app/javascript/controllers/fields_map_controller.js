import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = {
    geojson: Object,
    multiple: Boolean
  }

  connect() {
    if (!this.geojsonValue) return
    this.connectAttempts = 0
    this.initializeMap()
  }

  initializeMap() {
    if (!window.L) {
      this.connectAttempts += 1
      if (this.connectAttempts <= 10) {
        this.retryTimer = setTimeout(() => this.initializeMap(), 100)
      }
      return
    }

    this.map = window.L.map(this.element)
    window.L.tileLayer("https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png", {
      maxZoom: 19,
      attribution: "&copy; OpenStreetMap contributors"
    }).addTo(this.map)

    const layer = window.L.geoJSON(this.geojsonValue, {
      style: {
        color: "#1f7a8c",
        weight: 2,
        fillOpacity: 0.25
      },
      onEachFeature: (feature, featureLayer) => {
        if (this.multipleValue && feature.properties?.name) {
          featureLayer.bindPopup(feature.properties.name)
        }
      }
    }).addTo(this.map)

    const bounds = layer.getBounds()
    if (bounds.isValid()) {
      this.map.fitBounds(bounds, { padding: [20, 20] })
    } else {
      this.map.setView([50.0, 30.0], 12)
    }
  }

  disconnect() {
    if (this.retryTimer) {
      clearTimeout(this.retryTimer)
      this.retryTimer = null
    }

    if (this.map) {
      this.map.remove()
      this.map = null
    }
  }
}
