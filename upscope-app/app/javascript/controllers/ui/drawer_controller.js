import { Controller } from "@hotwired/stimulus"

// Mobile sidebar drawer. Closes on backdrop click, Esc, the close button and after a nav link click.
export default class extends Controller {
  static targets = ["drawer", "closeButton"]

  open() {
    this.drawerTarget.hidden = false
    document.body.classList.add("overflow-hidden")
    if (this.hasCloseButtonTarget) this.closeButtonTarget.focus()
  }

  close() {
    if (this.drawerTarget.hidden) return

    this.drawerTarget.hidden = true
    document.body.classList.remove("overflow-hidden")
  }

  closeOnLink(event) {
    if (event.target.closest("a")) this.close()
  }

  disconnect() {
    document.body.classList.remove("overflow-hidden")
  }
}
