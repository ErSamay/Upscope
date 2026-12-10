import { Controller } from "@hotwired/stimulus"

// The monitor form's group select (spec 025): the "New group..." option opens the modal instead of being chosen.
export default class extends Controller {
  static targets = ["select"]
  static values = { modal: String }

  connect() {
    this.previous = this.selectTarget.value
  }

  change() {
    if (this.selectTarget.value !== "new") {
      this.previous = this.selectTarget.value
      return
    }
    this.selectTarget.value = this.previous
    const dialog = document.getElementById(this.modalValue)
    if (dialog && !dialog.open) dialog.showModal()
    dialog?.querySelector("input[type=text]")?.focus()
  }
}
