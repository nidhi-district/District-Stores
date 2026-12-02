import * as THREE from 'three'
import { type CounterSlot, digitStrip, POSTER } from '../posters'
import { D } from './palette'
import { cameraS, cardS, EYE, LAST_CARD, REST } from './camera'
import type { Route } from './route'

export const TICKET = { width: 3.96, height: 3.96 * (POSTER.h / POSTER.w), depth: 0.1 }
/** Cards are sized so a resting card fills the phone's width with a little margin. */
const CARD_SCALE = 0.725

function ticketShape() {
  const w = TICKET.width / 2
  const h = TICKET.height / 2
  const r = 0.17
  const n = 0.15
  const tear = h - TICKET.height * (POSTER.tear / POSTER.h)
  const shape = new THREE.Shape()
  shape.moveTo(-w + r, -h)
  shape.lineTo(w - r, -h)
  shape.quadraticCurveTo(w, -h, w, -h + r)
  shape.lineTo(w, tear - n)
  shape.absarc(w, tear, n, -Math.PI / 2, Math.PI / 2, true)
  shape.lineTo(w, h - r)
  shape.quadraticCurveTo(w, h, w - r, h)
  shape.lineTo(-w + r, h)
  shape.quadraticCurveTo(-w, h, -w, h - r)
  shape.lineTo(-w, tear + n)
  shape.absarc(-w, tear, n, Math.PI / 2, -Math.PI / 2, true)
  shape.lineTo(-w, -h + r)
  shape.quadraticCurveTo(-w, -h, -w + r, -h)
  return shape
}

let bodyGeometry: THREE.BufferGeometry | null = null
let faceGeometry: THREE.BufferGeometry | null = null
let backMaterial: THREE.Material | null = null
let edgeMaterial: THREE.Material | null = null
let shadowTexture: THREE.CanvasTexture | null = null
let stripTexture: THREE.CanvasTexture | null = null

function sharedParts() {
  if (bodyGeometry && faceGeometry) return
  const shape = ticketShape()
  bodyGeometry = new THREE.ExtrudeGeometry(shape, { depth: TICKET.depth, bevelEnabled: false, curveSegments: 10 })
  bodyGeometry.translate(0, 0, -TICKET.depth)
  faceGeometry = new THREE.ShapeGeometry(shape, 10)
  const position = faceGeometry.attributes.position
  const uv = faceGeometry.attributes.uv
  for (let i = 0; i < position.count; i++) {
    uv.setXY(i, position.getX(i) / TICKET.width + 0.5, position.getY(i) / TICKET.height + 0.5)
  }
  faceGeometry.translate(0, 0, 0.004)

  backMaterial = new THREE.MeshBasicMaterial({ color: D.surface, toneMapped: false })
  edgeMaterial = new THREE.MeshBasicMaterial({ color: D.purple, toneMapped: false })

  const blob = document.createElement('canvas')
  blob.width = blob.height = 128
  const b = blob.getContext('2d')!
  const fall = b.createRadialGradient(64, 64, 4, 64, 64, 64)
  fall.addColorStop(0, 'rgba(0,0,0,.55)')
  fall.addColorStop(0.55, 'rgba(0,0,0,.22)')
  fall.addColorStop(1, 'rgba(0,0,0,0)')
  b.fillStyle = fall
  b.fillRect(0, 0, 128, 128)
  shadowTexture = new THREE.CanvasTexture(blob)
}

class Odometer {
  readonly mesh: THREE.Mesh
  private readonly uniforms: Record<string, THREE.IUniform>
  private target = 0
  private clock = -1

  constructor(slot: CounterSlot, target: number, color: string) {
    this.target = target
    if (!stripTexture) {
      stripTexture = new THREE.CanvasTexture(digitStrip())
      stripTexture.wrapT = THREE.RepeatWrapping
      stripTexture.anisotropy = 8
      stripTexture.colorSpace = THREE.NoColorSpace
    }
    this.uniforms = {
      uStrip: { value: stripTexture },
      uValue: { value: 0 },
      uDigits: { value: slot.digits },
      uComma: { value: slot.comma ? slot.digits - 3 : -1 },
      uColor: { value: new THREE.Color(color) },
    }
    const material = new THREE.ShaderMaterial({
      transparent: true,
      depthWrite: false,
      uniforms: this.uniforms,
      vertexShader: 'varying vec2 vUv; void main() { vUv = uv; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }',
      fragmentShader: `
        uniform sampler2D uStrip;
        uniform float uValue, uDigits, uComma;
        uniform vec3 uColor;
        varying vec2 vUv;
        void main() {
          float gaps = uComma >= 0.0 ? 0.42 : 0.0;
          float along = vUv.x * (uDigits + gaps);
          float comma = 0.0;
          if (uComma >= 0.0) {
            if (along >= uComma && along < uComma + gaps) {
              vec2 q = vec2((along - uComma) / gaps - 0.5, vUv.y - 0.12);
              comma = 1.0 - smoothstep(0.26, 0.32, length(q * vec2(1.0, 3.2)));
              gl_FragColor = vec4(uColor, comma);
              #include <colorspace_fragment>
              return;
            }
            if (along >= uComma + gaps) along -= gaps;
          }
          float index = floor(along);
          float cell = fract(along);
          float place = uDigits - 1.0 - index;
          float scale = pow(10.0, place);
          float v = uValue / scale;
          if (place > 0.5 && v < 1.0 && uValue < scale) discard;
          float digit = floor(mod(v, 10.0));
          float f = fract(v);
          float roll = place < 0.5 ? f : smoothstep(0.9, 1.0, f);
          float h = 472.0 / 4720.0;
          float rowV = 1.0 - (digit + roll + 1.0 - vUv.y) * h;
          vec2 uvStrip = vec2(0.12 + cell * 0.76, rowV);
          vec2 grad = vec2(along * 0.76, vUv.y * h);
          float a = textureGrad(uStrip, uvStrip, dFdx(grad), dFdy(grad)).r;
          if (a < 0.01) discard;
          gl_FragColor = vec4(uColor, a);
          #include <colorspace_fragment>
        }`,
    })
    const width = (slot.digitW * (slot.digits + (slot.comma ? 0.42 : 0))) / POSTER.w
    const height = slot.digitH / POSTER.h
    const geometry = new THREE.PlaneGeometry(width * TICKET.width, height * TICKET.height)
    this.mesh = new THREE.Mesh(geometry, material)
    this.mesh.position.set(
      ((slot.x + (slot.digitW * (slot.digits + (slot.comma ? 0.42 : 0))) / 2) / POSTER.w - 0.5) * TICKET.width,
      (0.5 - (slot.y + slot.digitH / 2) / POSTER.h) * TICKET.height,
      0.012,
    )
    this.mesh.renderOrder = 3
  }

  /** Rolls up by itself once the visitor arrives, then stays on the true number. */
  update(dt: number, arrived: boolean) {
    if (arrived && this.clock < 0) this.clock = 0
    if (this.clock >= 0 && this.clock < 1) this.clock = Math.min(this.clock + dt / 1.35, 1)
    const eased = this.clock < 0 ? 0 : 1 - (1 - this.clock) ** 4
    this.uniforms.uValue.value = this.target * eased + 1e-3
  }

  settle() {
    this.clock = 1
    this.uniforms.uValue.value = this.target + 1e-3
  }

  reset() {
    this.clock = -1
    this.uniforms.uValue.value = 1e-3
  }
}

const smooth = (t: number) => {
  const x = THREE.MathUtils.clamp(t, 0, 1)
  return x * x * (3 - 2 * x)
}

/**
 * A ticket-shaped card floating over the middle of the road.
 * Ahead of you it waits small in the distance, then grows as the camera reaches it. Swipe on and it slides
 * up and away like a card in a feed, while the next one grows in behind it.
 */
export class Card {
  readonly group = new THREE.Group()
  private readonly panel = new THREE.Group()
  private readonly shadow: THREE.Mesh<THREE.PlaneGeometry, THREE.MeshBasicMaterial>
  private readonly counters: Odometer[] = []
  private readonly size = CARD_SCALE
  /** In the look back, cards step a little to alternate sides, so the line of them winds into the distance. */
  private readonly aside: number

  constructor(private readonly route: Route, readonly page: number, poster: HTMLCanvasElement, slot: CounterSlot | null, target: number) {
    sharedParts()
    this.aside = page === LAST_CARD ? 0 : (page % 2 ? 1 : -1) * 1.25

    const texture = new THREE.CanvasTexture(poster)
    texture.colorSpace = THREE.SRGBColorSpace
    texture.anisotropy = 12
    const face = new THREE.Mesh(faceGeometry!, new THREE.MeshBasicMaterial({ map: texture, toneMapped: false }))
    const body = new THREE.Mesh(bodyGeometry!, [backMaterial!, edgeMaterial!])
    // Printed on both sides, so the whole road reads when you turn round at the end.
    const back = new THREE.Group()
    back.position.z = -TICKET.depth
    back.rotation.y = Math.PI
    back.add(new THREE.Mesh(faceGeometry!, face.material))
    this.panel.add(body, face, back)
    if (slot) {
      const front = new Odometer(slot, target, D.text)
      const behind = new Odometer(slot, target, D.text)
      this.panel.add(front.mesh)
      back.add(behind.mesh)
      this.counters.push(front, behind)
    }
    this.panel.scale.setScalar(this.size)

    this.shadow = new THREE.Mesh(
      new THREE.PlaneGeometry(TICKET.width * this.size * 1.05, 1.5),
      new THREE.MeshBasicMaterial({ map: shadowTexture, transparent: true, depthWrite: false, toneMapped: false }),
    )
    this.shadow.rotation.x = -Math.PI / 2
    this.shadow.position.y = 0.02
    this.shadow.renderOrder = 2
    this.group.add(this.shadow, this.panel)
    this.group.rotation.y = route.yaw(cardS(page)) + Math.PI
  }

  get texture() {
    const face = this.panel.children[1] as THREE.Mesh<THREE.BufferGeometry, THREE.MeshBasicMaterial>
    return face.material.map!
  }

  /** `c` is the pager position; `halfHeight` is half the screen's height at the resting distance, in metres. */
  update(c: number, halfHeight: number, dt: number, arrived: boolean) {
    const d = c - this.page
    if (c > LAST_CARD) {
      // The look back: every card stands where you passed it. The earlier ones are behind the camera when this
      // starts, so they are already in place by the time it turns round to see them.
      const out = THREE.MathUtils.smoothstep(c - LAST_CARD, 0.2, 0.9)
      this.group.visible = true
      this.route.at(cardS(this.page), this.aside * out, 0, this.group.position)
      this.panel.position.y = EYE
      this.panel.rotation.x = 0
      this.shadow.material.opacity = 1
      for (const counter of this.counters) counter.update(dt, false)
      return
    }
    this.group.visible = d > -2.2 && d < 0.96
    if (!this.group.visible) return
    let s = cardS(this.page)
    let lift = 0
    if (d > 0) {
      // Leaving: it travels with the camera and slides up off the screen. It eases out of the approach,
      // so dragging straight through a card never jolts.
      lift = smooth(d / 0.82)
      s = cameraS(c) + REST - 1.3 * (1 - Math.exp(-13.8 * d))
    }
    this.route.at(s, 0, 0, this.group.position)
    const distance = s - cameraS(c)
    const clear = (halfHeight * distance) / REST + (TICKET.height * this.size) / 2 + 0.6
    this.panel.position.y = EYE + lift * clear
    this.panel.rotation.x = -0.32 * lift
    this.shadow.material.opacity = 1 - smooth(d / 0.3)
    for (const counter of this.counters) counter.update(dt, arrived)
  }

  /** Turns the card round to face a point, keeping it upright. Used for the final card while the camera circles it. */
  face(point: THREE.Vector3) {
    this.group.rotation.y = Math.atan2(point.x - this.group.position.x, point.z - this.group.position.z)
  }

  settle() {
    for (const counter of this.counters) counter.settle()
  }

  reset() {
    for (const counter of this.counters) counter.reset()
  }
}
