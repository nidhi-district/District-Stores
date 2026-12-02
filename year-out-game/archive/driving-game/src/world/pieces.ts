import * as THREE from 'three'
import { MONTHS, monthStart, MONTH_LENGTH, ROAD_END, year } from '../data'
import { curved } from './bend'
import type { Particles } from './fx'
import { canvasTexture, glowMaterial, Kit, neonText, shapes as G, signPlane, toyMaterial, unculled } from './kit'
import { THEMES } from './themes'

export interface Piece {
  group: THREE.Group
  from: number
  to: number
  tick?: (time: number, d: number, dt: number) => void
  reset?: () => void
}

const dummy = new THREE.Object3D()

function place(group: THREE.Group, d: number, length: number, tick?: Piece['tick'], reset?: Piece['reset']): Piece {
  group.position.z = -d
  return { group, from: d, to: d + length, tick, reset }
}

export function monthGate(month: number): Piece {
  const accent = THEMES[month].accent
  const group = new THREE.Group()
  const kit = new Kit()
  for (const x of [-5.6, 5.6]) {
    kit.add(G.box(0.46, 8.2, 0.46, 0.08), '#2a2733', { p: [x, 4.1, 0] })
  }
  kit.add(G.box(12, 2.25, 0.34, 0.08), accent, { p: [0, 8.5, -0.1] })
  group.add(kit.build())
  const sign = signPlane(neonText(MONTHS[month].toUpperCase(), '#ffffff', { width: 1024, height: 200, font: 142 }), 11.4, 2.15, 1)
  sign.position.set(0, 8.5, 0.09)
  group.add(sign)
  return place(group, monthStart(month) + 2, 2)
}

export function diningStreet(): Piece {
  const d = monthStart(1) + 16
  const length = 104
  const group = new THREE.Group()
  const kit = new Kit()
  const walls = ['#c84a38', '#3e2a6e', '#d98f2f', '#1f6f65', '#a93a6c', '#2c3f85', '#b5532b', '#5f2f7f']
  const stripes = ['#fff4dd', '#ff5a4d', '#ffd21f', '#3fe0d0']

  for (let i = 0; i < 8; i++) {
    for (const side of [-1, 1]) {
      const z = -i * 14 - 6
      const wall = walls[(i + (side > 0 ? 3 : 0)) % walls.length]
      const height = 7 + ((i * 3 + (side + 1)) % 4) * 1.4
      kit.add(G.box(5.2, height, 12.8, 0.06), wall, { p: [side * 10.1, height / 2, z] })
      kit.add(G.box(0.1, 2.5, 9.6, 0.02), '#ffc982', { p: [side * 7.46, 1.75, z] }, 2.4)
      for (let m = -2; m <= 2; m++) kit.add(G.box(0.14, 2.6, 0.13, 0), '#1a1520', { p: [side * 7.42, 1.75, z + m * 2.2] })
      for (let m = 0; m < 9; m++) {
        kit.add(G.box(1.8, 0.09, 1.28, 0), m % 2 ? '#fff4dd' : stripes[(i + 1) % stripes.length], {
          p: [side * 6.74, 3.5, z - 5.12 + m * 1.28],
          r: [0, 0, side * 0.34],
        })
      }
      for (let n = 0; n < 2; n++) {
        const tz = z - 3 + n * 6
        kit.add(G.cylinder(0.56, 0.56, 0.07, 14), '#fff4dd', { p: [side * 6.1, 0.82, tz] })
        kit.add(G.cylinder(0.05, 0.05, 0.8, 6), '#20212a', { p: [side * 6.1, 0.4, tz] })
        kit.add(G.sphere(0.075), '#ffcf70', { p: [side * 6.1, 0.94, tz] }, 7)
        for (const off of [-0.86, 0.86]) kit.add(G.box(0.42, 0.56, 0.42, 0.08), '#7b2f4f', { p: [side * 6.1, 0.28, tz + off] })
      }
    }
    for (let bulb = -6; bulb <= 6; bulb++) {
      const sag = (1 - (bulb / 6) ** 2) * 1.1
      kit.add(G.sphere(0.12, 8, 6), bulb % 2 ? '#ffcf70' : '#ff7f73', { p: [bulb, 7.4 - sag, -i * 14 - 1] }, 6)
    }
  }
  group.add(kit.build())

  const arch = new Kit()
  arch.add(G.torus(7.2, 0.26, 10, 44, Math.PI), '#ff7f73', { p: [0, 2.4, -0.3] }, 2.4)
  arch.add(G.box(0.5, 2.5, 0.5, 0.05), '#231428', { p: [-7.2, 1.2, -0.3] })
  arch.add(G.box(0.5, 2.5, 0.5, 0.05), '#231428', { p: [7.2, 1.2, -0.3] })
  group.add(arch.build())
  return place(group, d, length)
}

export function holiGate(powder: Particles): Piece {
  const d = monthStart(2) + 10
  const length = 126
  const colors = ['#ec5f9f', '#f4cf52', '#54bfe0', '#82cf68', '#f08b48', '#9a74e2']
  const group = new THREE.Group()
  const kit = new Kit()
  for (let i = 0; i < 5; i++) {
    const z = -i * 27
    kit.add(G.torus(6.6, 0.36, 12, 48, Math.PI), colors[i], { p: [0, 1.4, z] })
    kit.add(G.torus(5.95, 0.1, 8, 48, Math.PI), colors[(i + 2) % colors.length], { p: [0, 1.4, z] })
    for (const side of [-1, 1]) {
      kit.add(G.cylinder(0.5, 0.56, 1.4, 16), '#f6e6c8', { p: [side * 6.6, 0.7, z] })
      for (let ring = 0; ring < 3; ring++) {
        kit.add(G.torus(1.25 - ring * 0.34, 0.12, 6, 22), colors[(i + ring) % colors.length], { p: [side * 8.2, 0.05, z + 9], r: [Math.PI / 2, 0, 0] }, 1.8)
      }
    }
  }
  group.add(kit.build())
  let next = 0
  return place(group, d, length, (time, player) => {
    if (time < next || player < d - 20 || player > d + length) return
    next = time + 0.2
    const side = Math.random() > 0.5 ? 1 : -1
    const color = colors[Math.floor(Math.random() * colors.length)]
    powder.emit({
      x: side * (5.2 + Math.random() * 3),
      y: 0.8,
      z: -player - 18 - Math.random() * 40,
      color,
      count: 12,
      speed: 6,
      up: 6,
      size: 3.2,
      life: 1.3,
      gravity: 1.8,
      drag: 1.5,
      spread: 2,
      brightness: 1.05,
    })
  })
}

export function cinemaHall(): Piece {
  const d = monthStart(3) + 18
  const length = 112
  const group = new THREE.Group()
  const kit = new Kit()
  kit.add(G.box(1, 18, length, 0), '#0a0720', { p: [-13.5, 9, -length / 2] })
  kit.add(G.box(1, 18, length, 0), '#0a0720', { p: [13.5, 9, -length / 2] })
  kit.add(G.box(28, 0.6, length, 0), '#090619', { p: [0, 17.5, -length / 2] })
  kit.add(G.box(24, 12, 0.6, 0), '#0d0a26', { p: [-16, 11, 0] })
  kit.add(G.box(24, 12, 0.6, 0), '#0d0a26', { p: [16, 11, 0] })
  kit.add(G.box(28, 6, 0.6, 0), '#0d0a26', { p: [0, 15, 0] })
  for (let bulb = 0; bulb < 22; bulb++) {
    const x = -10.4 + bulb * 0.99
    kit.add(G.sphere(0.13, 8, 6), bulb % 2 ? '#ffd27a' : '#fff3d2', { p: [x, 11.8, 0.34] }, 6)
  }
  for (const x of [-10.5, 10.5]) for (let y = 0; y < 12; y++) kit.add(G.sphere(0.13, 8, 6), y % 2 ? '#ffd27a' : '#fff3d2', { p: [x, y, 0.34] }, 6)
  for (let z = 0; z < 9; z++) for (let n = 0; n < 8; n++) {
    kit.add(G.sphere(0.07, 6, 4), '#d6ccff', { p: [-11 + n * 3.15 + (z % 2) * 1.2, 17.1, -8 - z * 11.5] }, 4)
  }

  const rows = 'IHGFEDCBA'
  for (let row = 0; row < rows.length; row++) {
    const z = -12 - row * 10.4
    const rise = (rows.length - 1 - row) * 0.72
    for (const side of [-1, 1]) {
      kit.add(G.box(8.5, rise + 0.5, 8.6, 0.02), '#160f38', { p: [side * 9.15, (rise + 0.5) / 2, z] })
      kit.add(G.box(0.06, 0.05, 8.2, 0), '#8f6bff', { p: [side * 4.94, rise + 0.52, z] }, 3)
      for (let seat = 0; seat < 6; seat++) {
        const number = side > 0 ? seat + 6 : 5 - seat
        const favourite = rows[row] === 'H' && side > 0 && number === 7
        const fabric = favourite ? '#ffc23d' : '#8e1f3f'
        const x = side * (5.9 + seat * 1.36)
        const y = rise + 0.5
        const place = favourite ? 2.3 : 0
        kit.add(G.box(1.12, 0.3, 1.0, 0.1), fabric, { p: [x, y + 0.42, z] }, place)
        kit.add(G.box(1.12, 1.06, 0.26, 0.11), fabric, { p: [x, y + 0.86, z + 0.56] }, place)
        kit.add(G.box(0.1, 0.5, 0.9, 0.04), '#23172f', { p: [x + 0.62, y + 0.42, z] })
      }
    }
  }
  group.add(kit.build())

  const screen = canvasTexture(1400, 620, (c, w, h) => {
    const gradient = c.createRadialGradient(w / 2, h / 2, 30, w / 2, h / 2, w * 0.62)
    gradient.addColorStop(0, '#fff8df')
    gradient.addColorStop(0.55, '#ffd27a')
    gradient.addColorStop(1, '#6b48ff')
    c.fillStyle = gradient
    c.fillRect(0, 0, w, h)
    c.strokeStyle = '#120a30'
    c.lineWidth = 8
    c.beginPath()
    c.arc(w / 2, h / 2, 262, 0, Math.PI * 2)
    c.moveTo(w / 2 - 660, h / 2)
    c.lineTo(w / 2 + 660, h / 2)
    c.moveTo(w / 2, 0)
    c.lineTo(w / 2, h)
    c.stroke()
    c.fillStyle = '#120a30'
    c.textAlign = 'center'
    c.textBaseline = 'middle'
    c.font = '250px Anton'
    c.fillText('H7', w / 2, h / 2 - 42)
    c.font = '64px Anton'
    c.fillText(`YOUR SEAT · ${year.movies} MOVIES`, w / 2, h / 2 + 140)
  })
  const wall = signPlane(screen, 25, 11, 1.9, true)
  wall.position.set(0, 7.1, -length + 0.4)
  const wallMaterial = wall.material as THREE.MeshBasicMaterial
  group.add(wall)

  return place(group, d, length, (_, player) => {
    const distance = d + length - player
    wallMaterial.opacity = THREE.MathUtils.clamp((distance - 3) / 9, 0, 1)
    wall.visible = distance > 2.5
  })
}

export function concert(): Piece {
  const d = monthStart(5) + 16
  const length = 122
  const group = new THREE.Group()
  const kit = new Kit()
  for (let i = 0; i < 6; i++) {
    const z = -i * 22
    for (const x of [-9.6, 9.6]) kit.add(G.box(0.46, 13, 0.46, 0.03), '#2a2838', { p: [x, 6.5, z] })
    kit.add(G.box(20, 0.42, 0.42, 0.03), '#2a2838', { p: [0, 12.9, z] })
    kit.add(G.box(20, 0.42, 0.42, 0.03), '#2a2838', { p: [0, 11.9, z] })
    for (let n = 0; n < 10; n++) {
      const x = -8.8 + n * 1.96
      kit.add(G.cylinder(0.2, 0.32, 0.52, 10), '#17151f', { p: [x, 11.42, z] })
      kit.add(G.sphere(0.17, 8, 6), n % 2 ? '#ff2fa8' : '#6d6bff', { p: [x, 11.12, z] }, 7)
    }
    for (const side of [-1, 1]) {
      kit.add(G.box(1.5, 3.2, 1.5, 0.08), '#0f0e16', { p: [side * 11.6, 1.6, z] })
      kit.add(G.cylinder(0.5, 0.5, 0.1, 18), '#ff2fa8', { p: [side * 11.6, 2.25, z + 0.78], r: [Math.PI / 2, 0, 0] }, 1.4)
      kit.add(G.cylinder(0.32, 0.32, 0.1, 18), '#dfff51', { p: [side * 11.6, 0.9, z + 0.78], r: [Math.PI / 2, 0, 0] }, 1.4)
    }
  }
  group.add(kit.build())

  const led = canvasTexture(1024, 256, (c, w, h) => {
    c.fillStyle = '#10051f'
    c.fillRect(0, 0, w, h)
    for (let bar = 0; bar < 64; bar++) {
      const level = (Math.sin(bar * 0.42) * 0.5 + 0.5) * (Math.sin(bar * 1.7) * 0.3 + 0.7)
      const gradient = c.createLinearGradient(0, h, 0, 0)
      gradient.addColorStop(0, '#ff2fa8')
      gradient.addColorStop(1, '#dfff51')
      c.fillStyle = gradient
      c.fillRect(bar * 16 + 2, h - level * h, 12, level * h)
    }
  })
  led.wrapS = THREE.RepeatWrapping
  led.repeat.set(3, 1)
  const walls: THREE.Mesh[] = []
  for (const side of [-1, 1]) {
    const wall = signPlane(led, length, 5.4, 0.72, false)
    wall.position.set(side * 13.2, 7.4, -length / 2)
    wall.rotation.y = -side * Math.PI / 2
    group.add(wall)
    walls.push(wall)
  }

  const title = signPlane(neonText(year.topEvent.toUpperCase(), '#ff6ccf', { width: 1024, height: 200, font: 128 }), 15, 2.9, 2)
  title.position.set(0, 9.6, 0.3)
  group.add(title)

  const laserMaterial = curved(new THREE.MeshBasicMaterial({ vertexColors: true, transparent: true, opacity: 0.2, depthWrite: false, toneMapped: false }), { key: 'laser' })
  const laserKit = new Kit()
  laserKit.add(G.cylinder(0.07, 0.07, 1, 6), '#ffffff', { p: [0, -0.5, 0] }, 2.8)
  const laserGeometry = laserKit.lightGeometry!
  const lasers = unculled(new THREE.InstancedMesh(laserGeometry, laserMaterial, 6))
  const laserColor = new THREE.Color()
  for (let i = 0; i < 6; i++) lasers.setColorAt(i, laserColor.set(i % 2 ? '#ffd6ec' : '#e3dcff'))
  group.add(lasers)

  const crowdKit = new Kit()
  crowdKit.add(G.capsule(0.27, 0.62), '#120b24', { p: [0, 0.68, 0] })
  crowdKit.add(G.sphere(0.21, 10, 8), '#1d1336', { p: [0, 1.42, 0] })
  crowdKit.add(G.capsule(0.07, 0.6), '#120b24', { p: [0.3, 1.5, 0], r: [0, 0, -0.24] })
  crowdKit.add(G.capsule(0.07, 0.6), '#120b24', { p: [-0.3, 1.5, 0], r: [0, 0, 0.24] })
  crowdKit.add(G.box(0.12, 0.2, 0.03, 0), '#f6fbff', { p: [0.46, 1.98, 0.02] }, 5)
  const crowd = crowdKit.instanced(230)
  group.add(...crowd)
  const spots = Array.from({ length: 230 }, (_, i) => ({
    x: (i % 2 ? 1 : -1) * (5.5 + Math.random() * 5.7),
    z: -2 - Math.random() * (length - 8),
    phase: Math.random() * 6,
  }))

  return place(group, d, length, (time, player) => {
    led.offset.x = time * 0.08
    if (player < d - 240 || player > d + length + 20) return
    for (let i = 0; i < 6; i++) {
      const row = i
      const side = i % 2 ? 1 : -1
      dummy.position.set(side * (2.2 + (i % 3) * 3), 12.2, -row * 22)
      dummy.rotation.set(Math.sin(time * 0.5 + i) * 0.5 + Math.PI * 0.08, 0, side * (0.3 + Math.sin(time * 1.4 + i * 0.7) * 0.66))
      dummy.scale.set(1, 46, 1)
      dummy.updateMatrix()
      lasers.setMatrixAt(i, dummy.matrix)
    }
    lasers.instanceMatrix.needsUpdate = true
    spots.forEach((spot, i) => {
      const bounce = Math.abs(Math.sin(time * 4.2 + spot.phase)) * 0.46
      dummy.position.set(spot.x, bounce, spot.z)
      dummy.rotation.set(0, spot.x > 0 ? -1.1 : 1.1, Math.sin(time * 2.1 + spot.phase) * 0.12)
      dummy.scale.setScalar(1.08)
      dummy.updateMatrix()
      crowd.forEach((mesh) => mesh.setMatrixAt(i, dummy.matrix))
    })
    crowd.forEach((mesh) => (mesh.instanceMatrix.needsUpdate = true))
  })
}

export function mallAndKites(): Piece {
  const d = monthStart(7) + 22
  const length = 96
  const group = new THREE.Group()
  const kit = new Kit()
  for (let i = 0; i < 8; i++) {
    const z = -i * 13
    kit.add(G.torus(11.4, 0.28, 10, 42, Math.PI), '#d8e6f4', { p: [0, 4.5, z] })
    kit.add(G.torus(10.7, 0.06, 6, 42, Math.PI), '#fff2c8', { p: [0, 4.5, z] }, 4)
    for (const side of [-1, 1]) {
      kit.add(G.box(0.42, 4.6, 0.42, 0.04), '#e5edf6', { p: [side * 11.4, 2.3, z] })
      kit.add(G.box(0.2, 4, 12.2, 0), '#ffd98f', { p: [side * 12.2, 2.3, z - 6.5] }, 1.5)
      for (let n = 0; n < 5; n++) kit.add(G.box(0.25, 4.2, 0.09, 0), '#3a4d66', { p: [side * 12.04, 2.3, z - 1.4 - n * 2.5] })
    }
  }
  group.add(kit.build())
  const sign = signPlane(neonText(year.hub.toUpperCase(), '#ffe9b8', { width: 1024, height: 200, font: 128 }), 13, 2.5, 2)
  sign.position.set(0, 13.2, 0.3)
  group.add(sign)

  const kiteKit = new Kit()
  const diamond = new THREE.BufferGeometry()
  diamond.setAttribute('position', new THREE.BufferAttribute(new Float32Array([0, 1.2, 0, -0.9, 0, 0, 0.9, 0, 0, 0.9, 0, 0, -0.9, 0, 0, 0, -1.2, 0]), 3))
  diamond.computeVertexNormals()
  kiteKit.add(diamond, '#ffffff', {}, 1.3)
  kiteKit.add(G.box(0.03, 2.4, 0.02, 0), '#26123c', {})
  kiteKit.add(G.box(1.8, 0.03, 0.02, 0), '#26123c', {})
  const tailMaterial = curved(new THREE.MeshBasicMaterial({ vertexColors: true, side: THREE.DoubleSide, toneMapped: false }), { key: 'kite' })
  const kites = unculled(new THREE.InstancedMesh(kiteKit.lightGeometry!, tailMaterial, 34))
  const palette = ['#ff9933', '#ffffff', '#138808', '#ff2f92', '#ffe135', '#2f6bff']
  const kiteTint = new THREE.Color()
  const items = Array.from({ length: 34 }, (_, i) => {
    kites.setColorAt(i, kiteTint.set(palette[i % palette.length]))
    return { x: (Math.random() - 0.5) * 62, y: 13 + Math.random() * 25, z: 80 - Math.random() * 200, phase: Math.random() * 6 }
  })
  group.add(kites)
  return place(group, d, length, (time, player) => {
    kites.visible = player > d - 104
    if (!kites.visible || player > d + length + 60) return
    items.forEach((kite, i) => {
      dummy.position.set(kite.x + Math.sin(time * 0.7 + kite.phase) * 2.3, kite.y + Math.sin(time * 1.2 + kite.phase) * 1.3, kite.z)
      dummy.rotation.set(0.2, Math.sin(time + i) * 0.3, Math.sin(time * 1.5 + kite.phase) * 0.45)
      dummy.scale.setScalar(1.3)
      dummy.updateMatrix()
      kites.setMatrixAt(i, dummy.matrix)
    })
    kites.instanceMatrix.needsUpdate = true
  })
}

export const AANYA_D = monthStart(8) + 16

export function plusOneStop(): Piece & { show: (waiting: boolean) => void } {
  const group = new THREE.Group()
  const stop = new Kit()
  stop.add(G.box(5.6, 0.14, 2.3, 0.04), '#ffd21f', { p: [0, 3.1, 0] })
  for (const z of [-0.9, 0.9]) stop.add(G.cylinder(0.06, 0.06, 3.05, 8), '#20212a', { p: [-2.5, 1.52, z] })
  for (const z of [-0.9, 0.9]) stop.add(G.cylinder(0.06, 0.06, 3.05, 8), '#20212a', { p: [2.5, 1.52, z] })
  stop.add(G.box(4.2, 0.12, 0.72, 0.03), '#6b3f2d', { p: [0, 0.68, 0.72] })
  stop.add(G.box(5.7, 0.05, 2.4, 0), '#ff7fd0', { p: [0, 3.0, 0] }, 2.8)
  const shelter = stop.build()
  shelter.position.set(-7.4, 0, 0)
  shelter.rotation.y = Math.PI / 2
  group.add(shelter)

  const figure = new Kit()
  figure.add(G.capsule(0.3, 0.72), '#ff5fb0', { p: [0, 0.92, 0] })
  figure.add(G.sphere(0.27), '#c98a5e', { p: [0, 1.74, 0] })
  figure.add(G.sphere(0.29), '#24140f', { p: [0, 1.8, 0.05], s: [1, 0.88, 1] })
  figure.add(G.capsule(0.19, 0.5), '#24140f', { p: [0, 1.28, 0.2] })
  figure.add(G.capsule(0.095, 0.62), '#ff5fb0', { p: [0.42, 1.92, 0], r: [0, 0, -0.34] })
  figure.add(G.capsule(0.095, 0.5), '#ff5fb0', { p: [-0.38, 1.0, 0], r: [0, 0, -0.14] })
  const person = figure.build()
  person.position.set(-5.6, 0, 0)
  group.add(person)

  const label = signPlane(neonText(`${year.plusOne.toUpperCase()}?`, '#ff8fda', { width: 512, height: 180, plate: '#180a24' }), 3.1, 1.1, 1.7)
  label.position.set(-5.8, 3.9, 0)
  group.add(label)

  const show = (waiting: boolean) => {
    person.visible = waiting
    label.visible = waiting
  }
  const piece = place(group, AANYA_D, 2, (time) => {
    if (!person.visible) return
    person.position.y = Math.abs(Math.sin(time * 4.6)) * 0.34
    person.rotation.z = Math.sin(time * 4.6) * 0.09
  }, () => show(true))
  return { ...piece, show }
}

export function coinRain(): Piece {
  const from = monthStart(9)
  const group = new THREE.Group()
  const kit = new Kit()
  kit.add(G.cylinder(0.5, 0.5, 0.1, 20), '#ffc531', { r: [Math.PI / 2, 0, 0] }, 1.25)
  kit.add(G.torus(0.42, 0.035, 6, 20), '#fff0a8', { p: [0, 0, 0.06] }, 2.1)
  kit.add(G.box(0.34, 0.06, 0.13, 0), '#9a5c00', { p: [0, 0.14, 0] }, 1)
  kit.add(G.box(0.34, 0.06, 0.13, 0), '#9a5c00', { p: [0, 0.01, 0] }, 1)
  kit.add(G.box(0.08, 0.34, 0.13, 0), '#9a5c00', { p: [-0.08, -0.12, 0], r: [0, 0, 0.5] }, 1)
  const [coins] = kit.instanced(72)
  group.add(coins)
  const items = Array.from({ length: 72 }, () => ({
    x: (Math.random() - 0.5) * 30,
    z: -Math.random() * 90 + 6,
    y: Math.random() * 28,
    spin: 2 + Math.random() * 4,
    speed: 9 + Math.random() * 8,
  }))
  const piece = place(group, 0, 0, (time, player, dt) => {
    const on = player > from - 16 && player < from + MONTH_LENGTH
    group.visible = on
    if (!on) return
    items.forEach((coin, i) => {
      coin.y -= coin.speed * dt
      if (coin.y < 0.3) coin.y = 24 + Math.random() * 8
      dummy.position.set(coin.x, coin.y, -player + coin.z)
      dummy.rotation.set(time * coin.spin * 0.4, time * coin.spin + i, 0)
      dummy.scale.setScalar(0.95)
      dummy.updateMatrix()
      coins.setMatrixAt(i, dummy.matrix)
    })
    coins.instanceMatrix.needsUpdate = true
  })
  piece.from = from - 20
  piece.to = from + MONTH_LENGTH
  group.position.z = 0
  return piece
}

export function diwaliLane(): Piece {
  const d = monthStart(10) + 4
  const length = MONTH_LENGTH - 4
  const group = new THREE.Group()
  const kit = new Kit()
  for (let i = 0; i < 64; i++) {
    const z = -i * 2.32
    for (const side of [-1, 1]) {
      const x = side * 5.45
      kit.add(G.sphere(0.24, 10, 6), '#b9572b', { p: [x, 0.11, z], s: [1, 0.45, 1] })
      kit.add(G.sphere(0.085, 8, 6), '#ffd25a', { p: [x, 0.33, z], s: [0.75, 1.75, 0.75] }, 11)
    }
  }
  const colors = ['#e65a6f', '#eda23a', '#e56cb8', '#7e70e0', '#4fbfa8']
  for (let i = 0; i < 8; i++) {
    const z = -8 - i * 19
    for (let n = -8; n <= 8; n++) {
      const sag = (1 - (n / 8) ** 2) * 1.5
      kit.add(G.sphere(0.09, 6, 5), n % 2 ? '#ffd27a' : '#ff7a2f', { p: [n * 0.82, 9 - sag, z] }, 7)
    }
    // Lanterns hang over the pavements, so nothing ever blocks the road ahead.
    for (const x of [-5.6, 5.6]) {
      const color = colors[(i + (x > 0 ? 2 : 0)) % colors.length]
      const hang = 7.15 - (1 - (x / 6.6) ** 2) * 1.5
      kit.add(G.cylinder(0.02, 0.02, 0.6, 5), '#31203a', { p: [x, hang + 0.72, z] })
      kit.add(G.sphere(0.34, 14, 10), color, { p: [x, hang + 0.26, z], s: [1, 1.2, 1] })
      kit.add(G.cone(0.2, 0.2, 10), '#e8b95a', { p: [x, hang + 0.74, z] })
      for (let tassel = -1; tassel <= 1; tassel++) kit.add(G.box(0.03, 0.3, 0.03, 0), '#e8b95a', { p: [x + tassel * 0.1, hang - 0.28, z] })
    }
  }
  group.add(kit.build())
  return place(group, d, length)
}

export const RAMP_LENGTH = 26
export const RAMP_HEIGHT = 4.4

export function finaleRamp(): Piece {
  const d = ROAD_END - RAMP_LENGTH
  const group = new THREE.Group()
  const kit = new Kit()
  const shape = new THREE.Shape()
  shape.moveTo(0, 0)
  shape.lineTo(RAMP_LENGTH, 0)
  shape.lineTo(RAMP_LENGTH, RAMP_HEIGHT)
  shape.closePath()
  const wedge = new THREE.ExtrudeGeometry(shape, { depth: 9.2, bevelEnabled: false })
  wedge.rotateY(Math.PI / 2)
  wedge.translate(-4.6, 0, 0)
  kit.add(wedge, '#17112f')
  const slope = Math.atan2(RAMP_HEIGHT, RAMP_LENGTH)
  const run = Math.hypot(RAMP_LENGTH, RAMP_HEIGHT)
  for (const x of [-4.4, -1.3, 1.3, 4.4]) {
    kit.add(G.box(0.14, 0.05, run, 0), '#dfff51', { p: [x, RAMP_HEIGHT / 2 + 0.05, -RAMP_LENGTH / 2], r: [slope, 0, 0] }, 3.3)
  }
  for (let i = 0; i < 11; i++) {
    const t = i / 10
    kit.add(G.box(9.2, 0.05, 0.18, 0), '#b89bff', { p: [0, t * RAMP_HEIGHT + 0.05, -t * RAMP_LENGTH], r: [slope, 0, 0] }, 2.4)
  }
  for (let i = 0; i < 6; i++) {
    const r = 7.2 - i * 0.12
    kit.add(G.torus(r, 0.14, 8, 44, Math.PI), i % 2 ? '#dfff51' : '#8f6bff', { p: [0, 1.6, 14 - i * 6] }, 2.8)
  }
  group.add(kit.build())
  return place(group, d, RAMP_LENGTH)
}

export { glowMaterial, toyMaterial }
