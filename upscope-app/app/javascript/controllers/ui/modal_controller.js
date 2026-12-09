import { Controller } from "@hotwired/stimulus"

// Opens and closes a native <dialog> by id.
// Attached to <body>, so any element on the page can open a modal:
//   data-action="ui--modal#open" data-ui--modal-id-param="<dialog id>"
// Esc closes the dialog natively.
export default class extends Controller {
  open({ params: { id } }) {
    const dialog = document.getElementById(id)
    if (dialog && !dialog.open) dialog.showModal()
  }

  close(event) {
    event.target.closest("dialog")?.close()
  }

  // A click on the backdrop targets the <dialog> itself. Clicks on its content target children.
  backdrop(event) {
    if (event.target === event.currentTarget) event.currentTarget.close()
  }
}
