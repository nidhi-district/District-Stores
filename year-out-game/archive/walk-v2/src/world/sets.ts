import * as THREE from 'three'
import { LINES, type Line, type Pick, rupees, year } from '../data'
import { drawPick } from '../posters'
import { gateS, setSide } from './camera'
import { Kit, shapes as G, solidMaterial } from './kit'
import { D } from './palette'
import type { Route } from './route'

function canvasTexture(canvas: HTMLCanvasElement) {
  const texture = new THREE.CanvasTexture(canvas)
  texture.colorSpace = THREE.SRGBColorSpace
  texture.anisotropy = 6
  return texture
}

function panel(texture: THREE.Texture, width: number, height: number, p: [number, number, number], ry = 0) {
  const mesh = new THREE.Mesh(new THREE.PlaneGeometry(width, height), new THREE.MeshBasicMaterial({ map: texture, toneMapped: false }))
  mesh.position.set(...p)
  mesh.rotation.y = ry
  return mesh
}

/** A real photo or poster, cropped to the frame it hangs in. */
function picture(pick: Pick, width: number, height: number, p: [number, number, number], focus = 0.5, ry = 0) {
  const canvas = document.createElement('canvas')
  canvas.width = Math.round(Math.min(640, 180 * Math.max(width, height)) * (width >= height ? 1 : width / height))
  canvas.height = Math.round(canvas.width * (height / width))
  drawPick(canvas.getContext('2d')!, pick, 0, 0, canvas.width, canvas.height, 0, focus)
  return panel(canvasTexture(canvas), width, height, p, ry)
}

function sign(text: string, width: number, height: number, p: [number, number, number], color: string = D.text, background: string = D.raised) {
  const canvas = document.createElement('canvas')
  canvas.width = 512
  canvas.height = Math.round(512 * (height / width))
  const c = canvas.getContext('2d')!
  c.fillStyle = background
  c.fillRect(0, 0, canvas.width, canvas.height)
  c.fillStyle = color
  c.textAlign = 'center'
  c.textBaseline = 'middle'
  let size = canvas.height * 0.68
  c.font = `${size}px Anton`
  while (c.measureText(text.toUpperCase()).width > canvas.width * 0.88 && size > 12) {
    size -= 2
    c.font = `${size}px Anton`
  }
  c.fillText(text.toUpperCase(), canvas.width / 2, canvas.height * 0.54)
  return panel(canvasTexture(canvas), width, height, p)
}

/** A group standing beside the road with its +Z facing the walker. */
function beside(route: Route, s: number, side: number, lateral: number) {
  const group = new THREE.Group()
  group.position.copy(route.at(s, side * lateral))
  group.rotation.y = route.yaw(s) + (side * Math.PI) / 2
  return group
}

function shop(route: Route, s: number, side: number, pick: Pick, focus = 0.5, width = 4.5) {
  const group = beside(route, s, side, 4)
  const kit = new Kit()
  kit.add(G.box(width, 4.2, 2.8, 0.04), D.surface, { p: [0, 2.1, -1.42] })
  kit.add(G.box(width + 0.14, 0.14, 2.94, 0.03), D.line, { p: [0, 4.25, -1.42] })
  kit.add(G.box(width - 0.14, 2.72, 0.1, 0.03), D.raised, { p: [0, 1.62, 0] })
  kit.add(G.box(width - 0.14, 0.72, 0.12, 0.03), D.raised, { p: [0, 3.68, 0.01] })
  const stripes = 9
  const stripe = (width - 0.2) / stripes
  for (let i = 0; i < stripes; i++) {
    kit.add(G.box(stripe, 0.04, 0.72, 0.012), i % 2 ? D.text : D.purple, {
      p: [-width / 2 + 0.1 + stripe * (i + 0.5), 3.1, 0.3],
      r: [0.42, 0, 0],
    })
  }
  group.add(kit.build())
  group.add(picture(pick, width - 0.44, 2.36, [0, 1.62, 0.062], focus))
  group.add(sign(pick.name, width - 0.5, 0.5, [0, 3.68, 0.076], D.text, D.raised))
  return group
}

function diningSet(route: Route, line: Line, g: number, side: number) {
  const group = new THREE.Group()
  group.add(shop(route, g - 7.6, side, line.hero), shop(route, g - 2.9, side, line.picks[0]), shop(route, g - 5.2, -side, line.picks[1]))
  const tables = new Kit()
  for (const offset of [-1.1, 1.1]) {
    tables.add(G.cylinder(0.42, 0.42, 0.05, 18), D.text, { p: [offset, 0.76, 0] })
    tables.add(G.cylinder(0.03, 0.03, 0.74, 8), D.faint, { p: [offset, 0.37, 0] })
    tables.add(G.cylinder(0.24, 0.26, 0.03, 12), D.faint, { p: [offset, 0.02, 0] })
    for (const seat of [-0.62, 0.62]) {
      tables.add(G.cylinder(0.17, 0.17, 0.05, 12), D.purple, { p: [offset + seat, 0.46, 0] })
      tables.add(G.cylinder(0.022, 0.022, 0.44, 6), D.faint, { p: [offset + seat, 0.22, 0] })
    }
  }
  const terrace = tables.build()
  terrace.position.copy(route.at(g - 5.2, side * 3.05))
  terrace.rotation.y = route.yaw(g - 5.2)
  group.add(terrace)
  return group
}

function cinemaSet(route: Route, line: Line, g: number, side: number) {
  const group = beside(route, g - 5.5, side, 9)
  const kit = new Kit()
  kit.add(G.box(5.1, 6.6, 0.3, 0.04), D.raised, { p: [0, 3.5, -0.2] })
  kit.add(G.box(5.5, 0.28, 0.6, 0.04), D.line, { p: [0, 0.14, -0.1] })
  const rows = 3
  const seats = 5
  for (let row = 0; row < rows; row++) {
    for (let seat = 0; seat < seats; seat++) {
      const chosen = row === 1 && seat === 2
      const color = chosen ? D.purple : D.line
      const x = (seat - 2) * 0.86
      const z = 1.7 + row * 1.14
      kit.add(G.box(0.72, 0.16, 0.66, 0.05), color, { p: [x, 0.5 + row * 0.16, z] })
      kit.add(G.box(0.72, 0.72, 0.13, 0.05), color, { p: [x, 0.84 + row * 0.16, z + 0.32] })
      kit.add(G.box(0.1, 0.46, 0.5, 0.02), D.raised, { p: [x, 0.24 + row * 0.08, z] })
    }
  }
  group.add(kit.build())
  group.add(picture(line.hero, 4.6, 6.1, [0, 3.56, -0.03]))
  const tag = sign('H7', 0.5, 0.26, [0, 1.42, 1.7 + 1.14 + 0.25], D.deep, D.lilac)
  tag.rotation.y = Math.PI
  group.add(tag)
  const holder = new THREE.Group()
  holder.add(group)
  line.picks.slice(0, 2).forEach((pick, index) => {
    const frame = beside(route, g - 7.5 + index * 4, -side, 3.9)
    const box = new Kit()
    box.add(G.box(2.3, 3.4, 0.16, 0.05), D.raised, { p: [0, 1.95, 0] })
    box.add(G.box(0.1, 0.4, 0.1, 0.02), D.faint, { p: [-0.7, 0.14, 0] })
    box.add(G.box(0.1, 0.4, 0.1, 0.02), D.faint, { p: [0.7, 0.14, 0] })
    frame.add(box.build(), picture(pick, 2.08, 3.18, [0, 1.95, 0.09]))
    holder.add(frame)
  })
  return holder
}

function stageSet(route: Route, line: Line, g: number, side: number) {
  const holder = new THREE.Group()
  const group = beside(route, g - 5.5, side, 11)
  const kit = new Kit()
  kit.add(G.box(9, 1, 4, 0.05), D.raised, { p: [0, 0.5, -0.8] })
  for (const x of [-4.3, 4.3]) kit.add(G.box(0.2, 6.2, 0.2, 0.03), D.line, { p: [x, 3.1, -2.4] })
  kit.add(G.box(8.8, 0.24, 0.24, 0.03), D.line, { p: [0, 6.2, -2.4] })
  for (let i = 0; i < 6; i++) {
    const x = -3.5 + i * 1.4
    kit.add(G.cone(0.2, 0.34, 10), D.faint, { p: [x, 5.92, -2.26], r: [Math.PI, 0, 0] })
  }
  kit.add(G.cylinder(0.018, 0.024, 1.36, 8), D.text, { p: [0, 1.68, 0.5] })
  kit.add(G.sphere(0.06, 10, 8), D.text, { p: [0, 2.4, 0.5] })
  group.add(kit.build())
  group.add(picture({ name: 'stage', photo: 'plan_concert_hero' }, 6.4, 4.1, [0, 3.45, -2.34]))
  group.add(picture(line.picks[0], 1.5, 1.5, [-3.45, 2.2, -2.3]))
  group.add(picture(line.picks[1], 1.5, 1.5, [3.45, 2.2, -2.3]))
  holder.add(group)

  const body = new Kit()
  body.add(G.capsule(0.21, 0.72), D.raised, { p: [0, 0.62, 0] })
  body.add(G.sphere(0.17, 10, 8), D.faint, { p: [0, 1.32, 0] })
  body.add(G.capsule(0.05, 0.5), D.raised, { p: [0.24, 1.32, 0], r: [0, 0, -0.32] })
  const geometry = body.solidGeometry!
  const material = solidMaterial.clone()
  material.onBeforeCompile = (shader) => {
    shader.uniforms.uTime = crowdTime
    shader.vertexShader = `uniform float uTime;\n${shader.vertexShader}`.replace(
      '#include <begin_vertex>',
      `#include <begin_vertex>
      transformed.y += abs(sin(uTime * 2.4 + instanceMatrix[3].x * 2.7 + instanceMatrix[3].z * 1.9)) * 0.17;`,
    )
  }
  material.customProgramCacheKey = () => 'crowd'
  const spots: THREE.Vector3[] = []
  for (let row = 0; row < 5; row++) {
    for (let i = 0; i < 12; i++) {
      const along = g - 5.5 + (i - 5.5) * 0.74 + (row % 2) * 0.3
      spots.push(route.at(along, side * (5.2 + row * 0.82 + ((i * 7) % 3) * 0.08)))
    }
  }
  const crowd = new THREE.InstancedMesh(geometry, material, spots.length)
  crowd.frustumCulled = false
  const dummy = new THREE.Object3D()
  const tint = new THREE.Color()
  const shades = [D.text, D.lilac, D.purple, D.muted]
  spots.forEach((spot, index) => {
    dummy.position.copy(spot)
    dummy.rotation.y = route.yaw(g - 5.5) - (side * Math.PI) / 2
    dummy.scale.setScalar(0.92 + ((index * 13) % 5) * 0.04)
    dummy.updateMatrix()
    crowd.setMatrixAt(index, dummy.matrix)
    crowd.setColorAt(index, tint.set(shades[(index * 5) % shades.length]))
  })
  holder.add(crowd)
  return holder
}

const crowdTime = { value: 0 }

function comedySet(route: Route, line: Line, g: number, side: number) {
  const group = beside(route, g - 5.5, side, 6.2)
  const kit = new Kit()
  kit.add(G.box(7, 4.8, 0.3, 0.03), D.raised, { p: [0, 2.4, -0.3] })
  for (let row = 0; row < 12; row++) {
    kit.add(G.box(7, 0.025, 0.02, 0), D.surface, { p: [0, 0.2 + row * 0.4, -0.14] })
    for (let brick = 0; brick < 11; brick++) {
      kit.add(G.box(0.025, 0.4, 0.02, 0), D.surface, { p: [-3.3 + brick * 0.64 + (row % 2) * 0.32, 0.4 + row * 0.4, -0.14] })
    }
  }
  kit.add(G.box(5.2, 0.42, 2.8, 0.04), D.surface, { p: [0, 0.21, 1.1] })
  kit.add(G.cylinder(0.24, 0.24, 0.05, 16), D.purple, { p: [0.7, 1.16, 1.2] })
  for (const [x, z] of [[0.55, 1.05], [0.85, 1.05], [0.7, 1.36]]) {
    kit.add(G.cylinder(0.018, 0.024, 0.74, 6), D.faint, { p: [x, 0.79, z] })
  }
  kit.add(G.cylinder(0.018, 0.022, 1.56, 8), D.text, { p: [-0.4, 1.2, 1.4] })
  kit.add(G.cylinder(0.14, 0.17, 0.03, 14), D.faint, { p: [-0.4, 0.44, 1.4] })
  kit.add(G.capsule(0.05, 0.13), D.text, { p: [-0.4, 2.05, 1.46], r: [0.5, 0, 0] })
  group.add(kit.build())
  const cone = new THREE.Mesh(
    new THREE.ConeGeometry(1.5, 4.3, 28, 1, true),
    new THREE.MeshBasicMaterial({ color: D.lilac, transparent: true, opacity: 0.09, depthWrite: false, side: THREE.DoubleSide, toneMapped: false }),
  )
  cone.position.set(-0.1, 2.56, 1.3)
  group.add(cone)
  group.add(picture(line.hero, 1.7, 1.7, [-2.35, 3.0, -0.13], 0.2))
  group.add(sign('Open mic', 2.4, 0.72, [1.9, 3.5, -0.13], D.deep, D.lilac))
  return group
}

function shoppingSet(route: Route, line: Line, g: number, side: number) {
  const group = new THREE.Group()
  group.add(
    shop(route, g - 7.6, side, line.picks[1]),
    shop(route, g - 2.9, side, line.picks[2]),
    shop(route, g - 5.2, -side, line.hero, 0.16),
  )
  const figures = new Kit()
  for (const x of [-0.8, 0, 0.8]) {
    figures.add(G.capsule(0.15, 0.56), x === 0 ? D.lilac : D.purple, { p: [x, 0.98, 0] })
    figures.add(G.sphere(0.13, 10, 8), D.text, { p: [x, 1.62, 0] })
    figures.add(G.cylinder(0.025, 0.025, 0.6, 6), D.faint, { p: [x, 0.32, 0] })
    figures.add(G.cylinder(0.18, 0.18, 0.04, 12), D.faint, { p: [x, 0.03, 0] })
  }
  const stand = figures.build()
  stand.position.copy(route.at(g - 5.2, side * 3.1))
  stand.rotation.y = route.yaw(g - 5.2)
  group.add(stand)
  return group
}

function salonSet(route: Route, line: Line, g: number, side: number) {
  const group = new THREE.Group()
  group.add(shop(route, g - 7, side, line.hero), shop(route, g - 4.4, -side, line.picks[0]))
  const stripes = document.createElement('canvas')
  stripes.width = 128
  stripes.height = 256
  const c = stripes.getContext('2d')!
  c.fillStyle = D.text
  c.fillRect(0, 0, 128, 256)
  c.lineWidth = 34
  for (let y = -256; y < 512; y += 96) {
    c.strokeStyle = (y + 256) % 192 === 0 ? D.purple : D.deep
    c.beginPath()
    c.moveTo(-10, y)
    c.lineTo(138, y + 90)
    c.stroke()
  }
  const texture = canvasTexture(stripes)
  texture.wrapS = texture.wrapT = THREE.RepeatWrapping
  const pole = new THREE.Mesh(new THREE.CylinderGeometry(0.17, 0.17, 1.5, 20), new THREE.MeshBasicMaterial({ map: texture, toneMapped: false }))
  pole.position.copy(route.at(g - 3.5, side * 3.5, 2.05))
  pole.name = 'barber'
  group.add(pole)
  const fittings = new Kit()
  fittings.add(G.sphere(0.2, 12, 8), D.text, { p: [0, 1.0, 0] })
  fittings.add(G.sphere(0.2, 12, 8), D.text, { p: [0, -0.8, 0] })
  fittings.add(G.cylinder(0.05, 0.05, 1.3, 8), D.faint, { p: [0, -1.5, 0] })
  const ends = fittings.build()
  ends.position.copy(pole.position)
  group.add(ends)
  const chair = new Kit()
  chair.add(G.cylinder(0.26, 0.3, 0.05, 14), D.faint, { p: [0, 0.03, 0] })
  chair.add(G.cylinder(0.05, 0.05, 0.44, 8), D.faint, { p: [0, 0.26, 0] })
  chair.add(G.box(0.6, 0.15, 0.6, 0.06), D.purple, { p: [0, 0.54, 0] })
  chair.add(G.box(0.58, 0.82, 0.13, 0.05), D.purple, { p: [0, 0.98, -0.26] })
  chair.add(G.box(0.3, 0.16, 0.1, 0.04), D.lilac, { p: [0, 1.46, -0.26] })
  const seat = chair.build()
  seat.position.copy(route.at(g - 6, side * 3.05))
  seat.rotation.y = route.yaw(g - 6) - (side * Math.PI) / 2
  group.add(seat)
  return group
}

function playSet(route: Route, line: Line, g: number, side: number) {
  const holder = new THREE.Group()
  const base = beside(route, g - 5.5, side, 9)
  const legs = new Kit()
  for (const x of [-1.7, 1.7]) {
    for (const z of [-0.5, 0.5]) {
      legs.add(G.box(0.14, 5.5, 0.14, 0.02), D.line, { p: [x * 0.5, 2.6, z], r: [0, 0, x > 0 ? 0.32 : -0.32] })
    }
  }
  base.add(legs.build())
  const wheel = new THREE.Group()
  wheel.name = 'wheel'
  wheel.position.y = 5.1
  const rim = new Kit()
  rim.add(G.torus(3.5, 0.06, 6, 48), D.lilac, { p: [0, 0, 0.42] })
  rim.add(G.torus(3.5, 0.06, 6, 48), D.lilac, { p: [0, 0, -0.42] })
  rim.add(G.cylinder(0.2, 0.2, 1.1, 12), D.faint, { r: [Math.PI / 2, 0, 0] })
  const cars = 8
  for (let i = 0; i < cars; i++) {
    const angle = (i / cars) * Math.PI * 2
    rim.add(G.box(3.5, 0.05, 0.05, 0), D.line, { p: [Math.cos(angle) * 1.75, Math.sin(angle) * 1.75, 0.42], r: [0, 0, angle] })
    rim.add(G.box(3.5, 0.05, 0.05, 0), D.line, { p: [Math.cos(angle) * 1.75, Math.sin(angle) * 1.75, -0.42], r: [0, 0, angle] })
  }
  wheel.add(rim.build())
  const gondola = new Kit()
  gondola.add(G.box(0.72, 0.56, 0.62, 0.12), D.purple, { p: [0, -0.4, 0] })
  gondola.add(G.box(0.76, 0.05, 0.66, 0.02), D.text, { p: [0, -0.1, 0] })
  const gondolaGeometry = gondola.solidGeometry!
  const hung: THREE.Mesh[] = []
  for (let i = 0; i < cars; i++) {
    const angle = (i / cars) * Math.PI * 2
    const mesh = new THREE.Mesh(gondolaGeometry, solidMaterial)
    mesh.position.set(Math.cos(angle) * 3.5, Math.sin(angle) * 3.5, 0)
    wheel.add(mesh)
    hung.push(mesh)
  }
  wheel.userData.hung = hung
  base.add(wheel)
  holder.add(base)
  line.picks.slice(0, 2).forEach((pick, index) => {
    const frame = beside(route, g - 7.4 + index * 3.9, -side, 3.9)
    const board = new Kit()
    board.add(G.box(3.2, 2.3, 0.14, 0.05), D.raised, { p: [0, 2.1, 0] })
    board.add(G.box(0.12, 1.1, 0.12, 0.02), D.faint, { p: [0, 0.5, 0] })
    frame.add(board.build(), picture(pick, 3, 2.1, [0, 2.1, 0.08]))
    holder.add(frame)
  })
  return holder
}

function receiptSet(route: Route, g: number, side: number) {
  const group = beside(route, g - 5.5, side, 4.2)
  const canvas = document.createElement('canvas')
  canvas.width = 560
  canvas.height = 1120
  const c = canvas.getContext('2d')!
  c.fillStyle = D.text
  c.fillRect(0, 0, 560, 1120)
  c.fillStyle = D.ground
  c.textAlign = 'center'
  c.font = '64px Anton'
  c.fillText('DISTRICT', 280, 92)
  c.font = '600 26px "Be Vietnam Pro"'
  c.fillText(`Year out ${year.year} · Paid less`, 280, 136)
  c.fillRect(36, 166, 488, 3)
  LINES.forEach((line, index) => {
    const y = 236 + index * 92
    c.textAlign = 'left'
    c.font = '700 34px "Be Vietnam Pro"'
    c.fillText(line.label, 36, y)
    c.textAlign = 'right'
    c.font = '46px Anton'
    c.fillText(`-${rupees(line.saved)}`, 524, y)
  })
  c.fillRect(36, 880, 488, 3)
  c.textAlign = 'left'
  c.font = '48px Anton'
  c.fillText('SAVED', 36, 960)
  c.textAlign = 'right'
  c.fillStyle = D.purple
  c.font = '72px Anton'
  c.fillText(rupees(year.saved), 524, 968)
  c.fillStyle = D.ground
  for (let x = 40, i = 0; x < 520; i++) {
    const width = [5, 2, 8, 3, 2, 6][i % 6]
    c.fillRect(x, 1012, width, 72)
    x += width + 4
  }
  group.add(panel(canvasTexture(canvas), 2.6, 5.2, [0, 2.75, 0]))
  const kit = new Kit()
  kit.add(G.box(2.84, 0.24, 0.5, 0.08), D.raised, { p: [0, 5.42, 0] })
  kit.add(G.box(0.1, 5.4, 0.1, 0.02), D.faint, { p: [-1.2, 2.7, -0.2] })
  kit.add(G.box(0.1, 5.4, 0.1, 0.02), D.faint, { p: [1.2, 2.7, -0.2] })
  group.add(kit.build())
  return group
}

/** The door you step out of, with the title painted on the wall above it. */
function homeSet(route: Route) {
  const group = new THREE.Group()
  group.position.copy(route.at(1))
  group.rotation.y = route.yaw(1)
  const kit = new Kit()
  kit.add(G.box(13, 9.4, 1.2, 0.04), D.surface, { p: [0, 4.7, -0.6] })
  kit.add(G.box(1.62, 2.86, 0.16, 0.03), D.raised, { p: [0, 1.43, 0.04] })
  kit.add(G.box(2.2, 0.14, 0.9, 0.04), D.line, { p: [0, 0.07, 0.42] })
  kit.add(G.box(1.84, 0.1, 0.72, 0.03), D.line, { p: [0, 2.98, 0.34] })
  kit.add(G.box(0.1, 2.5, 0.06, 0.02), D.purple, { p: [-0.68, 1.25, 0.14] })
  group.add(kit.build())
  const light = new THREE.Mesh(new THREE.PlaneGeometry(1.26, 2.5), new THREE.MeshBasicMaterial({ color: D.lilac, toneMapped: false }))
  light.position.set(0, 1.25, 0.125)
  group.add(light)
  const door = new THREE.Mesh(new THREE.BoxGeometry(1.24, 2.48, 0.05), new THREE.MeshStandardMaterial({ color: D.purple, roughness: 0.7 }))
  door.geometry.translate(0.62, 0, 0)
  door.position.set(-0.63, 1.25, 0.15)
  door.rotation.y = -1.95
  group.add(door)

  const canvas = document.createElement('canvas')
  canvas.width = 880
  canvas.height = 840
  const c = canvas.getContext('2d')!
  c.fillStyle = D.surface
  c.fillRect(0, 0, 880, 840)
  c.textAlign = 'center'
  c.fillStyle = D.lilac
  c.font = '700 44px "Be Vietnam Pro"'
  c.fillText(`${year.name}, in ${year.year}`, 440, 62)
  c.fillStyle = D.text
  c.font = '226px Anton'
  const widest = c.measureText('STEPPED').width
  if (widest > 820) c.font = `${Math.floor((226 * 820) / widest)}px Anton`
  c.fillText('YOU', 440, 296)
  c.fillText('STEPPED', 440, 546)
  c.fillStyle = D.lilac
  c.fillText('OUT', 440, 796)
  group.add(panel(canvasTexture(canvas), 3.1, 2.96, [0, 4.85, 0.012]))
  return group
}

export class Sets {
  readonly group = new THREE.Group()
  private readonly placed: { object: THREE.Object3D; s: number }[] = []
  private wheel: THREE.Object3D | null = null
  private barber: THREE.Mesh | null = null

  constructor(route: Route) {
    this.add(homeSet(route), 1)
    const builders = [diningSet, cinemaSet, stageSet, comedySet, shoppingSet, salonSet, playSet]
    LINES.forEach((line, index) => {
      const page = index + 2
      this.add(builders[index](route, line, gateS(page), setSide(page)), gateS(page) - 5)
    })
    this.add(receiptSet(route, gateS(9), setSide(9)), gateS(9) - 5)
    this.group.traverse((object) => {
      if (object.name === 'wheel') this.wheel = object
      if (object.name === 'barber') this.barber = object as THREE.Mesh
    })
  }

  private add(object: THREE.Object3D, s: number) {
    this.group.add(object)
    this.placed.push({ object, s })
  }

  update(time: number, person: number, wholeRoad: boolean) {
    crowdTime.value = time
    for (const { object, s } of this.placed) object.visible = wholeRoad || (s > person - 52 && s < person + 34)
    if (this.wheel) {
      this.wheel.rotation.z = time * 0.16
      for (const car of this.wheel.userData.hung as THREE.Mesh[]) car.rotation.z = -this.wheel.rotation.z
    }
    if (this.barber) ((this.barber.material as THREE.MeshBasicMaterial).map as THREE.Texture).offset.y = -time * 0.18
  }
}
