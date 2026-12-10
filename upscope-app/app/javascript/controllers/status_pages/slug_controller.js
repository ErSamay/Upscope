import { Controller } from "@hotwired/stimulus"

// Fills the page address from the name until the user edits the address (spec 021).
export default class extends Controller {
  static targets = ["name", "slug"]
  static values = { edited: Boolean }

  fill() {
    if (this.editedValue) return

    this.slugTarget.value = this.constructor.parameterize(this.nameTarget.value)
  }

  edit() {
    this.editedValue = this.slugTarget.value !== ""
  }

  // Like Rails parameterize: ASCII letters and digits, single dashes, at most 50 characters.
  static parameterize(text) {
    return text.normalize("NFKD").replace(/[̀-ͯ]/g, "").toLowerCase()
      .replace(/[^a-z0-9]+/g, "-").replace(/^-+|-+$/g, "").slice(0, 50).replace(/-+$/, "")
  }
}
