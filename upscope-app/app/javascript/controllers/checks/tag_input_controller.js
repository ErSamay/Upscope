import { Controller } from "@hotwired/stimulus"

// Tag chips for the monitor form (spec 025). Comma or Enter adds the typed tag, Backspace in an empty box removes
// the last one. The hidden field holds the names joined by commas. Names are built with DOM text, never HTML.
export default class extends Controller {
  static targets = ["field", "chips", "input", "chip"]
  static values = { max: { type: Number, default: 10 }, removeLabel: String }

  connect() {
    this.names = this.fieldTarget.value.split(",").map((name) => this.clean(name)).filter(Boolean)
    this.render()
  }

  key(event) {
    if (event.key === "Enter" || event.key === ",") {
      event.preventDefault()
      this.commit()
    } else if (event.key === "Backspace" && this.inputTarget.value === "" && this.names.length > 0) {
      this.names.pop()
      this.render()
    }
  }

  commit() {
    const name = this.clean(this.inputTarget.value)
    this.inputTarget.value = ""
    if (!name || this.names.includes(name) || this.names.length >= this.maxValue) return

    this.names.push(name)
    this.render()
  }

  remove(event) {
    const name = event.currentTarget.closest("[data-tag]").dataset.tag
    this.names = this.names.filter((existing) => existing !== name)
    this.render()
  }

  clean(name) {
    return name.trim().replace(/\s+/g, " ").toLowerCase()
  }

  render() {
    this.chipsTarget.replaceChildren(...this.names.map((name) => {
      const chip = this.chipTarget.content.firstElementChild.cloneNode(true)
      chip.dataset.tag = name
      chip.querySelector("[data-name]").textContent = name
      chip.querySelector("button").setAttribute("aria-label", this.removeLabelValue.replace("%{name}", name))
      return chip
    }))
    this.fieldTarget.value = this.names.join(", ")
    this.inputTarget.disabled = this.names.length >= this.maxValue
  }
}
