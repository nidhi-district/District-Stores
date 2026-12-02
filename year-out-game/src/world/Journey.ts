import * as THREE from 'three'
import { LINES, year } from '../data'
import { type CounterSlot, paintCount, paintFinal, paintIntro, paintLine, paintSaved, POSTER } from '../posters'
import { CameraPath, cameraS, LAST_CARD, REST } from './camera'
import { Ground, makeSky, rise, Road, Skyline, Street } from './city'
import { Card } from './gates'
import { D } from './palette'
import { Route } from './route'
import { Sets } from './sets'

const TICKET_SCALE = 0.8

function ticket(paint: (c: CanvasRenderingContext2D) => CounterSlot | null) {
  const canvas = document.createElement('canvas')
  canvas.width = Math.round(POSTER.w * TICKET_SCALE)
  canvas.height = Math.round(POSTER.h * TICKET_SCALE)
  const c = canvas.getContext('2d')!
  c.scale(TICKET_SCALE, TICKET_SCALE)
  return { canvas, slot: paint(c) }
}

export class Journey {
  readonly renderer: THREE.WebGLRenderer
  private readonly scene = new THREE.Scene()
  private readonly camera = new THREE.PerspectiveCamera(50, 0.46, 0.25, 1000)
  private readonly route = new Route()
  private readonly path = new CameraPath(this.route)
  private readonly ground = new Ground()
  private readonly road = new Road(this.route)
  private readonly sets = new Sets(this.route)
  private readonly cards: Card[] = []
  private readonly focus = new THREE.Vector3()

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

    // The whole avenue is built from the start: nothing rises, drops or pops while you scroll.
    rise.front.value = 1e5
    this.road.update(1e5)

    const papers: { paint: (c: CanvasRenderingContext2D) => CounterSlot | null; target: number }[] = [
      { paint: paintIntro, target: 0 },
      { paint: paintCount, target: year.outings },
      ...LINES.map((line) => ({ paint: (c: CanvasRenderingContext2D) => paintLine(c, line), target: line.count })),
      { paint: paintSaved, target: year.saved },
      { paint: paintFinal, target: 0 },
    ]
    papers.forEach(({ paint, target }, page) => {
      const { canvas: poster, slot } = ticket(paint)
      const card = new Card(this.route, page, poster, slot, target)
      this.cards.push(card)
      this.scene.add(card.group)
    })
  }

  resize(width: number, height: number, ratio: number) {
    this.renderer.setPixelRatio(ratio)
    this.renderer.setSize(width, height, false)
    this.camera.aspect = width / height
    this.camera.updateProjectionMatrix()
  }

  /** Uploads every card up front, so nothing hitches the first time it comes into view. */
  warm() {
    for (const card of this.cards) this.renderer.initTexture(card.texture)
    this.renderer.compile(this.scene, this.camera)
  }

  /** Snap the world to a page, with numbers already landed. Used for debugging and replay. */
  jump(c: number) {
    for (const card of this.cards) {
      if (card.page <= Math.round(c)) card.settle()
      else card.reset()
    }
    this.frame(c, 0, 0.6)
  }

  frame(c: number, dt: number, time: number) {
    const s = cameraS(c)
    this.path.apply(c, this.camera)
    const halfHeight = this.path.halfHeight(this.camera)

    const landed = Math.round(c)
    const arrived = Math.abs(c - landed) < 0.015
    if (arrived && landed === 0) for (const card of this.cards) card.reset()
    for (const card of this.cards) card.update(c, halfHeight, dt, arrived && landed === card.page)
    // While the camera circles the final card, the card turns with it, so you never see it edge-on.
    if (c > LAST_CARD) this.cards[LAST_CARD].face(this.camera.position)
    else this.cards[LAST_CARD].face(this.route.at(cameraS(LAST_CARD), 0, 0, this.focus))

    this.ground.update(this.route.at(s + REST, 0, 0, this.focus))
    this.sets.update(time, s, c > LAST_CARD)
    this.renderer.render(this.scene, this.camera)
  }

  dispose() {
    this.renderer.dispose()
  }
}
