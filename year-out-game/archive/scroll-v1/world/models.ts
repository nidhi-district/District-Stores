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
