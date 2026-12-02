import * as THREE from 'three'
import { RoundedBoxGeometry } from 'three/examples/jsm/geometries/RoundedBoxGeometry.js'
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js'
import { curved } from './bend'

export type V3 = [number, number, number]

export interface Place {
  p?: V3
  r?: V3
  s?: V3 | number
}

export const shapes = {
  box(width: number, height: number, depth: number, radius = 0.05): THREE.BufferGeometry {
    const limit = Math.min(width, height, depth) * 0.48
    const r = Math.min(radius, limit)
    return r < 0.012 ? new THREE.BoxGeometry(width, height, depth) : new RoundedBoxGeometry(width, height, depth, 2, r)
  },
  cylinder: (top: number, bottom: number, height: number, segments = 14) => new THREE.CylinderGeometry(top, bottom, height, segments),
  sphere: (radius: number, width = 16, height = 12) => new THREE.SphereGeometry(radius, width, height),
  cone: (radius: number, height: number, segments = 14) => new THREE.ConeGeometry(radius, height, segments),
  torus: (radius: number, tube: number, radial = 8, tubular = 24, arc = Math.PI * 2) => new THREE.TorusGeometry(radius, tube, radial, tubular, arc),
  capsule: (radius: number, length: number) => new THREE.CapsuleGeometry(radius, length, 4, 10),
}

export const toyMaterial = curved(new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.78, metalness: 0 }), { key: 'toy' })
export const glowMaterial = curved(new THREE.MeshBasicMaterial({ vertexColors: true, toneMapped: false }), { key: 'glow' })

const dummy = new THREE.Object3D()

/** Collects coloured parts and merges them, so a whole model costs one or two draw calls. */
export class Kit {
  private solid: THREE.BufferGeometry[] = []
  private light: THREE.BufferGeometry[] = []

  add(geometry: THREE.BufferGeometry, color: THREE.ColorRepresentation, place: Place = {}, glow = 0) {
    const part = geometry.index ? geometry.toNonIndexed() : geometry.clone()
    Object.keys(part.attributes).forEach((name) => {
      if (name !== 'position' && name !== 'normal') part.deleteAttribute(name)
    })
    dummy.position.set(...(place.p ?? [0, 0, 0]))
    dummy.rotation.set(...(place.r ?? [0, 0, 0]))
    const scale = place.s ?? 1
    if (typeof scale === 'number') dummy.scale.setScalar(scale)
    else dummy.scale.set(...scale)
    dummy.updateMatrix()
    part.applyMatrix4(dummy.matrix)

    const tint = new THREE.Color(color)
    // Lights are flat, matte colour: nothing in the city is allowed to bloom.
    if (glow) tint.multiplyScalar(Math.min(glow, 1))
    const count = part.attributes.position.count
    const colors = new Float32Array(count * 3)
    for (let i = 0; i < count; i++) tint.toArray(colors, i * 3)
    part.setAttribute('color', new THREE.BufferAttribute(colors, 3))
    ;(glow ? this.light : this.solid).push(part)
    return this
  }

  get solidGeometry() {
    return this.solid.length ? mergeGeometries(this.solid) : null
  }

  get lightGeometry() {
    return this.light.length ? mergeGeometries(this.light) : null
  }

  build() {
    const group = new THREE.Group()
    const solid = this.solidGeometry
    const light = this.lightGeometry
    if (solid) group.add(unculled(new THREE.Mesh(solid, toyMaterial)))
    if (light) group.add(unculled(new THREE.Mesh(light, glowMaterial)))
    return group
  }

  instanced(count: number) {
    const solid = this.solidGeometry
    const light = this.lightGeometry
    const meshes: THREE.InstancedMesh[] = []
    if (solid) meshes.push(unculled(new THREE.InstancedMesh(solid, toyMaterial, count)))
    if (light) meshes.push(unculled(new THREE.InstancedMesh(light, glowMaterial, count)))
    return meshes
  }
}

export function unculled<T extends THREE.Object3D>(object: T): T {
  object.frustumCulled = false
  return object
}

export function canvasTexture(width: number, height: number, draw: (context: CanvasRenderingContext2D, width: number, height: number) => void) {
  const canvas = document.createElement('canvas')
  canvas.width = width
  canvas.height = height
  draw(canvas.getContext('2d')!, width, height)
  const texture = new THREE.CanvasTexture(canvas)
  texture.colorSpace = THREE.SRGBColorSpace
  texture.anisotropy = 4
  return texture
}

export function signPlane(texture: THREE.Texture, width: number, height: number, brightness = 1.7, transparent = true) {
  const material = curved(new THREE.MeshBasicMaterial({ map: texture, transparent, side: THREE.DoubleSide, toneMapped: false, depthWrite: !transparent }), { key: 'sign' })
  material.color.setScalar(Math.min(brightness, 1))
  return unculled(new THREE.Mesh(new THREE.PlaneGeometry(width, height, 10, 3), material))
}

export function neonText(text: string, color: string, options: { width?: number; height?: number; font?: number; plate?: string } = {}) {
  const width = options.width ?? 1024
  const height = options.height ?? 256
  return canvasTexture(width, height, (c, w, h) => {
    if (options.plate) {
      c.fillStyle = options.plate
      c.beginPath()
      c.roundRect(4, 4, w - 8, h - 8, 26)
      c.fill()
    }
    let size = options.font ?? h * 0.68
    c.font = `${size}px Anton`
    while (c.measureText(text).width > w * 0.9 && size > 12) {
      size -= 4
      c.font = `${size}px Anton`
    }
    c.textAlign = 'center'
    c.textBaseline = 'middle'
    c.fillStyle = color
    c.fillText(text, w / 2, h / 2 + size * 0.05)
  })
}
