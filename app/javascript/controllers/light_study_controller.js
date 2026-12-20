import { Controller } from "@hotwired/stimulus"

// The SVG is also the still illustration when scripting or canvas is unavailable.
export default class extends Controller {
  static values = { height: Number }

  async connect() {
    const image = this.element.querySelector("img")
    if (!image.decode) return

    const lifetime = this.lifetime = new AbortController()
    const { signal } = lifetime
    const ready = await image.decode().then(() => true, () => false)
    if (!ready || signal.aborted) return

    const { createTransport } = await import("light-study")
    if (signal.aborted) return
    const canvas = this.element.querySelector("canvas")
    const context = canvas.getContext("2d")
    if (!context) return

    this.paint = lighting(context, image, createTransport, this.heightValue / 100)
    this.slider = this.element.querySelector("input")
    this.slider.hidden = false
    this.slider.addEventListener("input", () => this.move(this.slider.valueAsNumber), { signal })
    this.element.addEventListener("pointermove", event => this.follow(event), { signal })
    this.element.addEventListener("pointerdown", event => this.follow(event), { signal })
    if (matchMedia("(prefers-reduced-motion: reduce)").matches) {
      this.paint(this.slider.valueAsNumber)
    } else {
      this.sweep()
    }
  }

  disconnect() {
    this.lifetime?.abort()
    cancelAnimationFrame(this.frame)
    this.paint = null
    if (this.slider) this.slider.hidden = true
  }

  sweep() {
    const start = performance.now()
    const end = this.slider.valueAsNumber
    const step = now => {
      const t = Math.min(1, (now - start) / 2600)
      this.paint(end - 34 * (1 - t) ** 2)
      if (t < 1) this.frame = requestAnimationFrame(step)
    }
    this.frame = requestAnimationFrame(step)
  }

  follow(event) {
    const { left, width } = this.element.getBoundingClientRect()
    this.slider.value = 100 * (event.clientX - left) / width
    this.move(this.slider.valueAsNumber)
  }

  move(position) {
    cancelAnimationFrame(this.frame)
    this.frame = requestAnimationFrame(() => this.paint(position))
  }
}

// Sample the actual glyphs, including their gaps. The sky transmits light,
// while denser runs of ink cast shadows through Light Study's ray sweeps.
function lighting(context, image, createTransport, height) {
  const { canvas } = context
  const n = canvas.width
  const transport = createTransport(n)
  const opacity = new Float32Array(n * n)
  const source = new Float32Array(n * n)
  const light = new Float32Array(n * n)
  const tint = getComputedStyle(canvas).color
  const pixels = context.createImageData(n, n)
  const mask = document.createElement("canvas")
  mask.width = mask.height = n * 4
  const ink = mask.getContext("2d")
  ink.drawImage(image, 0, 0, mask.width, mask.height)
  const alpha = ink.getImageData(0, 0, mask.width, mask.height).data
  for (let i = 0; i < alpha.length / 4; i++) {
    const cell = Math.floor(i / (16 * n)) * n + Math.floor(i / 4) % n
    opacity[cell] += alpha[i * 4 + 3] / (16 * 255)
  }
  transport.setOpacity(opacity)

  return position => {
    const x = (0.04 + 0.92 * position / 100) * n
    const y = height * n
    canvas.parentElement.style.setProperty("--light-x", (100 * x / n) + "%")
    source.fill(0)
    for (let row = Math.floor(y) - 2; row <= Math.floor(y) + 2; row++) {
      for (let col = Math.floor(x) - 2; col <= Math.floor(x) + 2; col++) {
        const radius = Math.hypot(col + 0.5 - x, row + 0.5 - y)
        source[row * n + col] = Math.max(0, 2 - radius)
      }
    }
    transport.incident(source, light)
    for (let i = 0; i < light.length; i++) {
      pixels.data[4 * i + 3] = 255 * light[i] / (light[i] + 0.78)
    }
    context.putImageData(pixels, 0, 0)
    context.globalCompositeOperation = "source-in"
    context.fillStyle = tint
    context.fillRect(0, 0, n, n)
  }
}
