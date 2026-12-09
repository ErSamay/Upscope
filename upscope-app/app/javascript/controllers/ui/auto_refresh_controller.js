import { Controller } from "@hotwired/stimulus"

// Reloads the page every `interval` seconds while the tab is visible (spec 008).
// The page uses morph refreshes, so the scroll position stays. Stops when the element leaves the page.
export default class extends Controller {
  static values = { interval: { type: Number, default: 60 } }

  connect() {
    this.start()
  }

  disconnect() {
    this.stop()
  }

  // A changed interval restarts the timer
  intervalValueChanged() {
    if (this.timer) this.start()
  }

  start() {
    this.stop()
    this.timer = setInterval(() => this.refresh(), this.intervalValue * 1000)
  }

  stop() {
    clearInterval(this.timer)
    this.timer = null
  }

  refresh() {
    if (document.visibilityState !== "visible") return

    Turbo.visit(window.location.href, { action: "replace" })
  }
}
