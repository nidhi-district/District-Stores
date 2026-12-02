/** Quintic that starts from the current position, speed and acceleration, and lands at rest. */
class Glide {
  private readonly k: number[]

  constructor(p0: number, v0: number, a0: number, private readonly p1: number, readonly duration: number) {
    const T = duration
    const d = p1 - p0
    this.k = [
      p0,
      v0,
      a0 / 2,
      (20 * d - 12 * v0 * T - 3 * a0 * T * T) / (2 * T ** 3),
      (-30 * d + 16 * v0 * T + 3 * a0 * T * T) / (2 * T ** 4),
      (12 * d - 6 * v0 * T - a0 * T * T) / (2 * T ** 5),
    ]
  }

  at(t: number): [number, number, number] {
    if (t >= this.duration) return [this.p1, 0, 0]
    const [a, b, c, d, e, f] = this.k
    return [
      a + t * (b + t * (c + t * (d + t * (e + t * f)))),
      b + t * (2 * c + t * (3 * d + t * (4 * e + t * 5 * f))),
      2 * c + t * (6 * d + t * (12 * e + t * 20 * f)),
    ]
  }
}

/** Seconds for a whole page. Short enough to feel like a scroll, long enough to watch the card grow. */
const FULL_MOVE = 1.05
/** How far the finger travels, as a share of screen height, to move one whole page. */
const REACH = 0.72
/** Trackpads and wheels keep firing after the fingers lift. A gesture ends after this much quiet. */
const WHEEL_QUIET = 220

/**
 * The card follows the finger one to one, then settles on the nearest heading. Any real swipe finishes the
 * move to the next heading by itself, it never skips one, and a new swipe picks up mid-flight without a jolt.
 * One wheel or trackpad gesture is one page, however long its momentum lasts.
 */
export class Pager {
  c: number
  target: number
  private v = 0
  private a = 0
  private glide: Glide | null = null
  private clock = 0
  private drag: { id: number; y: number; from: number; base: number; goal: number; lastY: number; lastT: number; speed: number } | null = null
  private wheel: { last: number; sum: number; used: boolean } | null = null
  private readonly stop: () => void

  constructor(
    element: HTMLElement,
    private readonly count: number,
    start: number,
    private readonly onTarget: (page: number) => void,
    private readonly onArrive: (page: number) => void,
  ) {
    this.c = start
    this.target = start

    const down = (event: PointerEvent) => {
      if (this.drag || (event.target as HTMLElement).closest('button')) return
      element.setPointerCapture(event.pointerId)
      this.glide = null
      const base = Math.round(this.c)
      this.drag = { id: event.pointerId, y: event.clientY, from: this.c, base, goal: this.c, lastY: event.clientY, lastT: event.timeStamp, speed: 0 }
    }
    const move = (event: PointerEvent) => {
      const drag = this.drag
      if (!drag || drag.id !== event.pointerId) return
      const reach = element.clientHeight * REACH
      let goal = drag.from + (drag.y - event.clientY) / reach
      const low = Math.max(drag.base - 1, 0)
      const high = Math.min(drag.base + 1, this.count - 1)
      // Past the first and last heading the card gives a little, then stops.
      if (goal < low) goal = low - rubber(low - goal)
      else if (goal > high) goal = high + rubber(goal - high)
      drag.goal = goal
      const elapsed = Math.max(event.timeStamp - drag.lastT, 1)
      drag.speed = drag.speed * 0.5 + (((drag.lastY - event.clientY) / reach) * 1000 * 0.5) / elapsed
      drag.lastY = event.clientY
      drag.lastT = event.timeStamp
    }
    const up = (event: PointerEvent) => {
      const drag = this.drag
      if (!drag || drag.id !== event.pointerId) return
      this.drag = null
      const stale = event.timeStamp - drag.lastT > 90
      const speed = stale ? 0 : drag.speed
      const travelled = drag.goal - drag.base
      let next = Math.round(clamp(drag.goal, drag.base - 1, drag.base + 1))
      if (travelled > 0.12 || speed > 0.5) next = drag.base + 1
      else if (travelled < -0.12 || speed < -0.5) next = drag.base - 1
      // A plain tap leaves the journey where it is.
      if (Math.abs(drag.y - event.clientY) < 6) next = drag.base
      // The finger's acceleration is noise; only its speed carries into the settle.
      this.a = 0
      this.goTo(next)
    }
    const wheel = (event: WheelEvent) => {
      event.preventDefault()
      const now = performance.now()
      const delta = event.deltaMode === 1 ? event.deltaY * 32 : event.deltaY
      if (!this.wheel || now - this.wheel.last > WHEEL_QUIET) this.wheel = { last: now, sum: 0, used: false }
      this.wheel.last = now
      if (this.wheel.used) return
      this.wheel.sum += delta
      if (Math.abs(this.wheel.sum) < 24) return
      this.wheel.used = true
      this.goTo(this.target + Math.sign(this.wheel.sum))
    }
    const key = (event: KeyboardEvent) => {
      if (['ArrowDown', 'ArrowRight', 'PageDown', ' '].includes(event.key)) this.goTo(this.target + 1)
      else if (['ArrowUp', 'ArrowLeft', 'PageUp'].includes(event.key)) this.goTo(this.target - 1)
    }
    element.addEventListener('pointerdown', down)
    element.addEventListener('pointermove', move)
    element.addEventListener('pointerup', up)
    element.addEventListener('pointercancel', up)
    element.addEventListener('wheel', wheel, { passive: false })
    window.addEventListener('keydown', key)
    this.stop = () => {
      element.removeEventListener('pointerdown', down)
      element.removeEventListener('pointermove', move)
      element.removeEventListener('pointerup', up)
      element.removeEventListener('pointercancel', up)
      element.removeEventListener('wheel', wheel)
      window.removeEventListener('keydown', key)
    }
  }

  goTo(page: number) {
    const next = Math.max(0, Math.min(this.count - 1, page))
    const changed = next !== this.target
    this.target = next
    const distance = Math.abs(next - this.c)
    if (distance < 1e-4) {
      this.c = next
      this.v = this.a = 0
      this.glide = null
      if (changed) this.onTarget(next)
      return
    }
    // Walking it again rewinds the whole road, so a long move takes longer, but never drags.
    const duration = Math.max(0.42, FULL_MOVE * Math.sqrt(Math.min(distance, 1))) + Math.min(Math.max(distance - 1, 0) * 0.22, 2.2)
    // Carry the current speed, but never so much that the settle overshoots the heading.
    const toward = Math.sign(next - this.c)
    const limit = ((Math.sign(this.v) === toward ? 1.7 : 0.8) * distance) / duration
    this.v = clamp(this.v, -limit, limit)
    this.a = clamp(this.a, -limit * 4, limit * 4)
    this.glide = new Glide(this.c, this.v, this.a, next, duration)
    this.clock = 0
    if (changed) this.onTarget(next)
  }

  /** Debug only: hold the journey at a fractional position. */
  seek(c: number) {
    this.glide = null
    this.drag = null
    this.c = c
    this.v = this.a = 0
  }

  update(dt: number) {
    if (this.drag) {
      const previous = this.v
      const before = this.c
      this.c += (this.drag.goal - this.c) * (1 - Math.exp(-28 * dt))
      this.v = dt > 0 ? (this.c - before) / dt : 0
      this.a = dt > 0 ? (this.v - previous) / dt : 0
      return
    }
    if (!this.glide) return
    this.clock += dt
    const [c, v, a] = this.glide.at(this.clock)
    this.c = c
    this.v = v
    this.a = a
    if (this.clock >= this.glide.duration) {
      this.glide = null
      this.onArrive(this.target)
    }
  }

  dispose() {
    this.stop()
  }
}

const clamp = (value: number, low: number, high: number) => Math.min(high, Math.max(low, value))
/** Diminishing give past an end, in pages. */
const rubber = (over: number) => 0.18 * (1 - Math.exp(-over / 0.18))
