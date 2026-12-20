import { Controller } from "@hotwired/stimulus"

// Each link and statement has its own form. An adjacent Save or Move
// must leave a half-written entry alone, including its Active checkbox.
export default class extends Controller {
  edit({ target }) {
    target.form.dataset.edited = "true"
  }

  submit({ target: form }) {
    delete form.dataset.edited
    form.removeAttribute("data-turbo-permanent")
  }

  prepare({ detail: { newFrame } }) {
    for (const form of this.element.querySelectorAll("form[data-edited]")) {
      form.setAttribute("data-turbo-permanent", "")
      newFrame.querySelector(`#${form.id}`)?.setAttribute("data-turbo-permanent", "")
    }
    this.positions = new Map()
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return
    for (const item of this.items()) this.positions.set(item.id, item.getBoundingClientRect().top)
  }

  reorder() {
    if (!this.positions.size) return
    for (const item of this.items()) {
      const from = this.positions.get(item.id)
      const dy = from - item.getBoundingClientRect().top
      if (dy === 0) continue
      const start = from == null ? { opacity: 0, transform: "translateY(16px)" } : { transform: `translateY(${dy}px)` }
      item.animate?.([start, { opacity: 1, transform: "none" }], { duration: 360, easing: "cubic-bezier(.22,1,.36,1)" })
    }
  }

  items() {
    return this.element.querySelectorAll(".influencer-content-item")
  }
}
