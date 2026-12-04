import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="dropdown"
export default class extends Controller {
  static targets = ["menu", "trigger"]

  connect() {
    this.log("Dropdown controller connected")
    this.boundOutsideClick = this.handleOutsideClick.bind(this)
    this.boundKeydown = this.handleKeydown.bind(this)
    this.closeDropdown()
    document.addEventListener("click", this.boundOutsideClick)
    document.addEventListener("keydown", this.boundKeydown)
  }

  disconnect() {
    document.removeEventListener("click", this.boundOutsideClick)
    document.removeEventListener("keydown", this.boundKeydown)
  }

  toggle() {
    if (this.isOpen()) {
      this.closeDropdown()
    } else {
      this.openDropdown()
    }
  }

  openDropdown() {
    this.element.setAttribute("data-dropdown-open", "true")
    if (this.hasTriggerTarget) this.triggerTarget.setAttribute("aria-expanded", "true")
    this.log("Dropdown opened")
  }

  closeDropdown() {
    this.element.setAttribute("data-dropdown-open", "false")
    if (this.hasTriggerTarget) this.triggerTarget.setAttribute("aria-expanded", "false")
    this.log("Dropdown closed")
  }

  isOpen() {
    return this.element.getAttribute("data-dropdown-open") === "true"
  }

  handleOutsideClick(event) {
    if (this.isOpen() && !this.element.contains(event.target)) {
      this.closeDropdown()
      this.log("Dropdown closed by outside click")
    }
  }

  handleKeydown(event) {
    if (event.key === "Escape" && this.isOpen()) {
      this.closeDropdown()
      if (this.hasTriggerTarget) this.triggerTarget.focus()
    }
  }

  log(message) {
    if (this.logLevel && this.logLevel !== 'none') {
      console.log(`[Dropdown] ${message}`)
    }
  }

  get logLevel() {
    return this.data.get("logLevel") || "info"
  }
}