import { Controller } from "@hotwired/stimulus"

// Removes its element, for example a flash message, when the close button is clicked.
export default class extends Controller {
  remove() {
    this.element.remove()
  }
}
