import { Controller } from "@hotwired/stimulus"

// Copies the source's value (or text) and shows the copied label for 2 seconds (spec 014).
export default class extends Controller {
  static targets = ["source", "label"]
  static values = { copied: String }

  async copy() {
    const text = this.sourceTarget.value ?? this.sourceTarget.textContent
    try {
      await navigator.clipboard.writeText(text.trim())
    } catch {
      this.sourceTarget.select?.()
      return
    }
    if (!this.hasLabelTarget) return

    const original = this.labelTarget.textContent
    this.labelTarget.textContent = this.copiedValue
    clearTimeout(this.timer)
    this.timer = setTimeout(() => { this.labelTarget.textContent = original }, 2000)
  }

  disconnect() {
    clearTimeout(this.timer)
  }
}
