import { Controller } from "@hotwired/stimulus"

// Closes the "New group" modal after the group was created (spec 025). On a validation error the Turbo Stream
// replaces the form with its errors and the modal stays open.
export default class extends Controller {
  done(event) {
    if (event.detail.success) this.element.closest("dialog")?.close()
  }
}
