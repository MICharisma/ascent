import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["tools", "category", "item", "search", "expand", "empty"]

  connect() {
    this.toolsTarget.hidden = false
    this.filter()
  }

  choose(event) {
    for (const button of this.categoryTargets) {
      button.setAttribute("aria-pressed", button === event.currentTarget)
    }
    this.filter()
  }

  filter() {
    const selected = this.categoryTargets.find(button => button.ariaPressed === "true")
    const term = this.searchTarget.value.trim().toLowerCase()
    for (const item of this.itemTargets) {
      const matches = selected === this.categoryTarget || selected.textContent === item.dataset.category
      item.hidden = !matches || !item.textContent.toLowerCase().includes(term)
    }
    this.update()
  }

  expand() {
    const open = this.visible.some(item => !item.open)
    for (const item of this.visible) item.open = open
    this.update()
  }

  update() {
    const items = this.visible
    this.emptyTarget.hidden = items.length > 0
    this.expandTarget.disabled = !items.length
    this.expandTarget.textContent = items.length && items.every(item => item.open) ? "Collapse all" : "Open all"
  }

  get visible() {
    return this.itemTargets.filter(item => !item.hidden)
  }
}
