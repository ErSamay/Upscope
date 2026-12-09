import { Controller } from "@hotwired/stimulus"

// Request header rows of the Advanced card (spec 016): add from a template, remove, at most `max` rows.
export default class extends Controller {
  static targets = ["list", "template", "row", "add"]
  static values = { max: Number }

  connect() {
    this.update()
  }

  add() {
    if (this.rowTargets.length >= this.maxValue) return

    this.listTarget.append(this.templateTarget.content.cloneNode(true))
    this.rowTargets.at(-1).querySelector("input")?.focus()
    this.update()
  }

  remove(event) {
    event.currentTarget.closest("[data-checks--header-rows-target='row']").remove()
    this.update()
  }

  update() {
    this.addTarget.classList.toggle("hidden", this.rowTargets.length >= this.maxValue)
  }
}
