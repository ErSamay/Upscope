import { Controller } from "@hotwired/stimulus"

// Shows the request body only for methods that send one (spec 016). The server drops it for the others.
const BODY_METHODS = ["POST", "PUT", "PATCH", "DELETE"]

export default class extends Controller {
  static targets = ["select", "body"]

  connect() {
    this.toggle()
  }

  toggle() {
    this.bodyTarget.classList.toggle("hidden", !BODY_METHODS.includes(this.selectTarget.value))
  }
}
