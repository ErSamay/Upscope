import { Controller } from "@hotwired/stimulus"

// Toggles a menu. Closes on outside click and Esc. Arrow keys move focus between items.
export default class extends Controller {
  static targets = ["button", "menu"]

  toggle() {
    this.isOpen ? this.close() : this.open()
  }

  open() {
    if (!this.hasMenuTarget || this.items.length === 0) return

    this.menuTarget.hidden = false
    this.buttonTarget.setAttribute("aria-expanded", "true")
    this.items[0].focus()
  }

  close() {
    if (!this.isOpen) return

    this.menuTarget.hidden = true
    this.buttonTarget.setAttribute("aria-expanded", "false")
  }

  outside(event) {
    if (!this.element.contains(event.target)) this.close()
  }

  keydown(event) {
    if (!this.isOpen) return

    if (event.key === "Escape") {
      event.preventDefault()
      this.close()
      this.buttonTarget.focus()
    } else if (event.key === "ArrowDown" || event.key === "ArrowUp") {
      event.preventDefault()
      this.moveFocus(event.key === "ArrowDown" ? 1 : -1)
    }
  }

  moveFocus(step) {
    const items = this.items
    const index = items.indexOf(document.activeElement)
    items[(index + step + items.length) % items.length].focus()
  }

  get isOpen() {
    return this.hasMenuTarget && !this.menuTarget.hidden
  }

  get items() {
    return this.hasMenuTarget ? Array.from(this.menuTarget.querySelectorAll('[role="menuitem"]')) : []
  }
}
