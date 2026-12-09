import { Controller } from "@hotwired/stimulus"

// Submits its form (spec 009). debounce waits until typing stops for `delay` ms; submit sends at once.
export default class extends Controller {
  static values = { delay: { type: Number, default: 300 } }

  debounce() {
    clearTimeout(this.timer)
    this.timer = setTimeout(() => this.submit(), this.delayValue)
  }

  submit() {
    clearTimeout(this.timer)
    this.element.requestSubmit()
  }

  disconnect() {
    clearTimeout(this.timer)
  }
}
