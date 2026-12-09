import { Controller } from "@hotwired/stimulus"

// Fills the hidden timezone field with the browser's IANA timezone, for example "Asia/Kolkata".
// Without JavaScript the field stays empty and the server uses "Etc/UTC".
export default class extends Controller {
  static targets = ["field"]

  connect() {
    try {
      const timezone = Intl.DateTimeFormat().resolvedOptions().timeZone
      if (timezone) this.fieldTarget.value = timezone
    } catch {
      // Keep the field empty. The server falls back to UTC.
    }
  }
}
