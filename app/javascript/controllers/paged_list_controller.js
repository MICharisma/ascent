import { Controller } from "@hotwired/stimulus"

// Only GET requests for the same list stay inside it. Record links, edits
// and nested frames retain their destinations.
export default class extends Controller {
  route(event) {
    const control = event.type === "submit" ? event.target : event.target.closest("a[href]")
    if (!this.isListControl(control, event.submitter)) return

    this.paging = Boolean(control.closest(".pagination"))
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
    if (newFrame.dataset.title) document.title = newFrame.dataset.title
    this.focusId = this.element.contains(active) && active.id
    if (newFrame.hasAttribute("data-analytics-result-count")) {
      this.element.dataset.analyticsResultCount = newFrame.dataset.analyticsResultCount
    }
  }

  settle() {
    const field = this.focusId && document.getElementById(this.focusId)
    if (field) field.focus({ preventScroll: true })
    else this.focusList()
    if (this.paging) this.element.firstElementChild?.scrollIntoView?.({ block: "start" })
    this.paging = false
  }

  focusList() {
    this.element.setAttribute("tabindex", "-1")
    this.element.focus({ preventScroll: true })
  }
}
