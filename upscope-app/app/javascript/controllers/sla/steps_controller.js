import { Controller } from "@hotwired/stimulus"

// The two-step SLA policy form (spec 029): step 1 chooses the monitors, step 2 the numbers. One form, two panels.
// The group list shows only for "Choose groups"; hidden checkboxes are disabled, so they are not sent.
export default class extends Controller {
  static targets = ["step", "all", "groups"]
  static values = { start: { type: Number, default: 0 } }

  connect() {
    this.show(this.startValue)
    this.toggleGroups()
  }

  next() {
    this.show(1)
  }

  back() {
    this.show(0)
  }

  toggleGroups() {
    if (!this.hasGroupsTarget) return
    const all = this.allTargets.find((input) => input.checked)?.value !== "false"
    this.groupsTarget.classList.toggle("hidden", all)
    this.groupsTarget.querySelectorAll("input").forEach((input) => { input.disabled = all })
  }

  show(index) {
    this.stepTargets.forEach((step, i) => step.classList.toggle("hidden", i !== index))
    this.stepTargets[index]?.querySelector("input, select")?.focus()
  }
}
