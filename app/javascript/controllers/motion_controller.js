import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

export default class extends Controller {
  prefersReducedMotion() {
    return window.matchMedia("(prefers-reduced-motion: reduce)").matches
  }

  reveal({ target: frame }) {
    if (frame.id === "residence-claim") this.focusPreview(frame)
    if (frame.id === "residence-history") {
      const heading = frame.querySelector(".claim-errors, h1")
      if (heading) this.focusSection(heading)
    }
    if (this.prefersReducedMotion()) return
    if (frame.id === "mountain-editor") {
      this.raiseRows(frame.querySelectorAll(".flash-messages, .save-bar, .mountain-sharing, .approved-item"))
      return
    }
    const rows = frame.querySelectorAll(
      ".residence-item, .election-row, .claim-place, .suggestion-card, .map-place-links li, .list-row:not([data-reveal-target]), .mountain-race-card"
    )
    if (rows.length) this.raiseRows(rows)
    else if (frame.matches('[id^="card_candidacy_"]')) this.raiseRows(frame.children)
  }

  focusPreview(frame) {
    const title = frame.querySelector(".claim-summary, .ballot-empty") && frame.querySelector("h1")
    if (title) this.focusSection(title)
  }

  focusSection(element) {
    element.tabIndex = -1
    element.focus({ preventScroll: true })
    element.scrollIntoView?.({ block: "nearest" })
  }

  raiseRows(rows) {
    Array.from(rows).slice(0, 9).forEach((row, index) => {
      row.animate?.([
        { opacity: .2, transform: "translateY(18px)" },
        { opacity: 1, transform: "translateY(0)" }
      ], { duration: 380, delay: index * 35, easing: "cubic-bezier(.22,1,.36,1)", fill: "backwards" })
    })
  }

  feedback(event) {
    if (this.prefersReducedMotion() || !["replace", "update"].includes(event.target.action)) return
    const render = event.detail.render
    event.detail.render = async stream => {
      await render(stream)
      const updated = document.getElementById(stream.target)
      if (!updated) return
      if (updated.id === "your-vote") this.raiseRows(updated.querySelectorAll(".approved-item"))
      this.markChange(updated)
    }
  }

  markChange(element) {
    element.animate?.([
      { boxShadow: "0 0 0 3px var(--brand-summit)", backgroundColor: "var(--brand-summit-wash)" },
      { boxShadow: "0 0 0 0 transparent" }
    ], { duration: 560, easing: "ease-out" })
  }

  // Nudges each required answer that was left out.
  point({ target: field }) {
    if (this.prefersReducedMotion()) return
    const answer = field.type === "radio" ? field.closest("fieldset") : field
    answer.animate?.([
      { translate: "0" }, { translate: "-6px" }, { translate: "5px" }, { translate: "-3px" }, { translate: "0" }
    ], { duration: 340, easing: "ease-out" })
  }

  redirect(event) {
    const { response } = event.detail
    if (!response.redirected || new URL(response.url).origin !== location.origin) return
    event.preventDefault()
    Turbo.visit(response.url)
  }
}
