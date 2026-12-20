// Scalar JS port of Orion Reed's PyTorch energy/fluence algorithm from Light Study.
const floats = length => new Float32Array(length)

// Precompute ray joins for both sweep orientations and all colors. A ray
// spanning L rows with displacement d joins two half-rays p and q. For an
// odd d we average the two possible midpoints. Identical joins count once.
function build(size) {
  const width = size + 1 // The extra column absorbs rays crossing the edge.
  const levels = []
  for (let span = 1; span <= size; span *= 2) {
    const rows = size / span
    const runs = []
    for (let d = -span; d <= span; d++) {
      const angle = Math.atan(Math.min(1, (d + 0.5) / span))
                  - Math.atan(Math.max(-1, (d - 0.5) / span))
      const shifts = span === 1 ? [d] : d % 2 ? [Math.floor(d / 2), Math.ceil(d / 2)] : [d / 2]
      const share = 1 / shifts.length
      const weight = share * angle / 2 // Fluence is half the energy gradient.
      for (const a of shifts) {
        for (let y = 0; y < rows; y++) {
          const i = ((d + span) * rows + y) * width
          // The first level reads two cells. Higher levels read even and
          // odd rows of the previous level's directional ray bundles.
          const p = span === 1 ? y * width : ((a + span / 2) * rows * 2 + 2 * y) * width
          const q = span === 1 ? y * width : ((d - a + span / 2) * rows * 2 + 2 * y + 1) * width
          // Store a contiguous run of columns up to each wrap, so the
          // inner loops need no per-pixel index tables or modulo.
          for (let x = 0; x < width;) {
            const shifted = (x + a + width) % width
            const count = Math.min(width - x, width - shifted)
            runs.push({ i: i + x, p: p + x, q: q + shifted, count, share, weight })
            x += count
          }
        }
      }
    }
    levels.push({ runs, length: rows * width * (2 * span + 1) })
  }
  return levels
}

function walls(runs, t, next) {
  next.fill(0)
  for (const { i, p, q, count, share } of runs) {
    for (let j = 0; j < count; j++) next[i + j] += share * t[p + j] * t[q + j]
  }
}

// Composite radiance from the right and left ends of each half-ray.
function forward(runs, { r, l, t }, next) {
  next.r.fill(0)
  next.l.fill(0)
  for (const { i, p, q, count, share } of runs) {
    for (let j = 0; j < count; j++) {
      next.r[i + j] += share * (r[q + j] + t[q + j] * r[p + j])
      next.l[i + j] += share * (l[p + j] + t[p + j] * l[q + j])
    }
  }
}

// Reverse-mode derivative with respect to emission. Each join contributes
// its own weighted r[p] * l[q] energy and the gradient from longer rays.
function reverse(runs, { r, l, t, dr, dl }, next) {
  dr.fill(0)
  dl.fill(0)
  for (const { i, p, q, count, share, weight } of runs) {
    for (let j = 0; j < count; j++) {
      const a = p + j, b = q + j
      const u = next.dr[i + j] * share, v = next.dl[i + j] * share
      dr[a] += weight * l[b] + u * t[b]
      dl[b] += weight * r[a] + v * t[a]
      dr[b] += u
      dl[a] += v
    }
  }
}

/** Square, row-major Float32Array fields. Call setOpacity after each wall
 * change, then fluence(emission, out) with separate buffers for each solve. */
export function createTransport(size = 128) {
  if (!Number.isInteger(size) || size < 4 || size > 256 || (size & (size - 1))) {
    throw new RangeError('size must be a power of 2 from 4 to 256')
  }
  const width = size + 1
  const levels = build(size)
  const last = levels.length - 1
  // Only transmission depends on orientation. Share the radiance and
  // gradient scratch space. The final level contributes energy only.
  const scratch = levels.map((_, k) => {
    const n = k === 0 ? size * width : levels[k - 1].length
    return { r: floats(n), l: floats(n), dr: floats(n), dl: floats(n) }
  })
  const zero = floats(levels[last].length)

  function sweep(transpose) {
    const layers = scratch.map(layer => ({ ...layer, t: floats(layer.r.length) }))
    layers.push({ dr: zero, dl: zero })
    const base = layers[0]
    const index = (x, y) => transpose ? x * size + y : y * size + x

    function update(opacity) {
      for (let y = 0; y < size; y++) {
        for (let x = 0; x < size; x++) base.t[y * width + x] = 1 - opacity[index(x, y)]
      }
      for (let k = 0; k < last; k++) walls(levels[k].runs, layers[k].t, layers[k + 1].t)
    }

    function add(emission, out) {
      for (let y = 0; y < size; y++) {
        for (let x = 0; x < size; x++) {
          base.r[y * width + x] = base.l[y * width + x] = emission[index(x, y)]
        }
      }
      for (let k = 0; k < last; k++) forward(levels[k].runs, layers[k], layers[k + 1])
      for (let k = last; k >= 0; k--) reverse(levels[k].runs, layers[k], layers[k + 1])
      for (let y = 0; y < size; y++) {
        for (let x = 0; x < size; x++) {
          out[index(x, y)] += base.dr[y * width + x] + base.dl[y * width + x]
        }
      }
    }
    return { update, add }
  }

  const vertical = sweep(false)
  const horizontal = sweep(true)
  let opacity

  function setOpacity(next) {
    if (next.length !== size * size) throw new RangeError('opacity must have size² cells')
    opacity = next
    vertical.update(next)
    horizontal.update(next)
  }

  function incident(emission, out) {
    if (emission.length !== size * size || out.length !== size * size) {
      throw new RangeError('emission and out must have size² cells')
    }
    if (emission === out || opacity === out) throw new TypeError('out must be a separate buffer')
    out.fill(0)
    vertical.add(emission, out)
    horizontal.add(emission, out)
    return out
  }

  function fluence(emission, out) {
    incident(emission, out)
    for (let i = 0; i < out.length; i++) {
      if (opacity[i] > 0) out[i] = 2 * Math.PI * emission[i]
    }
    return out
  }

  setOpacity(floats(size * size))
  return { setOpacity, fluence, incident }
}
