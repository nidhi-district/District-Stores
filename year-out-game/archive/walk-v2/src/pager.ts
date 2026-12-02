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

const FULL_MOVE = 2.3

/**
 * Turns any swipe into one finished move: past a small threshold the journey carries on to the next
 * heading by itself. It never skips a heading, and a new swipe picks up mid-flight without a jolt.
 */
export class Pager {
  c: number
  target: number
  private v = 0
  private a = 0
  private glide: Glide | null = null
  private clock = 0
  private drag: { id: number; y: number; from: number; base: number; goal: number; lastY: number; lastT: number; speed: number } | null = null
  private wheelLock = 0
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
      this.drag = { id: event.pointerId, y: event.clientY, from: this.c, base: this.target, goal: this.c, lastY: event.clientY, lastT: event.timeStamp, speed: 0 }
    }
    const move = (event: PointerEvent) => {
      const drag = this.drag
      if (!drag || drag.id !== event.pointerId) return
      const reach = element.clientHeight * 0.62
      const low = Math.max(drag.base - 1, 0)
      const high = Math.min(drag.base + 1, this.count - 1)
      drag.goal = Math.min(high, Math.max(low, drag.from + (drag.y - event.clientY) / reach))
      const elapsed = Math.max(event.timeStamp - drag.lastT, 1)
      drag.speed = drag.speed * 0.6 + (((drag.lastY - event.clientY) / reach) * 1000 * 0.4) / elapsed
      drag.lastY = event.clientY
      drag.lastT = event.timeStamp
    }
    const up = (event: PointerEvent) => {
      const drag = this.drag
      if (!drag || drag.id !== event.pointerId) return
      this.drag = null
      const stale = event.timeStamp - drag.lastT > 110
      const speed = stale ? 0 : drag.speed
      const travelled = drag.goal - drag.base
      let next = drag.base
      if (travelled > 0.09 || speed > 0.34) next = drag.base + 1
      else if (travelled < -0.09 || speed < -0.34) next = drag.base - 1
      // A plain tap leaves the journey where it is.
      if (Math.abs(drag.y - event.clientY) < 6) next = drag.base
      this.goTo(next)
    }
    const wheel = (event: WheelEvent) => {
      event.preventDefault()
      const now = performance.now()
      if (now < this.wheelLock || Math.abs(event.deltaY) < 6) return
      this.wheelLock = now + 1500
      this.goTo(this.target + Math.sign(event.deltaY))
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
    this.glide = new Glide(this.c, this.v, this.a, next, Math.max(0.55, FULL_MOVE * Math.sqrt(Math.min(distance, 1))))
    this.clock = 0
    if (changed) this.onTarget(next)
  }

  update(dt: number) {
    if (this.drag) {
      const previous = this.v
      const before = this.c
      this.c += (this.drag.goal - this.c) * (1 - Math.exp(-18 * dt))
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
