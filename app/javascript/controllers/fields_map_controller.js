import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = {
    geojson: Object,
    multiple: Boolean
  }

  connect() {
    if (!this.geojsonValue) return
    if (window.L) {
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
}
