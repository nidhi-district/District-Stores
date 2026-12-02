import * as THREE from 'three'
import type { Route } from './route'

export const PAGES = 12
/** The last ticket. The page after it is the look back over the whole road. */
export const LAST_GATE = 10
export const gateS = (page: number) => 13 + (page - 1) * 11
export const restS = (page: number) => (page === 0 ? 3.2 : page > LAST_GATE ? gateS(LAST_GATE) + 3.4 : gateS(page) - 0.5)

/** Where the person is at a given (fractional) page. */
export function personS(c: number) {
  const clamped = THREE.MathUtils.clamp(c, 0, PAGES - 1)
  const i = Math.min(Math.floor(clamped), PAGES - 2)
  return THREE.MathUtils.lerp(restS(i), restS(i + 1), clamped - i)
}

/** Which side of the road each page's set stands on. */
export const setSide = (page: number) => (page % 2 ? 1 : -1)

type Point = [s: number, side: number, height: number]

interface Shot {
  c: number
  eye: Point
  look: Point
  fov: number
  roll?: number
}

type Move = 'under' | 'crane' | 'across' | 'front'

/** How the camera travels into each page. Index is the page being arrived at. */
const MOVES: Move[] = ['under', 'under', 'under', 'crane', 'across', 'under', 'front', 'across', 'crane', 'under', 'front']

function rest(page: number): Shot {
  if (page === 0) return { c: 0, eye: [12.4, 0.5, 1.6], look: [2, 0, 2.62], fov: 46 }
  if (page > LAST_GATE) {
    const end = gateS(LAST_GATE)
    return { c: page, eye: [end + 19, 1.6, 15], look: [end - 6, 0, 1], fov: 52 }
  }
  const G = gateS(page)
  return { c: page, eye: [G - 10.2, 0, 4.95], look: [G, 0, 4.95], fov: 56 }
}

function travel(page: number): Shot[] {
  const from = page - 1
  if (page > LAST_GATE) {
    const end = gateS(LAST_GATE)
    return [
      { c: from + 0.3, eye: [end - 6, 2, 8.6], look: [end + 2, 0, 5], fov: 54 },
      { c: from + 0.56, eye: [end - 1, 2.6, 11.5], look: [end + 6, 0, 1], fov: 56, roll: 0.03 },
      { c: from + 0.82, eye: [end + 12, 2.6, 14.5], look: [end - 3, 0, 2.5], fov: 52 },
    ]
  }
  const G = gateS(page)
  const side = setSide(page)
  if (page === 1) {
    return [
      { c: 0.3, eye: [9.8, 2.3, 1.5], look: [6, 0, 1.45], fov: 48, roll: 0.03 },
      { c: 0.6, eye: [5.3, 2.3, 1.7], look: [9.3, 0, 1.6], fov: 52, roll: -0.02 },
      { c: 0.85, eye: [3.8, 0.4, 3.4], look: [13, 0, 4.4], fov: 56 },
    ]
  }
  const P = gateS(from)
  const shots: Record<Move, [Point, Point, number, number][]> = {
    under: [
      [[P - 2.4, 0.5, 1.2], [P + 4, 0.3, 1.6], 60, 0.02],
      [[P + 2.2, -side * 0.8, 1.35], [G - 5, side * 4.6, 2.0], 58, side * 0.035],
      [[G - 9.9, side * 0.8, 2.6], [G - 2, 0, 3.6], 57, 0],
    ],
    crane: [
      [[P - 4.5, 0, 9.5], [P + 2, 0, 5], 54, 0],
      [[P + 1.6, -side * 1.4, 10.4], [G - 5.5, side * 4.6, 1.5], 56, side * 0.03],
      [[G - 10.8, -side * 0.6, 6.5], [G, 0, 4.4], 56, 0],
    ],
    across: [
      [[P - 6, -side * 2.7, 3.2], [P, side * 0.5, 3], 56, -side * 0.02],
      [[P + 1.4, -side * 3.1, 2.0], [G - 5.5, side * (page === 4 ? 8.5 : 4.8), page === 4 ? 2.7 : 1.9], page === 4 ? 62 : 54, 0],
      [[G - 10.4, -side * 1.4, 3.3], [G, 0, 4.2], 56, 0],
    ],
    front: [
      [[P - 3.5, side * 2.8, 1.7], [P + 2, 0, 1.6], 52, side * 0.025],
      [[P + 9.4, -side * 2.2, 1.5], [P + 5.6, 0, 1.25], 44, 0],
      [[G - 8.7, side * 1.1, 3.6], [G, 0, 4.4], 56, 0],
    ],
  }
  return shots[MOVES[page]].map(([eye, look, fov, roll], index) => ({ c: from + [0.3, 0.56, 0.82][index], eye, look, fov, roll }))
}

/** A C2 cubic spline, so the camera's acceleration never jumps between shots. */
class Spline {
  private readonly m: Float64Array[] = []

  constructor(private readonly xs: number[], private readonly ys: number[][]) {
    const n = xs.length
    for (let d = 0; d < ys[0].length; d++) {
      const a = new Float64Array(n)
      const b = new Float64Array(n).fill(1)
      const c = new Float64Array(n)
      const r = new Float64Array(n)
      for (let i = 1; i < n - 1; i++) {
        const h0 = xs[i] - xs[i - 1]
        const h1 = xs[i + 1] - xs[i]
        a[i] = h0
        b[i] = 2 * (h0 + h1)
        c[i] = h1
        r[i] = 6 * ((ys[i + 1][d] - ys[i][d]) / h1 - (ys[i][d] - ys[i - 1][d]) / h0)
      }
      for (let i = 1; i < n; i++) {
        const w = a[i] / b[i - 1]
        b[i] -= w * c[i - 1]
        r[i] -= w * r[i - 1]
      }
      const m = new Float64Array(n)
      m[n - 1] = r[n - 1] / b[n - 1]
      for (let i = n - 2; i >= 0; i--) m[i] = (r[i] - c[i] * m[i + 1]) / b[i]
      this.m.push(m)
    }
  }

  sample(x: number, out: number[]) {
    const { xs, ys } = this
    const t = THREE.MathUtils.clamp(x, xs[0], xs[xs.length - 1])
    let lo = 0
    let hi = xs.length - 1
    while (hi - lo > 1) {
      const mid = (lo + hi) >> 1
      if (xs[mid] > t) hi = mid
      else lo = mid
    }
    const h = xs[hi] - xs[lo]
    const A = (xs[hi] - t) / h
    const B = (t - xs[lo]) / h
    for (let d = 0; d < out.length; d++) {
      const m = this.m[d]
      out[d] = A * ys[lo][d] + B * ys[hi][d] + (((A * A * A - A) * m[lo] + (B * B * B - B) * m[hi]) * h * h) / 6
    }
    return out
  }
}

export class CameraPath {
  private readonly spline: Spline
  private readonly value = new Array<number>(8).fill(0)

  constructor(route: Route) {
    const shots: Shot[] = [rest(0)]
    for (let page = 1; page < PAGES; page++) shots.push(...travel(page), rest(page))
    const eye = new THREE.Vector3()
    const look = new THREE.Vector3()
    const ys = shots.map((shot) => {
      route.at(shot.eye[0], shot.eye[1], shot.eye[2], eye)
      route.at(shot.look[0], shot.look[1], shot.look[2], look)
      return [eye.x, eye.y, eye.z, look.x, look.y, look.z, shot.fov, shot.roll ?? 0]
    })
    this.spline = new Spline(shots.map((shot) => shot.c), ys)
  }

  apply(c: number, camera: THREE.PerspectiveCamera, time: number) {
    const v = this.spline.sample(c, this.value)
    // A slow breath while resting, so the world never looks frozen.
    const still = 1 - Math.min(Math.abs(c - Math.round(c)) * 5, 1)
    camera.position.set(v[0] + Math.sin(time * 0.5) * 0.05 * still, v[1] + Math.sin(time * 0.7) * 0.035 * still, v[2])
    camera.up.set(0, 1, 0)
    camera.lookAt(v[3], v[4], v[5])
    camera.rotateZ(v[7])
    // Keep the ticket's full width on narrow phones.
    const fit = camera.aspect < 0.47 ? 0.47 / camera.aspect : 1
    const fov = THREE.MathUtils.radToDeg(2 * Math.atan(Math.tan(THREE.MathUtils.degToRad(v[6] / 2)) * fit))
    if (Math.abs(fov - camera.fov) > 1e-3) {
      camera.fov = fov
      camera.updateProjectionMatrix()
    }
  }
}
