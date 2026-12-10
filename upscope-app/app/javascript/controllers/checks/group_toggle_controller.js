import { Controller } from "@hotwired/stimulus"

// Folds a group section of the grouped monitors list (spec 025): hides the rows after the header,
// up to the next header.
export default class extends Controller {
  static targets = ["header"]

  toggle(event) {
    const button = event.currentTarget
    const header = button.closest("tr")
    const open = button.getAttribute("aria-expanded") === "true"
    button.setAttribute("aria-expanded", String(!open))
    button.querySelector("svg")?.classList.toggle("-rotate-90", open)

    let row = header.nextElementSibling
    while (row && !this.headerTargets.includes(row)) {
      row.hidden = open
      row = row.nextElementSibling
    }
  }
}
