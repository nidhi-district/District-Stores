import * as THREE from 'three'
import { RoomEnvironment } from 'three/examples/jsm/environments/RoomEnvironment.js'
import { buildLevel, MONTH_LENGTH, MONTHS, ROAD_END, ROAD_START, year } from '../data'
import { CHAPTERS } from '../story'
import { bend, ink } from './bend'
import { Road, Sky, Skyline, Street } from './city'
import { Particles, Rain } from './fx'
import { MemoryLane } from './lane'
import { autoRickshaw } from './models'
import { AANYA_D, cinemaHall, coinRain, concert, diningStreet, diwaliLane, finaleRamp, holiGate, mallAndKites, monthGate, Piece, plusOneStop } from './pieces'
import { LiveTheme } from './themes'

const WHITE = new THREE.Color('#ffffff')
const PAPER = new THREE.Color(0.86, 0.83, 0.76)
const look = new THREE.Vector3()
const point = new THREE.Vector3()

/** The whole film as a pure function of scroll: the same position always shows the same frame, in either direction. */
export class Journey {
  private theme = new LiveTheme()
  private sky = new Sky()
  private road = new Road()
  private skyline = new Skyline()
  private street = new Street()
  private rain = new Rain()
  private sparks = new Particles(900, THREE.NormalBlending, 0.34)
  private powder = new Particles(500, THREE.NormalBlending, 0, 0.2)
  private auto = autoRickshaw()
  private pieces: Piece[]
  private aanya: ReturnType<typeof plusOneStop>
  private hemisphere = new THREE.HemisphereLight('#ffffff', '#3a2d55', 1.1)
  private key = new THREE.DirectionalLight('#fff3df', 1.9)
  private eyes: THREE.CatmullRomCurve3
  private looks: THREE.CatmullRomCurve3
  private time = 0
  private fireworkClock = 0

  constructor(private scene: THREE.Scene, private camera: THREE.PerspectiveCamera, renderer: THREE.WebGLRenderer) {
    const environment = new THREE.PMREMGenerator(renderer)
    scene.environment = environment.fromScene(new RoomEnvironment(), 0.04).texture
    scene.environmentIntensity = 0.07
    environment.dispose()
    scene.fog = new THREE.Fog('#000000', 110, 460)
    this.key.position.set(5, 16, 10)
    scene.add(this.hemisphere, this.key)
    scene.add(this.sky.mesh, this.road.mesh, this.skyline.group, this.street.group, this.rain.lines, this.sparks.points, this.powder.points, this.auto.root)

    const gates = MONTHS.map((_, month) => monthGate(month))
    this.aanya = plusOneStop()
    const fullPavement = [diningStreet(), holiGate(this.powder), cinemaHall(), concert(), mallAndKites(), this.aanya]
    this.pieces = [...gates, ...fullPavement, coinRain(), diwaliLane(), finaleRamp()]
    this.pieces.forEach((piece) => scene.add(piece.group))
    const lane = new MemoryLane(buildLevel(year).tickets, fullPavement.map((piece) => [piece.from, piece.to]))
    scene.add(lane.group)

    const rigs = CHAPTERS.map((chapter) => chapter.rig)
    this.eyes = new THREE.CatmullRomCurve3(rigs.map((rig) => new THREE.Vector3(rig.eye[0], rig.eye[1], rig.eye[2] - rig.d)), false, 'catmullrom', 0.35)
    this.looks = new THREE.CatmullRomCurve3(rigs.map((rig) => new THREE.Vector3(rig.look[0], rig.look[1], rig.look[2] - rig.d)), false, 'catmullrom', 0.35)
  }

  /** `u` is the chapter position: 0 rests on the first chapter's camera, 1 on the second, and so on. */
  update(raw: number, u: number) {
    const dt = Math.min(raw, 0.05)
    this.time += dt
    const last = CHAPTERS.length - 1
    const at = THREE.MathUtils.clamp(u, 0, last)
    const index = Math.min(Math.floor(at), last - 1)
    const fraction = at - index
    const from = CHAPTERS[index].rig
    const to = CHAPTERS[index + 1].rig
    const d = THREE.MathUtils.lerp(from.d, to.d, fraction)

    this.eyes.getPoint(at / last, this.camera.position)
    this.looks.getPoint(at / last, look)
    this.camera.lookAt(look)
    this.camera.fov = THREE.MathUtils.lerp(from.fov, to.fov, fraction)
    this.camera.updateProjectionMatrix()

    // The colour front runs just ahead of the camera, then takes the whole city at the end.
    const opening = THREE.MathUtils.smoothstep(at, 0.05, 1)
    const closing = THREE.MathUtils.smoothstep(at, last - 2, last - 1)
    ink.front.value = THREE.MathUtils.lerp(-70, d + 44, opening) + closing * 1800
    ink.amount.value = 1
    const paper = 1 - THREE.MathUtils.smoothstep(at, 0.15, 1)

    const altitude = 1 - THREE.MathUtils.smoothstep(at, 0.2, 1) + THREE.MathUtils.smoothstep(at, last - 1, last)
    const curve = 1 - Math.min(altitude, 1)
    bend.value.set(Math.sin(d * 0.0031) * 0.0011 * curve, 0.00105 * curve)

    const position = THREE.MathUtils.clamp((d - ROAD_START) / MONTH_LENGTH, 0, 11.999)
    this.theme.set(position)
    const fog = this.scene.fog as THREE.Fog
    fog.color.copy(this.theme.fog).lerp(PAPER, paper)
    this.hemisphere.color.copy(this.theme.mid).lerp(WHITE, 0.72)
    this.hemisphere.groundColor.copy(this.theme.low).lerp(this.theme.building, 0.5)
    this.hemisphere.intensity = 1.72 * this.theme.light
    this.key.color.copy(this.theme.sun).lerp(WHITE, 0.4)
    this.key.intensity = 1.45 * this.theme.light
    this.key.position.set(5, 16, -d + 10)
    this.key.target.position.set(0, 0, -d)
    this.key.target.updateMatrixWorld()

    this.sky.update(this.theme, this.camera.position, 1 - closing, paper)
    this.road.update(this.theme, d)
    this.skyline.update(this.theme, d)
    this.street.update(d)
    point.set(0, 0, -d)
    this.rain.update(this.theme.rain, this.time, point)

    this.pieces.forEach((piece) => {
      const near = d > piece.from - 400 && d < piece.to + 60
      piece.group.visible = near && piece.to <= ROAD_END + 1
      if (near) piece.tick?.(this.time, d, dt)
    })

    const picked = d >= AANYA_D
    this.aanya.show(!picked)
    this.auto.passenger.visible = picked
    const weave = Math.sin(d * 0.018) * 0.8
    this.auto.root.position.set(weave, 0, -d)
    this.auto.tilt.rotation.y = -Math.cos(d * 0.018) * 0.06
    this.auto.tilt.position.y = Math.sin(this.time * 7) * 0.012
    this.auto.wheels.forEach((wheel) => (wheel.rotation.x = -d / 0.36))

    const november = d > 1546 && d < 1700
    if ((november || closing > 0.4) && this.time > this.fireworkClock) {
      this.fireworkClock = this.time + 0.8 + Math.random() * 0.8
      const colors = ['#f26d6d', '#f7c04a', '#f28cc4', '#8f83f0', '#5ccdb6', '#fff4dc']
      this.sparks.emit({
        x: (Math.random() - 0.5) * 52,
        y: 28 + Math.random() * 26,
        z: -d - 60 - Math.random() * 70,
        color: colors[Math.floor(Math.random() * colors.length)],
        count: 44,
        speed: 17,
        size: 0.5,
        life: 1.25,
        gravity: 5,
        drag: 1.6,
      })
    }
    const drawing = this.scene.userData.drawingHeight as number | undefined
    if (drawing) [this.sparks, this.powder].forEach((particles) => particles.setViewport(drawing, this.camera.fov))
    this.sparks.update(dt)
    this.powder.update(dt)
  }
}
