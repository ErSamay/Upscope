import { Controller } from "@hotwired/stimulus"

// Maintenance window form (spec 024). Shows only the fields of the chosen repeat kind (each field lists its kinds
// in data-kinds), and hides the monitor picker while "All monitors" is on. Hidden fields are disabled, so they
// are not sent.
export default class extends Controller {
  static targets = ["kind", "field", "all", "picker"]

  connect() {
    this.toggle()
  }

  toggle() {
    const kind = this.kindTarget.value
    this.fieldTargets.forEach((field) => this.show(field, field.dataset.kinds.split(" ").includes(kind)))
    if (this.hasPickerTarget && this.hasAllTarget) this.pickerTarget.classList.toggle("hidden", this.allTarget.checked)
  }

  show(field, visible) {
    field.classList.toggle("hidden", !visible)
    field.querySelectorAll("input, select").forEach((input) => { input.disabled = !visible })
  }
}
