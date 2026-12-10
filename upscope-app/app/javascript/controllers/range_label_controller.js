import { Controller } from "@hotwired/stimulus"

// Shows a range input's value in minutes next to its label (spec 020). The input's value is in seconds.
export default class extends Controller {
  static targets = ["input", "output"]
  static values = { unit: String }

  update() {
    const minutes = Math.round(Number(this.inputTarget.value) / 60)
    this.outputTarget.textContent = `${minutes} ${this.unitValue}`
  }
}
