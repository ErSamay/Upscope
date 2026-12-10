import { Controller } from "@hotwired/stimulus"

// Keeps a channel row's rule summary in step with its delay and repeat selects (spec 019).
// Each option carries its summary part in data-summary.
export default class extends Controller {
  static targets = ["delay", "repeat", "summary"]

  update() {
    const part = (select) => select.selectedOptions[0]?.dataset.summary || ""
    this.summaryTarget.textContent = `${part(this.delayTarget)}, ${part(this.repeatTarget)}`
  }
}
