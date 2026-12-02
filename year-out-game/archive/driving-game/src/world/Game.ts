import * as THREE from 'three'
import { RoomEnvironment } from 'three/examples/jsm/environments/RoomEnvironment.js'
import { atlas, CELL, GRID, PHOTO } from '../atlas'
import { audio } from '../audio'
import { buildLevel, debug, LANE, monthStart, MONTH_LENGTH, MONTHS, native, ObstacleKind, ObstacleSpot, ROAD_END, ROAD_START, rupees, TicketSpot, year } from '../data'
import { initialRun, useGame } from '../store'
import { bend, curved } from './bend'
import { Road, Sky, Skyline, Street } from './city'
import { Particles, Rain } from './fx'
import { MemoryLane } from './lane'
import { canvasTexture, Kit, signPlane, unculled } from './kit'
import { autoRickshaw, cones, couch, cow, mondayBarrier, ticketGeometry } from './models'
import { AANYA_D, cinemaHall, coinRain, concert, diningStreet, diwaliLane, finaleRamp, holiGate, mallAndKites, monthGate, Piece, plusOneStop, RAMP_HEIGHT, RAMP_LENGTH } from './pieces'
import { LiveTheme } from './themes'

const v = new THREE.Vector3()
const lookTarget = new THREE.Vector3()
const dummy = new THREE.Object3D()
const hidden = new THREE.Matrix4().makeScale(0, 0, 0)
const WHITE = new THREE.Color('#ffffff')
const MOSAIC_TILES = 170

interface Chapter {
  d: number
  kicker: string
  title: string
  line: string
  color: string
  fired?: boolean
}

interface LiveObstacle extends ObstacleSpot {
  index: number
  angle: number
  hit: boolean
  fly: number
  spin: THREE.Vector3
  velocity: THREE.Vector3
  position: THREE.Vector3
}

const CLEARANCE: Record<ObstacleKind, number> = { couch: 0.95, cow: 1.42, cones: 0.72, monday: 99 }
const QUIPS: Record<ObstacleKind, string[]> = {
  couch: ['The couch almost got you', '“Just five more minutes”', 'Stayed in. Regretted it.'],
  cow: ['Cow has right of way', 'Moo. Plan delayed.', 'Delhi traffic, classic'],
  monday: ['Monday got you', 'Work ran late', '“Let’s reschedule?”'],
  cones: ['Road work. Obviously.', 'Diversion ahead', 'Metro construction, again'],
}

export class Game {
  private theme = new LiveTheme()
  private sky = new Sky()
  private road = new Road()
  private skyline = new Skyline()
  private street = new Street()
  private rain = new Rain()
  private sparks = new Particles(1200, THREE.NormalBlending, 0.34)
  private powder = new Particles(500, THREE.NormalBlending, 0, 0.2)
  private auto = autoRickshaw()
  private level = buildLevel(year)
  private pieces: Piece[]
  private aanya: ReturnType<typeof plusOneStop>
  private chapters: Chapter[]

  private memoryLane: MemoryLane
  private visits = new Map<number, number>()
  private postcardClock = 0
  private tickets: THREE.InstancedMesh
  private shadows: THREE.InstancedMesh
  private mosaic: THREE.InstancedMesh
  private mosaicTargets: { x: number; y: number; delay: number; tilt: number }[] = []
  private mosaicTile = 1
  private ticketState: Float32Array
  private ticketOrigin: Float32Array
  private obstacles: LiveObstacle[] = []
  private obstacleMeshes = new Map<ObstacleKind, THREE.InstancedMesh[]>()
  private pendingObstacles = new Set<ObstacleKind>()

  private time = 0
  private d = 0
  private lane = 0
  private x = 0
  private y = 0
  private vy = 0
  private speed = 24
  private slow = 1
  private boostTime = 0
  private shake = 0
  private wheelAngle = 0
  private countClock = 0
  private finaleClock = 0
  private toastClock = 0
  private calloutClock = 0
  private fireworkClock = 0
  private idCounter = 0
  private pickedUp = false
  private sunAmount = 1
  private readonly anchor = new THREE.Vector3(0, 27, -ROAD_END - 62)
  private readonly flyFrom = new THREE.Vector3()
  private readonly reduceMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches

  constructor(private scene: THREE.Scene, private camera: THREE.PerspectiveCamera, renderer: THREE.WebGLRenderer) {
    const environment = new THREE.PMREMGenerator(renderer)
    scene.environment = environment.fromScene(new RoomEnvironment(), 0.04).texture
    scene.environmentIntensity = 0.07
    environment.dispose()
    scene.fog = new THREE.Fog('#000000', 95, 390)

    const hemisphere = new THREE.HemisphereLight('#ffffff', '#3a2d55', 1.1)
    const key = new THREE.DirectionalLight('#fff3df', 1.9)
    key.position.set(5, 16, 10)
    scene.add(hemisphere, key)
    this.hemisphere = hemisphere
    this.key = key

    scene.add(this.sky.mesh, this.road.mesh, this.skyline.group, this.street.group, this.rain.lines, this.sparks.points, this.powder.points, this.auto.root)

    const gates = MONTHS.map((_, month) => monthGate(month))
    this.aanya = plusOneStop()
    const fullPavement = [diningStreet(), holiGate(this.powder), cinemaHall(), concert(), mallAndKites(), this.aanya]
    this.pieces = [...gates, ...fullPavement, coinRain(), diwaliLane(), finaleRamp()]
    this.pieces.forEach((piece) => scene.add(piece.group))
    this.memoryLane = new MemoryLane(this.level.tickets, fullPavement.map((piece) => [piece.from, piece.to]))
    scene.add(this.memoryLane.group)

    const cardMaterial = curved(new THREE.MeshBasicMaterial({ map: atlas.texture, toneMapped: false }), {
      key: 'photo-card',
      uniforms: { uGrid: { value: new THREE.Vector2(GRID.columns, GRID.rows) } },
      vertHead: 'attribute vec2 aCell; uniform vec2 uGrid;',
      vertBody: 'vMapUv = (uv + aCell) / uGrid;',
    })
    const count = this.level.tickets.length
    // On the road a plan is just a bright ticket. The photo belongs to the place it unlocks.
    this.tickets = unculled(new THREE.InstancedMesh(ticketGeometry(), curved(new THREE.MeshBasicMaterial({ vertexColors: true, toneMapped: false }), { key: 'road-ticket' }), count))
    const tint = new THREE.Color()
    this.level.tickets.forEach((ticket, index) => this.tickets.setColorAt(index, tint.set(ticket.color)))

    const shadowTexture = canvasTexture(64, 64, (c, w, h) => {
      const fade = c.createRadialGradient(w / 2, h / 2, 0, w / 2, h / 2, w / 2)
      fade.addColorStop(0, 'rgba(0,0,0,.42)')
      fade.addColorStop(1, 'rgba(0,0,0,0)')
      c.fillStyle = fade
      c.fillRect(0, 0, w, h)
    })
    const shadowGeometry = new THREE.PlaneGeometry(2, 1.1)
    shadowGeometry.rotateX(-Math.PI / 2)
    this.shadows = unculled(new THREE.InstancedMesh(shadowGeometry, curved(new THREE.MeshBasicMaterial({ map: shadowTexture, transparent: true, depthWrite: false, toneMapped: false }), { key: 'card-shadow' }), count))

    const tileGeometry = new THREE.PlaneGeometry(1, PHOTO.height / PHOTO.width, 1, 1)
    const uv = tileGeometry.attributes.uv
    for (let i = 0; i < uv.count; i++) {
      uv.setXY(i, (PHOTO.x + uv.getX(i) * PHOTO.width) / CELL.width, 1 - (PHOTO.y + (1 - uv.getY(i)) * PHOTO.height) / CELL.height)
    }
    this.mosaic = unculled(new THREE.InstancedMesh(tileGeometry, cardMaterial, MOSAIC_TILES))
    this.mosaic.geometry.setAttribute('aCell', new THREE.InstancedBufferAttribute(new Float32Array(MOSAIC_TILES * 2), 2))
    this.mosaic.count = 0
    scene.add(this.tickets, this.shadows, this.mosaic)
    this.ticketState = new Float32Array(this.level.tickets.length)
    this.ticketOrigin = new Float32Array(this.level.tickets.length * 3)

    this.buildObstacles()
    this.chapters = this.buildChapters()
    this.camera.position.set(Math.sin(2.42) * 10, 2.1, Math.cos(2.42) * 10)
    this.reset()
    if (debug.start) {
      window.setTimeout(() => {
        this.start()
        for (let frame = 0; frame < debug.advance * 60; frame++) this.update(1 / 60)
        const run = useGame.getState()
        document.title = `phase=${run.phase} month=${run.month} caught=${run.caught} hits=${run.hits} best=${run.bestCombo} d=${Math.round(this.d)}`
      }, 300)
    }
  }

  private hemisphere: THREE.HemisphereLight
  private key: THREE.DirectionalLight

  private buildChapters(): Chapter[] {
    return [
      { d: monthStart(0) + 8, kicker: 'January', title: `${year.outings} plans ahead`, line: 'Each ticket colours in a place you went.', color: '#dfff51' },
      { d: monthStart(1) + 8, kicker: 'February', title: `${year.tables} tables`, line: `${year.usualSpot} knows your order by now.`, color: '#ff8f76' },
      { d: monthStart(2) + 8, kicker: 'March', title: 'Holi hai!', line: 'You wore white. Bold choice.', color: '#ff5fc0' },
      { d: monthStart(3) + 8, kicker: 'April', title: `${year.movies} movies`, line: `${year.movieHours} hours in the dark. Always Row H, Seat 7.`, color: '#c9b6ff' },
      { d: monthStart(4) + 8, kicker: 'May', title: '44° outside', line: 'Everyone stayed in. You did not.', color: '#ffb338' },
      { d: monthStart(5) + 8, kicker: 'June', title: `${year.liveNights} nights live`, line: `${year.topEvent} was the loudest.`, color: '#ff6ccf' },
      { d: monthStart(6) + 8, kicker: 'July', title: 'It poured', line: 'You went out anyway.', color: '#74f1ff' },
      { d: monthStart(7) + 8, kicker: 'August', title: `${year.hubVisits} hub visits`, line: `${year.hub} is basically your second home.`, color: '#ff9933' },
      { d: AANYA_D - 34, kicker: 'September', title: `${year.plusOne} needs a ride`, line: `${year.plusOneCount} plans together. Don’t leave her waiting.`, color: '#ff8fda' },
      { d: monthStart(9) + 8, kicker: 'October', title: `${rupees(year.saved)} saved`, line: `That’s about ${year.ticketsSaved} movie tickets.`, color: '#dfff51' },
      { d: monthStart(10) + 8, kicker: 'November', title: 'Happy Diwali', line: 'Your busiest month. 12 plans, zero sleep.', color: '#ffc04d' },
      { d: monthStart(11) + 18, kicker: 'December', title: 'Still wide open', line: 'No plans yet. Hit the ramp.', color: '#dfff51' },
    ]
  }

  private buildObstacles() {
    const models: Record<ObstacleKind, Kit> = { couch: couch(), cow: cow(), cones: cones(), monday: mondayBarrier() }
    const counts: Record<ObstacleKind, number> = { couch: 0, cow: 0, cones: 0, monday: 0 }
    this.level.obstacles.forEach((spot) => {
      const index = counts[spot.kind]++
      const angle = spot.kind === 'couch' ? Math.PI : spot.kind === 'cow' ? (index % 2 ? 1.05 : -1.05) + Math.PI : 0
      this.obstacles.push({ ...spot, index, angle, hit: false, fly: 0, spin: new THREE.Vector3(), velocity: new THREE.Vector3(), position: new THREE.Vector3(spot.lane * LANE, 0, -spot.d) })
    })
    ;(Object.keys(models) as ObstacleKind[]).forEach((kind) => {
      const meshes = models[kind].instanced(Math.max(counts[kind], 1))
      if (kind === 'monday') {
        const label = canvasTexture(512, 180, (c, w, h) => {
          c.fillStyle = '#f6f1e6'
          c.fillRect(0, 0, w, h)
          c.fillStyle = '#d81e3a'
          c.font = '132px Anton'
          c.textAlign = 'center'
          c.textBaseline = 'middle'
          c.fillText('MONDAY', w / 2, h / 2 + 6)
        })
        const plate = signPlane(label, 1, 1, 1.25, false)
        const geometry = new THREE.PlaneGeometry(2.55, 0.9)
        geometry.translate(0, 1.56, 0.062)
        meshes.push(unculled(new THREE.InstancedMesh(geometry, plate.material as THREE.Material, Math.max(counts.monday, 1))))
      }
      this.obstacleMeshes.set(kind, meshes)
      this.scene.add(...meshes)
    })
  }

  private placeObstacle(obstacle: LiveObstacle) {
    dummy.position.copy(obstacle.position)
    dummy.rotation.set(obstacle.spin.x * obstacle.fly, obstacle.angle + obstacle.spin.y * obstacle.fly, obstacle.spin.z * obstacle.fly)
    dummy.scale.setScalar(obstacle.fly > 1.3 ? 0 : 1)
    dummy.updateMatrix()
    this.obstacleMeshes.get(obstacle.kind)!.forEach((mesh) => mesh.setMatrixAt(obstacle.index, dummy.matrix))
    this.pendingObstacles.add(obstacle.kind)
  }

  reset() {
    useGame.setState({ ...initialRun })
    this.d = 0
    this.lane = 0
    this.x = 0
    this.y = 0
    this.vy = 0
    this.speed = 24
    this.slow = 1
    this.boostTime = 0
    this.shake = 0
    this.finaleClock = 0
    this.pickedUp = false
    this.auto.passenger.visible = false
    this.ticketState.fill(0)
    this.memoryLane.reset()
    this.visits.clear()
    this.postcardClock = 0
    this.chapters.forEach((chapter) => (chapter.fired = false))
    this.obstacles.forEach((obstacle) => {
      obstacle.hit = false
      obstacle.fly = 0
      obstacle.spin.set(0, 0, 0)
      obstacle.position.set(obstacle.lane * LANE, 0, -obstacle.d)
      this.placeObstacle(obstacle)
    })
    this.pieces.forEach((piece) => piece.reset?.())
    this.sparks.clear()
    this.powder.clear()
    this.mosaic.count = 0
    this.mosaicTargets = []
    this.skyline.reset()
    this.street.reset()
    audio.reset()
  }

  start() {
    audio.unlock()
    this.reset()
    if (debug.seek > 0) this.seek(debug.seek)
    this.countClock = 3
    useGame.setState({ phase: 'countdown', count: 3 })
    audio.horn()
  }

  private seek(fraction: number) {
    const target = ROAD_START + (ROAD_END - ROAD_START) * fraction
    this.d = target
    this.level.tickets.forEach((ticket, index) => {
      if (ticket.d < target) this.ticketState[index] = -1
    })
    this.chapters.forEach((chapter) => {
      if (chapter.d < target) chapter.fired = true
    })
    if (target > AANYA_D) {
      this.pickedUp = true
      this.auto.passenger.visible = true
      this.aanya.show(false)
    }
    useGame.setState({ month: this.monthAt(target) })
    this.skyline.update(this.theme, this.d)
    this.street.update(this.d)
    this.camera.position.set(0, 5.15, -this.d + 9.3)
  }

  pause() {
    if (useGame.getState().phase !== 'play') return
    useGame.setState({ phase: 'paused' })
    audio.stop()
  }

  resume() {
    if (useGame.getState().phase !== 'paused') return
    audio.unlock()
    audio.play()
    useGame.setState({ phase: 'play' })
  }

  /** Skips straight to the ending, as if the road had been driven. */
  finishNow() {
    this.d = ROAD_END
    this.beginFinale()
  }

  steer(direction: -1 | 1) {
    const phase = useGame.getState().phase
    if (phase !== 'play' && phase !== 'countdown') return
    const next = THREE.MathUtils.clamp(this.lane + direction, -1, 1)
    if (next !== this.lane) {
      this.lane = next
      audio.whoosh()
    }
  }

  jump() {
    if (useGame.getState().phase !== 'play' || this.y > 0.02 || this.onRamp()) return
    this.vy = 11.4
    audio.whoosh()
    this.haptic('light')
  }

  honk() {
    audio.horn()
  }

  private onRamp() {
    return this.d > ROAD_END - RAMP_LENGTH
  }

  private monthAt(d: number) {
    return THREE.MathUtils.clamp(Math.floor((d - ROAD_START) / MONTH_LENGTH), 0, 11)
  }

  private haptic(style: 'light' | 'medium' | 'heavy' | 'success') {
    native()?.postMessage({ type: 'haptic', style })
  }

  private toast(text: string) {
    this.toastClock = 1.5
    useGame.setState({ toast: { id: ++this.idCounter, text } })
  }

  update(raw: number) {
    const phase = useGame.getState().phase
    if (phase === 'paused') return
    const dt = Math.min(raw, 0.05)
    this.time += dt

    if (phase === 'intro') this.updateIntro(dt)
    if (phase === 'countdown') this.updateCountdown(dt)
    if (phase === 'play') this.updatePlay(dt)
    if (phase === 'finale' || phase === 'result') this.updateFinale(dt, phase)

    this.updateWorld(dt)
    this.updateTickets(dt)
    this.updateObstacles(dt)
    this.updateAutoModel(dt)
    if (phase !== 'finale' && phase !== 'result' && phase !== 'intro') this.updateChaseCamera(dt)
  }

  private updateIntro(dt: number) {
    const angle = 2.42 + Math.sin(this.time * 0.2) * 0.5
    const radius = 10 + Math.sin(this.time * 0.3) * 0.5
    v.set(Math.sin(angle) * radius, 2.1 + Math.sin(this.time * 0.4) * 0.3, Math.cos(angle) * radius)
    this.camera.position.lerp(v, 1 - Math.exp(-dt * 2.6))
    lookTarget.set(0, 3.15, 0)
    this.camera.lookAt(lookTarget)
    this.camera.fov = 48
    this.camera.updateProjectionMatrix()
    bend.value.set(0, 0.0007)
  }

  private updateCountdown(dt: number) {
    const before = Math.ceil(this.countClock)
    this.countClock -= dt
    const after = Math.ceil(this.countClock)
    if (after !== before && after > 0) {
      useGame.setState({ count: after })
      audio.whoosh()
    }
    if (this.countClock <= 0) {
      useGame.setState({ phase: 'play', count: 0 })
      audio.play()
      audio.boost()
    }
  }

  private updatePlay(dt: number) {
    const progress = (this.d - ROAD_START) / (ROAD_END - ROAD_START)
    const target = 23 + Math.max(progress, 0) * 12 + (this.boostTime > 0 ? 6 : 0)
    this.speed += (target - this.speed) * (1 - Math.exp(-dt * 3))
    this.slow += (1 - this.slow) * (1 - Math.exp(-dt * 2.6))
    this.d += this.speed * this.slow * dt

    if (this.boostTime > 0) {
      this.boostTime -= dt
      if (this.boostTime <= 0) useGame.setState({ boosting: false })
    }

    if (debug.auto) this.autopilot()

    const laneX = this.lane * LANE
    this.x += (laneX - this.x) * (1 - Math.exp(-dt * 13))
    if (this.onRamp()) {
      const ramp = (this.d - (ROAD_END - RAMP_LENGTH)) / RAMP_LENGTH
      this.y = Math.max(this.y, ramp * RAMP_HEIGHT)
      this.vy = 0
    } else if (this.y > 0 || this.vy > 0) {
      this.vy -= 27 * dt
      this.y += this.vy * dt
      if (this.y <= 0) {
        this.y = 0
        this.vy = 0
        this.sparks.emit({ x: this.x, y: 0.2, z: -this.d + 1, color: '#d9d4cc', count: 5, speed: 3, size: 0.16, life: 0.3 })
      }
    }

    const month = this.monthAt(this.d)
    const state = useGame.getState()
    if (month !== state.month) {
      useGame.setState({ month })
      audio.intensity = month
      audio.setMuffled(month === 6 ? 0.42 : 0)
      this.haptic('medium')
    }
    if (month === 9) {
      const share = THREE.MathUtils.clamp((this.d - monthStart(9)) / MONTH_LENGTH, 0, 1)
      useGame.setState({ saved: Math.round(year.saved * share) })
    } else if (month > 9 && state.saved !== year.saved) {
      useGame.setState({ saved: year.saved })
    }
    if (month === 10 && this.time > this.fireworkClock) {
      this.fireworkClock = this.time + 0.9 + Math.random() * 0.7
      this.firework(-this.d - 70 - Math.random() * 60)
    }

    this.chapters.forEach((chapter) => {
      if (!chapter.fired && this.d >= chapter.d) {
        chapter.fired = true
        this.calloutClock = 2.6
        useGame.setState({ callout: { id: ++this.idCounter, kicker: chapter.kicker, title: chapter.title, line: chapter.line, color: chapter.color } })
      }
    })
    if (!this.pickedUp && this.d >= AANYA_D) this.pickUpPlusOne()

    if (this.calloutClock > 0) {
      this.calloutClock -= dt
      if (this.calloutClock <= 0) useGame.setState({ callout: null })
    }
    if (this.toastClock > 0) {
      this.toastClock -= dt
      if (this.toastClock <= 0) useGame.setState({ toast: null })
    }
    if (this.postcardClock > 0) {
      this.postcardClock -= dt
      if (this.postcardClock <= 0) useGame.setState({ postcard: null })
    }

    this.collideObstacles()
    if (this.d >= ROAD_END) this.beginFinale()
  }

  private autopilot() {
    const spots = this.level.tickets
    let wanted = this.lane
    for (let index = 0; index < spots.length; index++) {
      if (this.ticketState[index] === 0 && spots[index].d > this.d + 1) {
        if (spots[index].d - this.d < 34) wanted = spots[index].lane
        if (spots[index].lift > 0 && spots[index].lane === this.lane && spots[index].d - this.d < this.speed * 0.34) this.jump()
        break
      }
    }
    const blocked = (lane: number) => this.obstacles.some((o) => !o.hit && o.lane === lane && o.d > this.d && o.d - this.d < 11 && !(o.kind === 'couch' && this.y > 0.8))
    if (blocked(wanted)) wanted = [0, -1, 1].find((lane) => !blocked(lane)) ?? wanted
    if (wanted !== this.lane) this.lane = wanted
  }

  private pickUpPlusOne() {
    this.pickedUp = true
    this.aanya.show(false)
    this.auto.passenger.visible = true
    this.sparks.emit({ x: this.x, y: 1.9, z: -this.d, color: '#ff8fda', count: 22, speed: 8, up: 3, size: 0.26, life: 0.7 })
    this.toast(`${year.plusOne} hopped in!`)
    audio.horn()
    this.haptic('success')
  }

  private firework(z: number) {
    const colors = ['#f26d6d', '#f7c04a', '#f28cc4', '#8f83f0', '#5ccdb6', '#fff4dc']
    const color = colors[Math.floor(Math.random() * colors.length)]
    const x = (Math.random() - 0.5) * 52
    const y = 28 + Math.random() * 24
    this.sparks.emit({ x, y, z, color, count: 46, speed: 17, size: 0.5, life: 1.25, gravity: 5, drag: 1.6 })
    audio.boom(Math.min(Math.abs(z + this.d) / 180, 1))
  }

  private collideObstacles() {
    const halfWidth = 1.55
    this.obstacles.forEach((obstacle) => {
      if (obstacle.hit) return
      const dz = obstacle.d - this.d
      if (dz > 1.6 || dz < -1.45) return
      if (Math.abs(obstacle.lane * LANE - this.x) > halfWidth) return
      if (this.y > CLEARANCE[obstacle.kind]) return
      obstacle.hit = true
      obstacle.fly = 0.0001
      obstacle.velocity.set((obstacle.lane * LANE - this.x >= 0 ? 1 : -1) * (5 + Math.random() * 7), 10 + Math.random() * 5, -this.speed * 0.9)
      obstacle.spin.set(4 + Math.random() * 4, 3 + Math.random() * 4, 5 + Math.random() * 3)
      this.slow = 0.5
      this.shake = 1
      const state = useGame.getState()
      useGame.setState({ combo: 0, hits: state.hits + 1, boosting: false })
      this.boostTime = 0
      const quips = QUIPS[obstacle.kind]
      this.toast(quips[state.hits % quips.length])
      this.sparks.emit({ x: obstacle.position.x, y: 0.9, z: obstacle.position.z, color: '#d9d4cc', count: 14, speed: 7, up: 3, size: 0.26, life: 0.5 })
      audio.hit()
      this.haptic('heavy')
    })
  }

  private collect(index: number, spot: TicketSpot, position: THREE.Vector3) {
    this.ticketState[index] = 0.0001
    this.ticketOrigin.set([position.x, position.y, position.z], index * 3)
    this.memoryLane.visit(index)
    const seen = (this.visits.get(spot.memory) ?? 0) + 1
    this.visits.set(spot.memory, seen)
    this.postcardClock = 1.8
    const note = spot.vertical === 'Movies' ? 'You watched this' : seen === 1 ? 'You were here' : `Visit ${seen}`
    useGame.setState({ postcard: { id: ++this.idCounter, memory: spot.memory, note } })
    const state = useGame.getState()
    const combo = state.combo + 1
    useGame.setState({ caught: state.caught + 1, combo, bestCombo: Math.max(state.bestCombo, combo) })
    this.sparks.emit({ x: position.x, y: position.y, z: position.z, color: spot.color, count: 8, speed: 6, up: 1.5, size: 0.17, life: 0.42 })
    if (spot.month === 2) {
      this.powder.emit({ x: position.x, y: position.y, z: position.z, color: spot.color, count: 6, speed: 4, up: 2, size: 1.7, life: 0.8, gravity: 1.4, spread: 1.2 })
    }
    audio.pickup(Math.min(combo - 1, 10))
    this.haptic('light')
    if (combo % 10 === 0) {
      this.boostTime = 3.2
      useGame.setState({ boosting: true })
      this.toast(`${combo} in a row. Turbo!`)
      audio.boost()
    }
  }

  private updateTickets(dt: number) {
    const phase = useGame.getState().phase
    const finale = phase === 'finale' || phase === 'result'
    this.level.tickets.forEach((spot, index) => {
      const state = this.ticketState[index]
      const px = spot.lane * LANE
      const py = 1.5 + spot.lift + Math.sin(this.time * 2.6 + index) * 0.12
      const pz = -spot.d
      if (state === 0) {
        const dz = spot.d - this.d
        if (phase === 'play' && dz < 1.7 && dz > -1.2 && Math.abs(px - this.x) < 1.42 && Math.abs(py - (this.y + 1.55)) < 1.42) {
          v.set(px, py, pz)
          this.collect(index, spot, v)
        }
        if (dz < -16 || dz > 330 || finale) {
          this.tickets.setMatrixAt(index, hidden)
          this.shadows.setMatrixAt(index, hidden)
          return
        }
        dummy.position.set(px, 0.03, pz)
        dummy.rotation.set(0, 0, 0)
        dummy.scale.setScalar(1)
        dummy.updateMatrix()
        this.shadows.setMatrixAt(index, dummy.matrix)
        dummy.position.set(px, py, pz)
        dummy.rotation.set(0.14, this.time * 1.7 + index * 0.6, 0)
        dummy.scale.setScalar(1.36)
        dummy.updateMatrix()
        this.tickets.setMatrixAt(index, dummy.matrix)
        return
      }
      this.shadows.setMatrixAt(index, hidden)
      if (state < 0 || finale) {
        this.tickets.setMatrixAt(index, hidden)
        return
      }
      this.ticketState[index] = state + dt
      const fly = Math.min((state + dt) / 0.24, 1)
      if (fly >= 1) {
        this.tickets.setMatrixAt(index, hidden)
        return
      }
      v.set(this.ticketOrigin[index * 3], this.ticketOrigin[index * 3 + 1], this.ticketOrigin[index * 3 + 2])
      dummy.position.copy(v).lerp(this.auto.root.position, fly)
      dummy.position.y += Math.sin(fly * Math.PI) * 1.1 + (1 - fly) * 0.3
      dummy.rotation.set(0, fly * 1.2, 0)
      dummy.scale.setScalar(1 - fly * 0.86)
      dummy.updateMatrix()
      this.tickets.setMatrixAt(index, dummy.matrix)
    })
    this.tickets.instanceMatrix.needsUpdate = true
    this.shadows.instanceMatrix.needsUpdate = true
    this.memoryLane.update(dt)
  }

  private updateObstacles(dt: number) {
    this.obstacles.forEach((obstacle) => {
      if (!obstacle.hit || obstacle.fly > 1.3) return
      obstacle.fly += dt
      obstacle.velocity.y -= 24 * dt
      obstacle.position.addScaledVector(obstacle.velocity, dt)
      this.placeObstacle(obstacle)
    })
    this.pendingObstacles.forEach((kind) => this.obstacleMeshes.get(kind)!.forEach((mesh) => (mesh.instanceMatrix.needsUpdate = true)))
    this.pendingObstacles.clear()
  }

  private updateWorld(dt: number) {
    const position = THREE.MathUtils.clamp((this.d - ROAD_START) / MONTH_LENGTH, 0, 11.999)
    this.theme.set(position)
    const fog = this.scene.fog as THREE.Fog
    fog.color.copy(this.theme.fog)
    this.hemisphere.color.copy(this.theme.mid).lerp(WHITE, 0.72)
    this.hemisphere.groundColor.copy(this.theme.low).lerp(this.theme.building, 0.5)
    this.hemisphere.intensity = 1.72 * this.theme.light
    this.key.color.copy(this.theme.sun).lerp(WHITE, 0.4)
    this.key.intensity = 1.45 * this.theme.light
    this.key.position.set(this.x + 5, 16, -this.d + 10)
    this.key.target.position.set(this.x, 0, -this.d)
    this.key.target.updateMatrixWorld()

    const phase = useGame.getState().phase
    if (phase !== 'intro' && phase !== 'finale' && phase !== 'result') {
      bend.value.set(Math.sin(this.d * 0.0031) * 0.0024 + Math.sin(this.d * 0.0087) * 0.0008, 0.00165 + Math.sin(this.d * 0.0047 + 1) * 0.00062)
    }

    this.sunAmount += ((phase === 'finale' || phase === 'result' ? 0 : 1) - this.sunAmount) * Math.min(dt * 2.5, 1)
    this.sky.update(this.theme, this.camera.position, this.sunAmount)
    this.road.update(this.theme, this.d)
    this.skyline.update(this.theme, this.d)
    this.street.update(this.d)
    v.set(this.x, 0, -this.d)
    this.rain.update(this.theme.rain, this.time, v)

    this.pieces.forEach((piece) => {
      const near = this.d > piece.from - 345 && this.d < piece.to + 34
      piece.group.visible = near
      if (near) piece.tick?.(this.time, this.d, dt)
    })

    const fov = this.camera.fov
    const drawing = this.scene.userData.drawingHeight as number | undefined
    if (drawing) [this.sparks, this.powder].forEach((particles) => particles.setViewport(drawing, fov))
    this.sparks.update(dt)
    this.powder.update(dt)
  }

  private updateAutoModel(dt: number) {
    const { root, tilt, wheels } = this.auto
    root.position.set(this.x, this.y, -this.d)
    const phase = useGame.getState().phase
    const moving = phase === 'play'
    this.wheelAngle -= (moving ? this.speed * this.slow : 0) * dt / 0.36
    wheels.forEach((wheel) => (wheel.rotation.x = this.wheelAngle))
    const lean = (this.lane * LANE - this.x) * 0.075
    tilt.rotation.z += (-lean * 1.2 - tilt.rotation.z) * Math.min(dt * 14, 1)
    tilt.rotation.y += (-lean * 1.45 - tilt.rotation.y) * Math.min(dt * 14, 1)
    const rampPitch = moving && this.onRamp() ? Math.atan2(RAMP_HEIGHT, RAMP_LENGTH) : phase === 'finale' ? 0.2 : 0
    tilt.rotation.x += ((this.vy * 0.018 + rampPitch) - tilt.rotation.x) * Math.min(dt * 10, 1)
    tilt.position.y = moving && this.y === 0 ? Math.sin(this.time * 24) * 0.012 + Math.sin(this.time * 7) * 0.016 : 0
  }

  private updateChaseCamera(dt: number) {
    const camera = this.camera
    const boost = this.boostTime > 0 ? 1 : 0
    v.set(this.x * 0.72, 5.15 + this.y * 0.55, -this.d + 9.3 + boost * 1.1)
    camera.position.lerp(v, 1 - Math.exp(-dt * 8.5))
    lookTarget.set(this.x * 0.86, 2.15 + this.y * 0.42, -this.d - 14)
    camera.lookAt(lookTarget)
    if (!this.reduceMotion) {
      camera.rotateZ((this.x - this.lane * LANE) * 0.018)
      if (this.shake > 0) {
        camera.position.x += (Math.random() - 0.5) * this.shake * 0.42
        camera.position.y += (Math.random() - 0.5) * this.shake * 0.34
      }
    }
    this.shake = Math.max(this.shake - dt * 3, 0)
    const fov = 63 + (this.speed - 23) * 0.3 + boost * 3
    camera.fov += (fov - camera.fov) * Math.min(dt * 4, 1)
    camera.updateProjectionMatrix()
  }

  private beginFinale() {
    if (useGame.getState().phase === 'finale' || useGame.getState().phase === 'result') return
    audio.stop()
    audio.fanfare()
    this.haptic('success')
    this.finaleClock = 0
    this.flyFrom.set(this.x, this.y, -this.d)
    const places = [...this.visits.entries()].sort((a, b) => b[1] - a[1]).map(([memory]) => memory)
    useGame.setState({ phase: 'finale', callout: null, toast: null, postcard: null, places, month: 11, saved: year.saved, boosting: false })
    this.boostTime = 0
    this.shake = 0
    this.buildMosaic(useGame.getState().caught)
  }

  /** The score, tiled out of the photos and posters of the plans they caught. */
  private buildMosaic(value: number) {
    const canvas = document.createElement('canvas')
    canvas.width = 420
    canvas.height = 260
    const context = canvas.getContext('2d', { willReadFrequently: true })!
    context.fillStyle = '#fff'
    context.font = '232px Anton'
    context.textAlign = 'center'
    context.textBaseline = 'middle'
    context.fillText(String(value), 210, 138)
    const data = context.getImageData(0, 0, 420, 260).data
    const aspect = PHOTO.height / PHOTO.width
    let spots: [number, number][] = []
    let pitch = 5
    for (; pitch < 40; pitch += 0.5) {
      spots = []
      for (let y = pitch * aspect * 0.5; y < 260; y += pitch * aspect) {
        for (let x = pitch * 0.5; x < 420; x += pitch) {
          if (data[(Math.floor(y) * 420 + Math.floor(x)) * 4 + 3] > 128) spots.push([x, y])
        }
      }
      if (spots.length <= MOSAIC_TILES) break
    }
    const scale = 0.078
    this.mosaicTile = pitch * scale * 0.93
    const caught = this.level.tickets.filter((_, index) => this.ticketState[index] > 0).map((ticket) => ticket.memory)
    const sources = caught.length ? caught : this.level.tickets.map((ticket) => ticket.memory)
    const cells = this.mosaic.geometry.attributes.aCell as THREE.InstancedBufferAttribute
    this.mosaicTargets = spots.map(([x, y], index) => {
      const [column, row] = atlas.cell(sources[index % sources.length])
      cells.setXY(index, column, row)
      return { x: this.anchor.x + (x - 210) * scale, y: this.anchor.y + (130 - y) * scale, delay: 0.25 + Math.random() * 0.9, tilt: (Math.random() - 0.5) * 1.6 }
    })
    cells.needsUpdate = true
    this.mosaic.count = this.mosaicTargets.length
  }

  private updateMosaic() {
    const clock = this.finaleClock
    this.mosaicTargets.forEach((tile, index) => {
      const p = THREE.MathUtils.clamp((clock - tile.delay) / 0.75, 0, 1)
      const ease = 1 - (1 - p) ** 3
      dummy.position.copy(this.flyFrom).lerp(v.set(tile.x, tile.y, this.anchor.z), ease)
      dummy.rotation.set(0, 0, tile.tilt * (1 - ease))
      dummy.scale.setScalar(this.mosaicTile * Math.max(ease, 0.001))
      dummy.updateMatrix()
      this.mosaic.setMatrixAt(index, dummy.matrix)
    })
    this.mosaic.instanceMatrix.needsUpdate = true
  }

  private updateFinale(dt: number, phase: 'finale' | 'result') {
    this.finaleClock += dt
    const clock = this.finaleClock
    const lift = THREE.MathUtils.smoothstep(clock, 0, 2.5)
    const hover = v.set(this.anchor.x, this.anchor.y - 16.5, this.anchor.z + 25)
    const arc = Math.sin(Math.min(clock / 2.5, 1) * Math.PI) * 5
    this.x = THREE.MathUtils.lerp(this.flyFrom.x, hover.x + Math.sin(clock * 0.8) * 0.5, lift)
    this.y = THREE.MathUtils.lerp(this.flyFrom.y, hover.y + Math.sin(clock * 1.4) * 0.28, lift) + arc
    this.d = -THREE.MathUtils.lerp(this.flyFrom.z, hover.z, lift)
    this.lane = 0
    this.updateMosaic()

    const settle = THREE.MathUtils.smoothstep(clock, 0, 2.8)
    bend.value.multiplyScalar(Math.exp(-dt * 2.4))
    const sway = Math.sin(clock * 0.28) * 4.6
    const cameraTarget = new THREE.Vector3(this.anchor.x + sway, this.anchor.y - 13.5, this.anchor.z + 56)
    const chase = new THREE.Vector3(this.x * 0.7, this.y + 4.3, -this.d + 8)
    this.camera.position.copy(chase).lerp(cameraTarget, settle)
    const lookChase = new THREE.Vector3(this.x, this.y + 1.6, -this.d - 10)
    const lookEnd = new THREE.Vector3(this.anchor.x, this.anchor.y - 12.5, this.anchor.z)
    this.camera.lookAt(lookChase.lerp(lookEnd, settle))
    this.camera.fov += (58 - this.camera.fov) * Math.min(dt * 2, 1)
    this.camera.updateProjectionMatrix()

    if (this.time > this.fireworkClock) {
      this.fireworkClock = this.time + 1 + Math.random() * 0.8
      this.firework(this.anchor.z - 22 - Math.random() * 48)
    }
    if (phase === 'finale' && clock > 5.3) {
      useGame.setState({ phase: 'result' })
      this.haptic('medium')
    }
  }

  dispose() {
    audio.stop()
  }
}
