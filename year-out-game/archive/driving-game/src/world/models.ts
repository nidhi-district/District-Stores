import * as THREE from 'three'
import { canvasTexture, Kit, shapes as G, unculled } from './kit'
import { curved } from './bend'

const GREEN = '#0c8a55'
const YELLOW = '#ffd21f'
const STEEL = '#b9bdc9'
const RUBBER = '#101014'

function wheel(radius: number) {
  const kit = new Kit()
  kit.add(G.cylinder(radius, radius, 0.24, 20), RUBBER, { r: [0, 0, Math.PI / 2] })
  kit.add(G.cylinder(radius * 0.58, radius * 0.58, 0.26, 16), STEEL, { r: [0, 0, Math.PI / 2] })
  kit.add(G.box(0.27, radius * 1.05, 0.06, 0), '#3b3d46')
  kit.add(G.box(0.27, 0.06, radius * 1.05, 0), '#3b3d46')
  return kit.build()
}

function person(shirt: string, hair: string, long = false) {
  const kit = new Kit()
  kit.add(G.capsule(0.24, 0.42), shirt, { p: [0, 0.42, 0] })
  kit.add(G.sphere(0.22), '#c98a5e', { p: [0, 1.0, 0] })
  kit.add(G.sphere(0.235), hair, { p: [0, 1.05, 0.035], s: [1, 0.86, 1] })
  if (long) kit.add(G.capsule(0.2, 0.32), hair, { p: [0, 0.76, 0.14] })
  kit.add(G.capsule(0.075, 0.34), shirt, { p: [-0.29, 0.5, -0.06], r: [0.6, 0, 0.12] })
  kit.add(G.capsule(0.075, 0.34), shirt, { p: [0.29, 0.5, -0.06], r: [0.6, 0, -0.12] })
  return kit.build()
}

export interface AutoModel {
  root: THREE.Group
  tilt: THREE.Group
  wheels: THREE.Group[]
  passenger: THREE.Group
}

export function autoRickshaw(): AutoModel {
  const root = new THREE.Group()
  const tilt = new THREE.Group()
  root.add(tilt)

  const body = new Kit()
  body.add(G.box(1.42, 0.2, 2.74, 0.07), '#17181d', { p: [0, 0.46, 0] })
  body.add(G.box(1.66, 0.68, 1.52, 0.17), GREEN, { p: [0, 0.88, 0.52] })
  body.add(G.box(1.68, 0.09, 1.54, 0.03), YELLOW, { p: [0, 1.24, 0.52] })
  body.add(G.box(1.3, 0.84, 0.72, 0.26), GREEN, { p: [0, 0.9, -1.1], r: [-0.14, 0, 0] })
  body.add(G.box(1.32, 0.09, 0.74, 0.03), YELLOW, { p: [0, 1.24, -1.04], r: [-0.14, 0, 0] })
  body.add(G.box(1.2, 0.08, 1.05, 0.03), '#2a2c33', { p: [0, 0.62, -0.34] })

  // Cabin frame and soft top.
  for (const [x, z] of [[-0.8, -0.82], [0.8, -0.82], [-0.82, 1.22], [0.82, 1.22], [-0.82, 0.18], [0.82, 0.18]]) {
    body.add(G.cylinder(0.038, 0.038, 1.04, 8), '#1b1c22', { p: [x, 1.72, z] })
  }
  body.add(G.box(1.84, 0.28, 2.54, 0.13), YELLOW, { p: [0, 2.28, 0.04] })
  body.add(G.box(1.52, 0.13, 2.14, 0.065), '#ffe35c', { p: [0, 2.44, 0.04] })
  body.add(G.box(1.86, 0.05, 2.56, 0.02), '#15161b', { p: [0, 2.13, 0.04] })
  body.add(G.box(1.34, 0.88, 0.05, 0.02), '#22344a', { p: [0, 1.7, -0.9], r: [-0.14, 0, 0] })
  body.add(G.box(1.42, 0.05, 0.08, 0.02), STEEL, { p: [0, 2.11, -0.84] })
  body.add(G.box(1.42, 0.05, 0.08, 0.02), STEEL, { p: [0, 1.27, -0.98] })

  // Seats, handlebar and mudguards.
  body.add(G.box(1.42, 0.2, 0.68, 0.09), '#8e1f3f', { p: [0, 1.34, 0.72] })
  body.add(G.box(1.42, 0.34, 0.14, 0.07), '#a52a4c', { p: [0, 1.56, 1.08] })
  body.add(G.box(0.6, 0.16, 0.42, 0.07), '#8e1f3f', { p: [0, 1.26, -0.2] })
  body.add(G.cylinder(0.03, 0.03, 1.0, 8), STEEL, { p: [0, 1.62, -0.66], r: [0, 0, Math.PI / 2] })
  body.add(G.cylinder(0.036, 0.036, 0.62, 8), '#1b1c22', { p: [0, 1.38, -0.72], r: [0.34, 0, 0] })
  body.add(G.torus(0.42, 0.05, 6, 16, Math.PI), GREEN, { p: [0, 0.36, -1.34], r: [0, Math.PI / 2, 0], s: [1, 1, 2.2] })
  for (const x of [-0.9, 0.9]) body.add(G.torus(0.42, 0.055, 6, 16, Math.PI), GREEN, { p: [x, 0.36, 0.74], r: [0, Math.PI / 2, 0], s: [1, 1, 2.4] })
  body.add(G.box(1.54, 0.08, 0.1, 0.03), STEEL, { p: [0, 0.54, 1.33] })

  // Lights.
  body.add(G.sphere(0.16), '#fff1c2', { p: [0, 1.02, -1.47], s: [1, 1, 0.5] }, 7)
  body.add(G.torus(0.17, 0.028, 6, 18), STEEL, { p: [0, 1.02, -1.47] })
  for (const x of [-0.66, 0.66]) {
    body.add(G.box(0.3, 0.15, 0.05, 0.02), '#ff2d3f', { p: [x, 1.08, 1.3] }, 6)
    body.add(G.box(0.15, 0.1, 0.05, 0.02), '#ff9a1f', { p: [x, 0.84, 1.3] }, 3.5)
  }
  tilt.add(body.build())

  const panel = canvasTexture(640, 300, (c, w, h) => {
    c.fillStyle = YELLOW
    c.fillRect(0, 0, w, h)
    c.fillStyle = '#d81e3a'
    for (let x = 0; x < w; x += 44) {
      c.beginPath()
      c.moveTo(x, 0)
      c.lineTo(x + 22, 26)
      c.lineTo(x + 44, 0)
      c.fill()
      c.beginPath()
      c.moveTo(x, h)
      c.lineTo(x + 22, h - 26)
      c.lineTo(x + 44, h)
      c.fill()
    }
    c.textAlign = 'center'
    c.textBaseline = 'middle'
    c.fillStyle = '#d81e3a'
    c.font = '92px Anton'
    c.fillText('HORN OK', w / 2, 96)
    c.fillStyle = '#0d5f3e'
    c.font = '64px Anton'
    c.fillText('PLEASE', w / 2, 188)
    c.fillStyle = '#17181d'
    c.font = '26px Anton'
    c.fillText('DL 1R 2026', w / 2, 246)
  })
  const panelMaterial = curved(new THREE.MeshStandardMaterial({ map: panel, roughness: 0.5, emissive: '#ffffff', emissiveMap: panel, emissiveIntensity: 0.12 }), { key: 'panel' })
  const back = unculled(new THREE.Mesh(new THREE.PlaneGeometry(1.2, 0.58), panelMaterial))
  back.position.set(0, 0.9, 1.3)
  tilt.add(back)

  const driver = person('#d9c48f', '#17120f')
  driver.position.set(0, 1.06, -0.2)
  driver.scale.setScalar(0.92)
  tilt.add(driver)
  const passenger = person('#ff5fb0', '#24140f', true)
  passenger.position.set(0.36, 1.2, 0.72)
  passenger.scale.setScalar(0.88)
  passenger.visible = false
  tilt.add(passenger)

  const wheels = [[0, 0.36, -1.34], [-0.9, 0.36, 0.74], [0.9, 0.36, 0.74]].map(([x, y, z]) => {
    const item = wheel(0.36)
    item.position.set(x, y, z)
    tilt.add(item)
    return item
  })

  const glowTexture = canvasTexture(256, 256, (c, w, h) => {
    const gradient = c.createRadialGradient(w / 2, h / 2, 0, w / 2, h / 2, w / 2)
    gradient.addColorStop(0, 'rgba(255,255,255,1)')
    gradient.addColorStop(0.45, 'rgba(255,255,255,.34)')
    gradient.addColorStop(1, 'rgba(255,255,255,0)')
    c.fillStyle = gradient
    c.fillRect(0, 0, w, h)
  })
  const shadow = unculled(new THREE.Mesh(new THREE.PlaneGeometry(3.6, 5.2), curved(new THREE.MeshBasicMaterial({ map: glowTexture, color: '#000000', transparent: true, opacity: 0.72, depthWrite: false }), { key: 'blob' })))
  shadow.rotation.x = -Math.PI / 2
  shadow.position.y = 0.035
  root.add(shadow)

  return { root, tilt, wheels, passenger }
}

export function couch() {
  const kit = new Kit()
  const fabric = '#7b4dff'
  const light = '#9b78ff'
  kit.add(G.box(2.3, 0.42, 1.0, 0.15), fabric, { p: [0, 0.42, 0] })
  kit.add(G.box(2.3, 0.82, 0.3, 0.14), fabric, { p: [0, 0.82, 0.42] })
  for (const x of [-1.2, 1.2]) kit.add(G.box(0.34, 0.66, 1.08, 0.15), fabric, { p: [x, 0.58, 0] })
  for (const x of [-0.53, 0.53]) {
    kit.add(G.box(1.0, 0.2, 0.84, 0.09), light, { p: [x, 0.72, -0.05] })
    kit.add(G.box(0.98, 0.56, 0.18, 0.08), light, { p: [x, 0.98, 0.24] })
  }
  kit.add(G.box(0.46, 0.4, 0.14, 0.06), '#ffd21f', { p: [0.55, 0.98, 0.12], r: [0.2, 0.2, 0.25] })
  for (const x of [-1.15, 1.15]) for (const z of [-0.4, 0.42]) kit.add(G.cylinder(0.06, 0.04, 0.22, 8), '#2b1a14', { p: [x, 0.11, z] })
  return kit
}

export function cow() {
  const kit = new Kit()
  const white = '#f5efe4'
  const spot = '#2a2522'
  kit.add(G.box(0.86, 0.82, 1.82, 0.32), white, { p: [0, 1.06, 0.12] })
  kit.add(G.sphere(0.34), spot, { p: [0.34, 1.22, 0.42], s: [0.5, 0.9, 1.1] })
  kit.add(G.sphere(0.28), spot, { p: [-0.34, 1.0, -0.22], s: [0.5, 1, 1.2] })
  kit.add(G.sphere(0.24), spot, { p: [0.1, 1.48, -0.28], s: [1.2, 0.3, 1] })
  kit.add(G.box(0.52, 0.56, 0.62, 0.18), white, { p: [0, 1.42, -0.98] })
  kit.add(G.box(0.42, 0.26, 0.26, 0.09), '#f3b5a8', { p: [0, 1.28, -1.34] })
  for (const x of [-0.11, 0.11]) kit.add(G.sphere(0.035), '#3a1f1f', { p: [x, 1.3, -1.48] })
  for (const x of [-0.17, 0.17]) kit.add(G.sphere(0.058), '#101014', { p: [x, 1.53, -1.28] })
  for (const side of [-1, 1]) {
    kit.add(G.cone(0.07, 0.36, 8), '#e9dcc0', { p: [side * 0.25, 1.82, -0.98], r: [0, 0, -side * 0.42] })
    kit.add(G.box(0.3, 0.08, 0.16, 0.035), '#d8b9a0', { p: [side * 0.4, 1.56, -0.86], r: [0, 0, side * 0.32] })
  }
  for (const x of [-0.28, 0.28]) for (const z of [-0.52, 0.76]) {
    kit.add(G.capsule(0.105, 0.5), white, { p: [x, 0.42, z] })
    kit.add(G.cylinder(0.11, 0.12, 0.13, 10), spot, { p: [x, 0.07, z] })
  }
  kit.add(G.capsule(0.035, 0.68), white, { p: [0, 1.08, 1.08], r: [0.2, 0, 0] })
  kit.add(G.sphere(0.09), spot, { p: [0, 0.68, 1.16] })
  kit.add(G.torus(0.2, 0.03, 6, 16), '#ff9933', { p: [0, 1.2, -0.68], r: [Math.PI / 2 - 0.2, 0, 0] }, 1.8)
  return kit
}

export function cones() {
  const kit = new Kit()
  for (const [x, z] of [[-0.8, 0.1], [0, -0.14], [0.8, 0.14]]) {
    kit.add(G.box(0.68, 0.06, 0.68, 0.02), '#22232a', { p: [x, 0.03, z] })
    kit.add(G.cone(0.29, 0.9, 16), '#ff6a1f', { p: [x, 0.5, z] })
    kit.add(G.cylinder(0.14, 0.2, 0.17, 16), '#fff6e8', { p: [x, 0.5, z] }, 1.8)
  }
  return kit
}

export function mondayBarrier() {
  const kit = new Kit()
  for (const x of [-1.2, 1.2]) {
    kit.add(G.box(0.14, 2.24, 0.14, 0.04), '#2a2b33', { p: [x, 1.12, 0] })
    kit.add(G.box(0.72, 0.1, 0.5, 0.04), '#2a2b33', { p: [x, 0.05, 0] })
    kit.add(G.sphere(0.13), '#ff2d3f', { p: [x, 2.34, 0] }, 7)
  }
  kit.add(G.box(2.7, 1.0, 0.1, 0.04), '#f6f1e6', { p: [0, 1.56, 0] })
  for (let i = 0; i < 7; i++) kit.add(G.box(0.16, 0.34, 0.115, 0), '#e0243a', { p: [-1.14 + i * 0.38, 0.72, 0], r: [0, 0, 0.5] })
  kit.add(G.box(2.7, 0.04, 0.12, 0), '#ff2d3f', { p: [0, 2.08, 0] }, 2.5)
  return kit
}

export function ticketGeometry() {
  const shape = new THREE.Shape()
  const w = 0.82
  const h = 0.48
  const c = 0.09
  const n = 0.095
  shape.moveTo(-w + c, -h)
  shape.lineTo(0.24 - n, -h)
  shape.absarc(0.24, -h, n, Math.PI, 0, true)
  shape.lineTo(w - c, -h)
  shape.quadraticCurveTo(w, -h, w, -h + c)
  shape.lineTo(w, h - c)
  shape.quadraticCurveTo(w, h, w - c, h)
  shape.lineTo(0.24 + n, h)
  shape.absarc(0.24, h, n, 0, Math.PI, true)
  shape.lineTo(-w + c, h)
  shape.quadraticCurveTo(-w, h, -w, h - c)
  shape.lineTo(-w, -h + c)
  shape.quadraticCurveTo(-w, -h, -w + c, -h)
  const body = new THREE.ExtrudeGeometry(shape, { depth: 0.09, bevelEnabled: true, bevelSize: 0.022, bevelThickness: 0.022, bevelSegments: 1, curveSegments: 6 })
  body.translate(0, 0, -0.045)

  const kit = new Kit()
  kit.add(body, '#ffffff')
  for (let i = 0; i < 5; i++) kit.add(G.box(0.03, 0.09, 0.15, 0), '#23182f', { p: [0.24, -0.34 + i * 0.17, 0] })
  for (const [x, width] of [[0.44, 0.04], [0.52, 0.02], [0.59, 0.055], [0.67, 0.025]]) kit.add(G.box(width, 0.46, 0.15, 0), '#23182f', { p: [x, 0, 0] })
  kit.add(G.box(0.72, 0.12, 0.15, 0), '#23182f', { p: [-0.33, 0.13, 0] })
  kit.add(G.box(0.46, 0.06, 0.15, 0), '#23182f', { p: [-0.46, -0.08, 0] })
  return kit.solidGeometry!
}
