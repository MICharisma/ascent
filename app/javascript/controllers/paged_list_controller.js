import { Controller } from "@hotwired/stimulus"

// Only GET requests for the same list stay inside it. Record links, edits
// and nested frames retain their destinations.
export default class extends Controller {
  // A promoted GET snapshots the old list while the new filters are submitting.
  connect() {
    if (!this.element.matches("[busy]:not([src]), [busy][complete]")) return

    this.element.removeAttribute("busy")
    this.element.removeAttribute("aria-busy")
    for (const form of this.element.querySelectorAll("form[data-turbo-frame]")) {
      if (form.method === "get" && form.dataset.turboFrame === this.element.id) form.reset()
    }
  }

  route(event) {
    const control = event.type === "submit" ? event.target : event.target.closest("a[href]")
    if (!this.isListControl(control, event.submitter)) return

    this.scrollToStart = Boolean(control.closest(".pagination"))
    control.dataset.turboFrame = this.element.id
  }

  isListControl(control, submitter) {
    if (control?.closest("turbo-frame") !== this.element) return false
    if (control.matches('[target], [download], [data-turbo-method], [data-turbo-stream], [data-turbo="false"]')) return false
    if (control.dataset.turboFrame && control.dataset.turboFrame !== this.element.id) return false
    if (control.method && control.method !== "get") return false
    if (submitter?.matches("[formaction], [formmethod], [formtarget], [data-turbo-frame]")) return false

    const url = new URL(control.href || control.action)
    return url.origin === location.origin && url.pathname === location.pathname && (!control.href || !url.hash)
  }

  prepare({ detail: { newFrame } }) {
    const active = document.activeElement
    const title = newFrame.dataset.title
    if (title) {
      // Switching states from deep in the place list should reveal the new map.
      if (newFrame.id === "map-explorer") this.scrollToStart = title !== this.element.dataset.title
      this.element.dataset.title = title
      document.title = title
    }
    // Keep the header mounted, but update its trail and counts when a filter changes them.
    const template = newFrame.querySelector("template[data-index-header]")
    if (template) {
      const incoming = template.content.firstElementChild
      const header = this.element.parentElement.querySelector(":scope > header")
      if (!incoming.isEqualNode(header)) header.replaceChildren(...incoming.childNodes)
      template.remove()
    }
    this.focusId = this.element.contains(active) && active.id
    if (newFrame.hasAttribute("data-analytics-result-count")) {
      this.element.dataset.analyticsResultCount = newFrame.dataset.analyticsResultCount
    }
  }

  settle() {
    const field = this.focusId && document.getElementById(this.focusId)
    if (field) field.focus({ preventScroll: true })
    else this.focusList()
    if (this.scrollToStart) this.element.firstElementChild?.scrollIntoView?.({ block: "start" })
    this.scrollToStart = false
  }

  focusList() {
    this.element.setAttribute("tabindex", "-1")
    this.element.focus({ preventScroll: true })
  }
}
