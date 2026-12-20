import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["form", "query", "matches"]

  disconnect() {
    clearTimeout(this.timer)
  }

  search(event) {
    this.clear()
    const query = this.queryTarget.value.trim()
    if (event.isComposing || query.length < 2) return
    this.pending = query
    this.timer = setTimeout(() => {
      const url = new URL(this.formTarget.action)
      url.search = new URLSearchParams(new FormData(this.formTarget))
      url.searchParams.set("q", query)
      this.matchesTarget.src = url.href
    }, 220)
  }

  show() {
    const query = this.matchesTarget.firstElementChild?.dataset.query
    this.matchesTarget.hidden = !this.pending || this.pending !== query
  }

  navigate(event) {
    if (event.isComposing || !this.pending) return
    if (event.key === "Escape") {
      event.preventDefault()
      this.clear()
      this.queryTarget.focus()
    } else if (!this.matchesTarget.hidden && ["ArrowDown", "ArrowUp"].includes(event.key)) {
      const options = [this.queryTarget, ...this.matchesTarget.querySelectorAll("a")]
      const index = options.indexOf(event.target)
      if (index < 0 || options.length === 1) return
      event.preventDefault()
      const step = event.key === "ArrowDown" ? 1 : -1
      options[(index + step + options.length) % options.length].focus()
    }
  }

  clear() {
    clearTimeout(this.timer)
    this.pending = null
    this.matchesTarget.hidden = true
    this.matchesTarget.removeAttribute("src")
  }
}
