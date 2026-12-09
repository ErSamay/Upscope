import { Controller } from "@hotwired/stimulus"

// Shows the port field only when the preset is Custom (spec 013). The server ignores the port for other presets.
export default class extends Controller {
  static targets = ["select", "custom"]

  connect() {
    this.toggle()
  }

  toggle() {
    this.customTarget.classList.toggle("hidden", this.selectTarget.value !== "custom")
  }
}
