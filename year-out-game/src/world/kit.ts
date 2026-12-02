import * as THREE from 'three'
import { RoundedBoxGeometry } from 'three/examples/jsm/geometries/RoundedBoxGeometry.js'
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js'

export type V3 = [number, number, number]

export interface Place {
  p?: V3
  r?: V3
  s?: V3 | number
}

export const shapes = {
  box(width: number, height: number, depth: number, radius = 0.03): THREE.BufferGeometry {
    const limit = Math.min(width, height, depth) * 0.48
    const r = Math.min(radius, limit)
    return r < 0.012 ? new THREE.BoxGeometry(width, height, depth) : new RoundedBoxGeometry(width, height, depth, 2, r)
  },
  cylinder: (top: number, bottom: number, height: number, segments = 12) => new THREE.CylinderGeometry(top, bottom, height, segments),
  sphere: (radius: number, width = 14, height = 10) => new THREE.SphereGeometry(radius, width, height),
  cone: (radius: number, height: number, segments = 12) => new THREE.ConeGeometry(radius, height, segments),
  torus: (radius: number, tube: number, radial = 8, tubular = 28, arc = Math.PI * 2) => new THREE.TorusGeometry(radius, tube, radial, tubular, arc),
  capsule: (radius: number, length: number) => new THREE.CapsuleGeometry(radius, length, 3, 8),
}

export const solidMaterial = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.84, metalness: 0 })
export const flatMaterial = new THREE.MeshBasicMaterial({ vertexColors: true, toneMapped: false })

const dummy = new THREE.Object3D()

/** Collects coloured parts and merges them, so a whole set costs one or two draw calls. */
export class Kit {
  private solid: THREE.BufferGeometry[] = []
  private light: THREE.BufferGeometry[] = []

  add(geometry: THREE.BufferGeometry, color: THREE.ColorRepresentation, place: Place = {}, unlit = false) {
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
    const count = part.attributes.position.count
    const colors = new Float32Array(count * 3)
    for (let i = 0; i < count; i++) tint.toArray(colors, i * 3)
    part.setAttribute('color', new THREE.BufferAttribute(colors, 3))
    ;(unlit ? this.light : this.solid).push(part)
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
    if (solid) group.add(new THREE.Mesh(solid, solidMaterial))
    if (light) group.add(new THREE.Mesh(light, flatMaterial))
    return group
  }
}

export function photoMaterial(texture: THREE.Texture) {
  return new THREE.MeshBasicMaterial({ map: texture, toneMapped: false })
}
