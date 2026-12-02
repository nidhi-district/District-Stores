import * as THREE from 'three'
import { LINES, year } from '../data'
import { type CounterSlot, paintCount, paintFinal, paintLine, paintSaved, POSTER } from '../posters'
import { CameraPath, gateS, LAST_GATE, PAGES, personS } from './camera'
import { Footprints, Ground, makeSky, rise, Road, Skyline, Street } from './city'
import { Gate } from './gates'
import { D } from './palette'
import { Person, STRIDE, YOU } from './person'
import { Route } from './route'
import { Sets } from './sets'

const SCALE = 1.25
/** Long, unhurried steps: the walk between two tickets should never look like a sprint. */
const CADENCE = 1.4
const TICKET_SCALE = 0.8
/** Past this point the person has turned round to look back at the road. */
const LOOK_BACK = LAST_GATE + 0.55

function ticket(paint: (c: CanvasRenderingContext2D) => CounterSlot | null) {
  const canvas = document.createElement('canvas')
  canvas.width = Math.round(POSTER.w * TICKET_SCALE)
  canvas.height = Math.round(POSTER.h * TICKET_SCALE)
  const c = canvas.getContext('2d')!
  c.scale(TICKET_SCALE, TICKET_SCALE)
  return { canvas, slot: paint(c) }
}

function dampAngle(from: number, to: number, rate: number, dt: number) {
  const delta = Math.atan2(Math.sin(to - from), Math.cos(to - from))
  return from + delta * (1 - Math.exp(-rate * dt))
}

export class Journey {
  readonly renderer: THREE.WebGLRenderer
  private readonly scene = new THREE.Scene()
  private readonly camera = new THREE.PerspectiveCamera(56, 0.46, 0.25, 1000)
  private readonly route = new Route()
  private readonly path = new CameraPath(this.route)
  private readonly ground = new Ground()
  private readonly road = new Road(this.route)
  private readonly sets = new Sets(this.route)
  private readonly person = new Person(YOU, false)
  private readonly shadow: THREE.Mesh
  private readonly footprints: Footprints
  private readonly gates: Gate[] = []
  private lastS = personS(0)
  private walk = 0
  private phase = 0
  private heading = 1
  private facing: number
  private look = 0

  constructor(canvas: HTMLCanvasElement) {
    this.renderer = new THREE.WebGLRenderer({ canvas, antialias: true, powerPreference: 'high-performance' })
    this.renderer.toneMapping = THREE.NeutralToneMapping
    this.renderer.setClearColor(D.ground)

    this.scene.add(makeSky(), this.ground.mesh, this.road.mesh, new Skyline(this.route).mesh, new Street(this.route).group, this.sets.group)
    this.scene.add(new THREE.HemisphereLight('#f4f2ff', D.raised, 1.5))
    const key = new THREE.DirectionalLight('#ffffff', 2.1)
    key.position.set(6, 10, 8)
    const fill = new THREE.DirectionalLight('#ffffff', 0.5)
    fill.position.set(-5, 3, -6)
    this.scene.add(key, fill)

    this.footprints = new Footprints(this.route, personS(0) + 0.5, personS(PAGES - 1), STRIDE * SCALE * CADENCE)
    this.scene.add(this.footprints.mesh)

    const blob = document.createElement('canvas')
    blob.width = blob.height = 128
    const b = blob.getContext('2d')!
    const fall = b.createRadialGradient(64, 64, 6, 64, 64, 64)
    fall.addColorStop(0, 'rgba(0,0,0,.62)')
    fall.addColorStop(0.6, 'rgba(0,0,0,.26)')
    fall.addColorStop(1, 'rgba(0,0,0,0)')
    b.fillStyle = fall
    b.fillRect(0, 0, 128, 128)
    this.shadow = new THREE.Mesh(
      new THREE.PlaneGeometry(1.5, 2.1),
      new THREE.MeshBasicMaterial({ map: new THREE.CanvasTexture(blob), transparent: true, depthWrite: false, toneMapped: false }),
    )
    this.shadow.rotation.order = 'YXZ'
    this.shadow.rotation.x = -Math.PI / 2
    this.shadow.renderOrder = 2
    this.scene.add(this.shadow)

    this.person.root.scale.setScalar(SCALE)
    this.scene.add(this.person.root)
    this.facing = this.route.yaw(this.lastS)

    const papers: { paint: (c: CanvasRenderingContext2D) => CounterSlot | null; target: number }[] = [
      { paint: paintCount, target: year.outings },
      ...LINES.map((line) => ({ paint: (c: CanvasRenderingContext2D) => paintLine(c, line), target: line.count })),
      { paint: paintSaved, target: year.saved },
      { paint: paintFinal, target: 0 },
    ]
    papers.forEach(({ paint, target }, index) => {
      const { canvas: poster, slot } = ticket(paint)
      const gate = new Gate(this.route, gateS(index + 1), poster, slot, target)
      this.gates.push(gate)
      this.scene.add(gate.group)
    })
  }

  resize(width: number, height: number, ratio: number) {
    this.renderer.setPixelRatio(ratio)
    this.renderer.setSize(width, height, false)
    this.camera.aspect = width / height
    this.camera.updateProjectionMatrix()
  }

  /** Uploads every ticket up front, so nothing hitches the first time it comes into view. */
  warm() {
    for (const gate of this.gates) this.renderer.initTexture(gate.texture)
    this.renderer.compile(this.scene, this.camera)
  }

  /** Snap the world to a page, with numbers already landed. Used for debugging and replay. */
  jump(c: number) {
    const s = personS(c)
    this.lastS = s
    this.walk = Math.abs(c - Math.round(c)) > 0.04 ? 1 : 0
    this.phase = s / (STRIDE * SCALE * CADENCE)
    this.facing = this.route.yaw(s) + (c > LOOK_BACK ? Math.PI : 0)
    this.heading = 1
    this.look = Math.round(c) > 0 && Math.round(c) <= LAST_GATE && this.walk === 0 ? 1 : 0
    for (const gate of this.gates) {
      if (gate.s <= s + 1) gate.settle()
      else gate.reset()
    }
    this.frame(c, 0, 0.6)
  }

  frame(c: number, dt: number, time: number) {
    const s = personS(c)
    const moved = s - this.lastS
    this.lastS = s
    if (dt > 0) {
      const speed = Math.abs(moved) / dt
      this.walk += (Math.min(speed / 1.4, 1) - this.walk) * (1 - Math.exp(-9 * dt))
      this.phase += Math.abs(moved) / (STRIDE * SCALE * CADENCE)
      if (moved < -1e-4) this.heading = -1
      else if (moved > 1e-4) this.heading = 1
      const backwards = this.heading < 0 && this.walk > 0.1
      const toward = this.route.yaw(s) + (backwards !== c > LOOK_BACK ? Math.PI : 0)
      this.facing = dampAngle(this.facing, toward, 8, dt)
      const page = Math.round(c)
      const resting = page > 0 && page <= LAST_GATE && Math.abs(c - page) < 0.05 ? 1 : 0
      this.look += (resting - this.look) * (1 - Math.exp(-4 * dt))
    }

    const root = this.person.root
    this.route.at(s, 0, 0, root.position)
    root.rotation.y = this.facing
    this.person.pose(this.phase, this.walk, time, this.look)
    this.shadow.position.set(root.position.x, 0.02, root.position.z)
    this.shadow.rotation.y = this.facing

    rise.front.value = THREE.MathUtils.lerp(-16, s + 36, THREE.MathUtils.smoothstep(c, 0, 0.85))
    this.road.update(THREE.MathUtils.lerp(s + 1.6, s + 30, THREE.MathUtils.smoothstep(c, 0, 0.7)))
    this.footprints.update(s)
    this.ground.update(root.position)
    this.sets.update(time, s, c > LAST_GATE)

    const landed = Math.round(c)
    const arrived = Math.abs(c - landed) < 0.015
    if (arrived && landed === 0) for (const gate of this.gates) gate.reset()
    this.gates.forEach((gate, index) => gate.update(s - 3, dt, arrived && landed === index + 1))

    this.path.apply(c, this.camera, time)
    this.renderer.render(this.scene, this.camera)
  }

  dispose() {
    this.renderer.dispose()
  }
}
