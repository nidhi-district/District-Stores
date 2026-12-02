import * as THREE from 'three'

const CONTROL: [number, number][] = [
  [0, 6],
  [0, -6],
  [0.8, -18],
  [-1.6, -30],
  [-3.4, -42],
  [-1, -54],
  [2.8, -66],
  [4.2, -78],
  [1.8, -90],
  [-2.2, -102],
  [-3.6, -114],
  [-2, -126],
]

const SAMPLES = 1600

/** The walk through the year, as one curve. Everything in the world is placed by distance along it. */
export class Route {
  readonly length: number
  private readonly x = new Float32Array(SAMPLES + 1)
  private readonly z = new Float32Array(SAMPLES + 1)

  constructor() {
    const curve = new THREE.CatmullRomCurve3(CONTROL.map(([x, z]) => new THREE.Vector3(x, 0, z)), false, 'centripetal')
    curve.arcLengthDivisions = 2400
    this.length = curve.getLength()
    const point = new THREE.Vector3()
    for (let i = 0; i <= SAMPLES; i++) {
      curve.getPointAt(i / SAMPLES, point)
      this.x[i] = point.x
      this.z[i] = point.z
    }
  }

  private lookup(s: number, out: THREE.Vector3) {
    const t = THREE.MathUtils.clamp(s / this.length, 0, 1) * SAMPLES
    const i = Math.min(Math.floor(t), SAMPLES - 1)
    const f = t - i
    out.set(this.x[i] + (this.x[i + 1] - this.x[i]) * f, 0, this.z[i] + (this.z[i + 1] - this.z[i]) * f)
    // Past either end the road simply carries straight on.
    if (s < 0) {
      const dx = this.x[1] - this.x[0]
      const dz = this.z[1] - this.z[0]
      const l = Math.hypot(dx, dz)
      out.x += (dx / l) * s
      out.z += (dz / l) * s
    } else if (s > this.length) {
      const dx = this.x[SAMPLES] - this.x[SAMPLES - 1]
      const dz = this.z[SAMPLES] - this.z[SAMPLES - 1]
      const l = Math.hypot(dx, dz)
      out.x += (dx / l) * (s - this.length)
      out.z += (dz / l) * (s - this.length)
    }
    return out
  }

  tangent(s: number, out: THREE.Vector3) {
    const a = this.lookup(s - 0.35, new THREE.Vector3())
    this.lookup(s + 0.35, out).sub(a).normalize()
    return out
  }

  /** A point `side` units to the right of the road's centre and `height` above it. */
  at(s: number, side = 0, height = 0, out = new THREE.Vector3()) {
    const t = this.tangent(s, new THREE.Vector3())
    this.lookup(s, out)
    out.x += -t.z * side
    out.z += t.x * side
    out.y = height
    return out
  }

  /** The rotation that points an object's +Z along the road. */
  yaw(s: number) {
    const t = this.tangent(s, new THREE.Vector3())
    return Math.atan2(t.x, t.z)
  }
}
