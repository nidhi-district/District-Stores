import * as THREE from 'three'
import { atlas, CELL, GRID, TEAR } from '../atlas'
import type { TicketSpot } from '../data'
import { curved, type Patch } from './bend'
import { Kit, shapes as G, unculled } from './kit'

const CARD = { width: 2.08, height: (2.08 * CELL.height) / CELL.width }

/** How a hoarding hangs: over the pavement and part of the road, turned to face the driver. */
const BOARD = { scale: 4.5, x: 6.5, y: 12.15, turn: 0.42 }
const SHOP_X = 10.7

/** A ticket-shaped photo card: rounded, with a notch either side of the stub. */
function photoCardGeometry() {
  const w = CARD.width / 2
  const h = CARD.height / 2
  const r = 0.09
  const n = 0.075
  const tear = h - CARD.height * TEAR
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
  const geometry = new THREE.ExtrudeGeometry(shape, { depth: 0.05, bevelEnabled: false, curveSegments: 6 })
  geometry.translate(0, 0, -0.025)
  const position = geometry.attributes.position
  const normal = geometry.attributes.normal
  const uv = geometry.attributes.uv
  for (let i = 0; i < position.count; i++) {
    const facing = Math.abs(normal.getZ(i)) > 0.5
    // The edge of the card samples plain paper.
    if (!facing) uv.setXY(i, 0.02, 0.012)
    else uv.setXY(i, (normal.getZ(i) > 0 ? position.getX(i) + w : w - position.getX(i)) / CARD.width, (position.getY(i) + h) / CARD.height)
  }
  return geometry
}

/** Places you haven't reached are a pencil sketch. `aLit` brings each one into full colour. */
const SKETCH = `
  float tone = dot(diffuseColor.rgb, vec3(0.3, 0.59, 0.11));
  vec3 sketch = mix(vec3(0.3, 0.31, 0.36), vec3(0.9, 0.89, 0.86), smoothstep(0.03, 0.78, tone));
  diffuseColor.rgb = mix(sketch, diffuseColor.rgb, vLit);`

const pencil = (key: string, extra: Partial<Patch> = {}): Patch => ({
  key,
  uniforms: extra.uniforms,
  vertHead: `attribute float aLit; varying float vLit; ${extra.vertHead ?? ''}`,
  vertBody: `vLit = aLit; ${extra.vertBody ?? ''}`,
  fragHead: 'varying float vLit;',
  fragColor: SKETCH,
})

const PALETTE: Record<string, { wall: string; trim: string; accent: string }> = {
  Dining: { wall: '#d9694f', trim: '#7c2f2a', accent: '#fff1dc' },
  Movies: { wall: '#4f43b8', trim: '#241c63', accent: '#ffc23d' },
  Events: { wall: '#e0a12f', trim: '#6b4312', accent: '#fff3d6' },
  Stores: { wall: '#2f9d91', trim: '#14524c', accent: '#f4fff9' },
  Activities: { wall: '#b45ec2', trim: '#572a63', accent: '#ffe2fa' },
  Play: { wall: '#3aa76d', trim: '#17553a', accent: '#efffe0' },
}

function shop(vertical: string) {
  const kit = new Kit()
  const color = PALETTE[vertical] ?? PALETTE.Dining
  kit.add(G.box(8.4, 5.1, 5.6, 0.05), color.wall, { p: [0, 2.55, -2.8] })
  kit.add(G.box(8.8, 0.32, 6, 0.05), color.trim, { p: [0, 5.24, -2.8] })
  kit.add(G.box(8.6, 0.4, 0.3, 0), color.trim, { p: [0, 0.2, 0.02] })
  kit.add(G.box(0.26, 8.4, 0.26, 0.04), '#2b2a33', { p: [0, 9.4, -0.6] })

  if (vertical === 'Dining') {
    kit.add(G.box(5.2, 2.5, 0.08, 0), '#ffdca6', { p: [-1.2, 2.05, 0.06] }, 1)
    for (const x of [-2.9, -1.2, 0.5]) kit.add(G.box(0.08, 2.5, 0.12, 0), color.trim, { p: [x, 2.05, 0.08] })
    kit.add(G.box(1.5, 3.1, 0.1, 0.02), color.trim, { p: [3, 1.75, 0.08] })
    for (let i = 0; i < 10; i++) {
      kit.add(G.box(0.86, 0.09, 1.55, 0), i % 2 ? color.accent : '#c9402f', { p: [-3.88 + i * 0.86, 3.86, 0.7], r: [0.4, 0, 0] })
    }
  } else if (vertical === 'Movies') {
    kit.add(G.box(6.4, 2.7, 0.08, 0), '#191437', { p: [0, 1.75, 0.06] })
    for (const x of [-1.6, 1.6]) kit.add(G.box(0.08, 2.7, 0.12, 0), color.accent, { p: [x, 1.75, 0.08] })
    kit.add(G.box(8.8, 0.82, 1.7, 0.05), color.trim, { p: [0, 3.82, 0.78] })
    for (let i = 0; i < 15; i++) kit.add(G.sphere(0.1, 8, 6), color.accent, { p: [-4 + i * 0.57, 3.82, 1.66] }, 1)
  } else if (vertical === 'Events') {
    kit.add(G.box(6.6, 3.5, 0.08, 0), '#2b1c3f', { p: [0, 2.15, 0.06] })
    for (const x of [-3.4, 3.4]) kit.add(G.box(0.3, 4, 0.3, 0.03), color.trim, { p: [x, 2.2, 0.2] })
    for (let i = 0; i < 11; i++) {
      kit.add(G.cone(0.3, 0.5, 3), i % 3 === 0 ? '#e65a6f' : i % 3 === 1 ? color.accent : '#5b50e0', { p: [-3.5 + i * 0.7, 4.3, 0.28], r: [Math.PI, 0, 0] })
    }
  } else if (vertical === 'Stores') {
    kit.add(G.box(7, 3.1, 0.08, 0), '#e6f5f1', { p: [0, 2.1, 0.06] }, 1)
    for (const x of [-2.2, 0, 2.2]) {
      kit.add(G.capsule(0.28, 1.1), color.trim, { p: [x, 1.7, 0.2] })
      kit.add(G.sphere(0.22, 10, 8), color.trim, { p: [x, 2.72, 0.2] })
    }
    kit.add(G.box(8.8, 0.18, 1.2, 0.03), color.accent, { p: [0, 3.92, 0.55] })
  } else {
    kit.add(G.torus(2.5, 0.28, 8, 26, Math.PI), color.accent, { p: [0, 1.5, 0.14] })
    kit.add(G.box(5, 2.8, 0.08, 0), '#2a2238', { p: [0, 1.45, 0.06] })
    for (const x of [-3.7, 3.7]) {
      kit.add(G.cylinder(0.05, 0.05, 2.2, 6), color.trim, { p: [x, 6.4, -0.1] })
      kit.add(G.cone(0.42, 0.8, 3), color.accent, { p: [x + 0.38, 7.1, -0.1], r: [0, 0, -Math.PI / 2] })
    }
  }
  return kit
}

const dummy = new THREE.Object3D()
const hidden = new THREE.Matrix4().makeScale(0, 0, 0)

interface ShopSet {
  meshes: THREE.InstancedMesh[]
  lit: THREE.InstancedBufferAttribute
}

/** The street of the year: one real place for every plan, sketched in until the plan is caught. */
export class MemoryLane {
  readonly group = new THREE.Group()
  private readonly boards: THREE.InstancedMesh
  private readonly boardLit: THREE.InstancedBufferAttribute
  private readonly shops = new Map<string, ShopSet>()
  private readonly shopIndex: number[] = []
  private readonly progress: Float32Array
  private readonly visited: Uint8Array

  constructor(private readonly spots: TicketSpot[], busy: [number, number][]) {
    const count = spots.length
    this.progress = new Float32Array(count)
    this.visited = new Uint8Array(count)

    const boardMaterial = curved(
      new THREE.MeshBasicMaterial({ map: atlas.texture, toneMapped: false }),
      pencil('memory-board', {
        uniforms: { uGrid: { value: new THREE.Vector2(GRID.columns, GRID.rows) } },
        vertHead: 'attribute vec2 aCell; uniform vec2 uGrid;',
        vertBody: 'vMapUv = (uv + aCell) / uGrid;',
      }),
    )
    const geometry = photoCardGeometry()
    const cells = new Float32Array(count * 2)
    spots.forEach((spot, index) => cells.set(atlas.cell(spot.memory), index * 2))
    geometry.setAttribute('aCell', new THREE.InstancedBufferAttribute(cells, 2))
    this.boardLit = new THREE.InstancedBufferAttribute(new Float32Array(count), 1)
    this.boardLit.setUsage(THREE.DynamicDrawUsage)
    geometry.setAttribute('aLit', this.boardLit)
    this.boards = unculled(new THREE.InstancedMesh(geometry, boardMaterial, count))
    this.group.add(this.boards)

    const solid = curved(new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.8, metalness: 0 }), pencil('memory-shop'))
    const light = curved(new THREE.MeshBasicMaterial({ vertexColors: true, toneMapped: false }), pencil('memory-shop-light'))
    const verticals = [...new Set(spots.map((spot) => spot.vertical))]
    verticals.forEach((vertical) => {
      const total = spots.filter((spot) => spot.vertical === vertical).length
      const kit = shop(vertical)
      const lit = new THREE.InstancedBufferAttribute(new Float32Array(total), 1)
      lit.setUsage(THREE.DynamicDrawUsage)
      const meshes: THREE.InstancedMesh[] = []
      const solidGeometry = kit.solidGeometry
      const lightGeometry = kit.lightGeometry
      if (solidGeometry) {
        solidGeometry.setAttribute('aLit', lit)
        meshes.push(unculled(new THREE.InstancedMesh(solidGeometry, solid, total)))
      }
      if (lightGeometry) {
        lightGeometry.setAttribute('aLit', lit)
        meshes.push(unculled(new THREE.InstancedMesh(lightGeometry, light, total)))
      }
      this.group.add(...meshes)
      this.shops.set(vertical, { meshes, lit })
    })

    const used = new Map<string, number>()
    spots.forEach((spot, index) => {
      const shopAt = used.get(spot.vertical) ?? 0
      used.set(spot.vertical, shopAt + 1)
      this.shopIndex[index] = shopAt
      this.placeBoard(index, 1)
      const set = this.shops.get(spot.vertical)!
      // Where a set piece already fills the pavement, the hoarding hangs on its own.
      if (busy.some(([from, to]) => spot.venue > from - 8 && spot.venue < to + 8)) {
        set.meshes.forEach((mesh) => mesh.setMatrixAt(shopAt, hidden))
      } else {
        dummy.position.set(spot.side * SHOP_X, 0, -spot.venue - 1)
        dummy.rotation.set(0, -spot.side * BOARD.turn, 0)
        dummy.scale.setScalar(1)
        dummy.updateMatrix()
        set.meshes.forEach((mesh) => mesh.setMatrixAt(shopAt, dummy.matrix))
      }
    })
  }

  private placeBoard(index: number, scale: number) {
    const spot = this.spots[index]
    dummy.position.set(spot.side * BOARD.x, BOARD.y, -spot.venue)
    dummy.rotation.set(0, -spot.side * BOARD.turn, 0)
    dummy.scale.setScalar(BOARD.scale * scale)
    dummy.updateMatrix()
    this.boards.setMatrixAt(index, dummy.matrix)
  }

  private paint(index: number, amount: number) {
    this.boardLit.setX(index, amount)
    this.boardLit.needsUpdate = true
    const set = this.shops.get(this.spots[index].vertical)!
    set.lit.setX(this.shopIndex[index], amount)
    set.lit.needsUpdate = true
  }

  reset() {
    this.progress.fill(0)
    this.visited.fill(0)
    this.spots.forEach((_, index) => {
      this.paint(index, 0)
      this.placeBoard(index, 1)
    })
    this.boards.instanceMatrix.needsUpdate = true
  }

  visit(index: number) {
    this.visited[index] = 1
  }

  update(dt: number) {
    let moved = false
    for (let index = 0; index < this.spots.length; index++) {
      if (!this.visited[index] || this.progress[index] >= 1) continue
      const next = Math.min(this.progress[index] + dt / 0.5, 1)
      this.progress[index] = next
      this.paint(index, next * next * (3 - 2 * next))
      this.placeBoard(index, 1 + Math.sin(next * Math.PI) * 0.06)
      moved = true
    }
    if (moved) this.boards.instanceMatrix.needsUpdate = true
  }
}
