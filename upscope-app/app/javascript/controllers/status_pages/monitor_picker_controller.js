import { Controller } from "@hotwired/stimulus"

// Status page builder monitor picker (spec 021). Maintenance windows reuse it (spec 024) with rows that have no
// display name or position fields.
// Search loads results into a Turbo Frame (300 ms debounce), leaving out monitors already in the list.
// Add copies the row <template>, filling it with DOM properties (never HTML strings), so names stay text.
// Up and down move rows and renumber positions. Remove marks a saved row _destroy, or drops a new one.
export default class extends Controller {
  static targets = ["list", "row", "template", "frame", "query", "empty"]
  static values = { url: String, max: { type: Number, default: 100 } }

  search() {
    clearTimeout(this.timer)
    this.timer = setTimeout(() => this.load(), 300)
  }

  ignoreEnter(event) {
    event.preventDefault()
    clearTimeout(this.timer)
    this.load()
  }

  load() {
    const url = new URL(this.urlValue, window.location.origin)
    url.searchParams.set("q", this.queryTarget.value)
    url.searchParams.set("exclude", this.keptIds().join(","))
    this.frameTarget.src = url.toString()
  }

  add(event) {
    const button = event.currentTarget
    if (this.keptRows().length >= this.maxValue) return

    const id = button.dataset.checkId
    const name = button.dataset.checkName
    const existing = this.rowTargets.find((row) => row.dataset.checkId === id)
    if (existing) {
      this.restore(existing)
    } else {
      const html = this.templateTarget.innerHTML.replaceAll("NEW_INDEX", `${Date.now()}${Math.floor(Math.random() * 1000)}`)
      const holder = document.createElement("template")
      holder.innerHTML = html.trim()
      const row = holder.content.firstElementChild
      row.dataset.checkId = id
      row.querySelector("[data-field=check_id]").value = id
      row.querySelector("[data-field=name]").textContent = name
      const displayName = row.querySelector("[data-field=display_name]")
      if (displayName) displayName.placeholder = name
      this.listTarget.appendChild(row)
    }
    button.closest("li")?.remove()
    this.renumber()
  }

  remove(event) {
    const row = event.currentTarget.closest("li")
    if (row.querySelector("input[name$='[id]']")) {
      row.querySelector("[data-field=destroy]").value = "1"
      row.dataset.removed = ""
      row.classList.add("hidden")
    } else {
      row.remove()
    }
    this.renumber()
    this.load()
  }

  up(event) {
    const row = event.currentTarget.closest("li")
    const previous = this.previousKept(row)
    if (previous) previous.before(row)
    this.renumber()
  }

  down(event) {
    const row = event.currentTarget.closest("li")
    const next = this.nextKept(row)
    if (next) next.after(row)
    this.renumber()
  }

  restore(row) {
    row.querySelector("[data-field=destroy]").value = "0"
    delete row.dataset.removed
    row.classList.remove("hidden")
    this.listTarget.appendChild(row)
  }

  renumber() {
    this.keptRows().forEach((row, index) => {
      const position = row.querySelector("[data-field=position]")
      if (position) position.value = index
    })
    const full = this.keptRows().length >= this.maxValue
    this.element.querySelectorAll("[data-action~='status-pages--monitor-picker#add']").forEach((button) => { button.disabled = full })
    this.emptyTarget.classList.toggle("hidden", this.keptRows().length > 0)
  }

  // Results that load after the list is full get disabled too.
  frameTargetConnected(frame) {
    frame.addEventListener("turbo:frame-load", () => this.renumber())
  }

  keptRows() {
    return this.rowTargets.filter((row) => !("removed" in row.dataset) && row.parentElement === this.listTarget)
  }

  keptIds() {
    return this.keptRows().map((row) => row.dataset.checkId)
  }

  previousKept(row) {
    let node = row.previousElementSibling
    while (node && "removed" in node.dataset) node = node.previousElementSibling
    return node
  }

  nextKept(row) {
    let node = row.nextElementSibling
    while (node && "removed" in node.dataset) node = node.nextElementSibling
    return node
  }

  disconnect() {
    clearTimeout(this.timer)
  }
}
