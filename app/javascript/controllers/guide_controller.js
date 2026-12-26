import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["picker", "mode", "controls", "step", "progress", "play", "next", "pace",
    "still", "label", "count", "pip", "card", "feature"]

  connect() {
    this.motion = matchMedia("(prefers-reduced-motion: reduce)")
    this.motionChanged = () => {
      if (this.controlsTarget.hidden) return
      this.stillTarget.checked = this.motion.matches
      this.changeMotion()
    }
    this.motion.addEventListener("change", this.motionChanged)
    this.pickerTarget.hidden = false
    this.switch()
  }

  disconnect() {
    clearInterval(this.timer)
    this.motion.removeEventListener("change", this.motionChanged)
  }

  reset() {
    this.modeTarget.value = "centered"
    this.switch()
  }

  switch() {
    clearInterval(this.timer)
    const mode = this.modeTarget.value
    this.element.dataset.layout = mode
    this.element.classList.remove("still")
    this.random = mode === "random"
    this.controlsTarget.hidden = !this.random && mode !== "onboarding"
    this.cardTargets.forEach(card => {
      card.hidden = false
      card.style.removeProperty("order")
    })
    if (this.controlsTarget.hidden) return

    this.labelTarget.textContent = this.random ? "Still grid" : "Still list"
    this.nextTarget.textContent = this.random ? "Deal another" : "Next"
    this.stillTarget.checked = this.motion.matches
    this.playing = !this.random && !this.motion.matches
    this.delay = 5000
    this.paceTarget.textContent = "5s pace"
    if (this.random) this.shuffle()
    else {
      this.deck = this.featureTargets
      this.show(0)
    }
    this.schedule()
  }

  shuffle() {
    this.deck = this.cardTargets
    for (let i = this.deck.length - 1; i > 0; i--) {
      const j = Math.floor(Math.random() * (i + 1))
      const card = this.deck[i]
      this.deck[i] = this.deck[j]
      this.deck[j] = card
    }
    this.deck.forEach((card, index) => card.style.order = index)
    this.show(0)
  }

  show(index) {
    this.index = index
    const still = this.stillTarget.checked
    this.element.classList.toggle("still", still)
    this.deck.forEach((card, i) => { card.hidden = !still && i !== index })
    if (this.random) {
      this.countTarget.textContent = (index + 1) + " / " + this.deck.length + " seen"
      this.pipTargets.forEach((pip, i) => pip.classList.toggle("seen", i <= index))
    } else {
      this.progressTarget.value = index + 1
      this.stepTargets.forEach((button, i) => button.setAttribute("aria-current", i === index ? "step" : "false"))
    }
  }

  next() {
    if (this.random && this.index === this.deck.length - 1) this.shuffle()
    else this.show((this.index + 1) % this.deck.length)
  }

  previous() {
    this.show((this.index + this.deck.length - 1) % this.deck.length)
  }

  jump(event) {
    this.show(this.stepTargets.indexOf(event.currentTarget))
  }

  changeMotion() {
    this.playing = false
    this.show(this.index)
    this.schedule()
  }

  pace() {
    this.delay = this.delay === 5000 ? 8000 : 5000
    this.paceTarget.textContent = this.delay / 1000 + "s pace"
    this.schedule()
  }

  toggle() {
    this.playing = !this.playing
    this.schedule()
  }

  schedule() {
    clearInterval(this.timer)
    this.playTarget.textContent = this.playing ? "Pause" : (this.random ? "Auto-fade" : "Play")
    if (this.playing) {
      this.timer = setInterval(() => {
        if (!document.hidden && !this.element.querySelector(".visit-list :focus")) this.next()
      }, this.random ? 6000 : this.delay)
    }
  }

  adjust({ currentTarget }) {
    const box = currentTarget.closest(".example")
    const peaks = box.querySelectorAll("[data-score]")
    const baseline = Number(currentTarget.value)
    box.style.setProperty("--baseline", baseline / 5 + "%")
    let approved = 0
    for (const peak of peaks) {
      if (peak.classList.toggle("approved", Number(peak.dataset.score) >= baseline)) approved++
    }
    box.querySelector("[role=status]").textContent = `Baseline ${baseline} · ${approved} of ${peaks.length} approved`
  }
}
