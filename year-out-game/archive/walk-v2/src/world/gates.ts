import * as THREE from 'three'
import { type CounterSlot, digitStrip, POSTER } from '../posters'
import { Kit, shapes as G } from './kit'
import { D } from './palette'
import type { Route } from './route'

export const TICKET = { width: 3.96, height: 3.96 * (POSTER.h / POSTER.w), bottom: 2.92, depth: 0.14 }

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
let legs: THREE.BufferGeometry | null = null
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

  const kit = new Kit()
  for (const x of [-1.5, 1.5]) {
    kit.add(G.box(0.14, TICKET.bottom + 1.2, 0.14, 0.03), D.raised, { p: [x, (TICKET.bottom + 1.2) / 2, -TICKET.depth - 0.09] })
    kit.add(G.box(0.46, 0.06, 0.46, 0.02), D.line, { p: [x, 0.03, -TICKET.depth - 0.09] })
  }
  kit.add(G.box(3.14, 0.09, 0.09, 0.02), D.raised, { p: [0, TICKET.bottom + 0.62, -TICKET.depth - 0.09] })
  legs = kit.solidGeometry
}

const solid = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.8 })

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

/** A ticket-shaped billboard on two legs. You walk under it. */
export class Gate {
  readonly group = new THREE.Group()
  private readonly panel = new THREE.Group()
  private readonly legs: THREE.Mesh
  private readonly counters: Odometer[] = []

  constructor(route: Route, readonly s: number, poster: HTMLCanvasElement, slot: CounterSlot | null, target: number) {
    sharedParts()
    this.group.position.copy(route.at(s))
    // The poster faces the people walking towards it.
    this.group.rotation.y = route.yaw(s) + Math.PI

    const texture = new THREE.CanvasTexture(poster)
    texture.colorSpace = THREE.SRGBColorSpace
    texture.anisotropy = 12
    const face = new THREE.Mesh(faceGeometry!, new THREE.MeshBasicMaterial({ map: texture, toneMapped: false }))
    const body = new THREE.Mesh(bodyGeometry!, [backMaterial!, edgeMaterial!])
    // Printed on both sides, so the whole road can be read when you turn around at the end.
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
    this.panel.position.y = TICKET.bottom + TICKET.height / 2
    this.legs = new THREE.Mesh(legs!, solid)
    this.group.add(this.legs, this.panel)
  }

  get texture() {
    const face = this.panel.children[1] as THREE.Mesh<THREE.BufferGeometry, THREE.MeshBasicMaterial>
    return face.material.map!
  }

  /** `front` is how far the city has risen along the road. */
  update(front: number, dt: number, arrived: boolean) {
    // Stays underground until the walker is about seven metres away, then rises to meet them.
    const t = THREE.MathUtils.clamp((front - this.s + 10) / 6, 0, 1)
    const u = t - 1
    const up = 1 + 2.4 * u * u * u + 1.4 * u * u
    this.group.visible = t > 0.001
    this.legs.scale.y = Math.max(up, 0.001)
    this.panel.position.y = (TICKET.bottom + TICKET.height / 2) * up
    this.panel.rotation.x = (1 - up) * 1.1
    this.panel.scale.setScalar(0.72 + 0.28 * THREE.MathUtils.clamp(up, 0, 1.2))
    for (const counter of this.counters) counter.update(dt, arrived)
  }

  settle() {
    for (const counter of this.counters) counter.settle()
  }

  reset() {
    for (const counter of this.counters) counter.reset()
  }
}
