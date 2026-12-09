import { Controller } from "@hotwired/stimulus"

// Row selection on the monitors list (spec 009). The header box selects all rows on the page.
// Shows the bulk bar with the count, and copies the selected ids into every bulk form as check_ids[].
export default class extends Controller {
  static targets = ["item", "all", "bar", "count", "confirmCount", "ids"]

  toggleAll() {
    this.itemTargets.forEach((box) => { box.checked = this.allTarget.checked })
    this.update()
  }

  clear() {
    this.itemTargets.forEach((box) => { box.checked = false })
    this.update()
  }

  update() {
    const ids = this.itemTargets.filter((box) => box.checked).map((box) => box.value)

    if (this.hasAllTarget) {
      this.allTarget.checked = ids.length > 0 && ids.length === this.itemTargets.length
      this.allTarget.indeterminate = ids.length > 0 && ids.length < this.itemTargets.length
    }
    if (this.hasBarTarget) this.barTarget.hidden = ids.length === 0
    this.countTargets.concat(this.confirmCountTargets).forEach((el) => { el.textContent = ids.length })
    this.idsTargets.forEach((holder) => {
      holder.replaceChildren(...ids.map((id) => {
        const input = document.createElement("input")
        input.type = "hidden"
        input.name = "check_ids[]"
        input.value = id
        return input
      }))
    })
  }
}
