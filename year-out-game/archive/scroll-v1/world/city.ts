import * as THREE from 'three'
import { curved } from './bend'
import { glowMaterial, Kit, shapes as G, unculled } from './kit'
import type { LiveTheme } from './themes'

const dummy = new THREE.Object3D()
const WHITE = new THREE.Color('#ffffff')

export class Sky {
  readonly mesh: THREE.Mesh
  private uniforms = {
    uTop: { value: new THREE.Color() },
    uMid: { value: new THREE.Color() },
    uLow: { value: new THREE.Color() },
    uSun: { value: new THREE.Color() },
    uSunAmount: { value: 1 },
    uPaper: { value: 0 },
  }

  constructor() {
    const material = new THREE.ShaderMaterial({
      side: THREE.BackSide,
      depthWrite: false,
      fog: false,
      uniforms: this.uniforms,
      vertexShader: `
        varying vec3 vDir;
        void main() {
          vDir = normalize(position);
          gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
        }`,
      fragmentShader: `
        uniform vec3 uTop, uMid, uLow, uSun;
        uniform float uSunAmount, uPaper;
        varying vec3 vDir;
        float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
        void main() {
          vec3 d = normalize(vDir);
          float h = d.y;
          vec3 color = mix(uLow, uMid, smoothstep(-0.1, 0.17, h));
          color = mix(color, uTop, smoothstep(0.1, 0.58, h));
          float sun = max(dot(d, normalize(vec3(0.0, 0.16, -1.0))), 0.0);
          color = mix(color, uSun, uSunAmount * smoothstep(0.99935, 0.9996, sun));
          vec3 cell = floor(d * 170.0);
          float star = step(0.9985, hash(cell));
          float night = 1.0 - clamp(dot(uTop, vec3(0.5)) * 12.0, 0.0, 1.0);
          color = mix(color, vec3(0.86), star * smoothstep(0.1, 0.34, h) * night * 0.7);
          color = mix(color, vec3(0.86, 0.83, 0.76), uPaper);
          gl_FragColor = vec4(color, 1.0);
          #include <colorspace_fragment>
        }`,
    })
    this.mesh = unculled(new THREE.Mesh(new THREE.SphereGeometry(1000, 32, 20), material))
    this.mesh.renderOrder = -10
  }

  update(theme: LiveTheme, center: THREE.Vector3, sunAmount = 1, paper = 0) {
    this.uniforms.uSunAmount.value = sunAmount
    this.uniforms.uPaper.value = paper
    this.uniforms.uTop.value.copy(theme.top)
    this.uniforms.uMid.value.copy(theme.mid)
    this.uniforms.uLow.value.copy(theme.low)
    this.uniforms.uSun.value.copy(theme.sun)
    this.mesh.position.copy(center)
  }
}

export class Road {
  readonly mesh: THREE.Mesh
  private uniforms = {
    uWet: { value: 0 },
  }

  constructor() {
    const material = curved(new THREE.MeshStandardMaterial({ color: '#ffffff', roughness: 0.9, metalness: 0 }), {
      key: 'road',
      uniforms: this.uniforms,
      vertHead: 'varying vec3 vWorld;',
      vertBody: 'vWorld = (modelMatrix * vec4(transformed, 1.0)).xyz;',
      fragHead: 'uniform float uWet; varying vec3 vWorld;',
      fragBody: `
        float ax = abs(vWorld.x);
        float onRoad = 1.0 - smoothstep(4.56, 4.6, ax);
        vec3 asphalt = vec3(0.075, 0.08, 0.1);
        vec2 tile = abs(fract(vWorld.xz / 2.6) - 0.5);
        vec3 walk = mix(vec3(0.42, 0.41, 0.42), vec3(0.34, 0.33, 0.35), smoothstep(0.47, 0.49, max(tile.x, tile.y)));
        diffuseColor.rgb = mix(walk, asphalt, onRoad);
        float kerb = smoothstep(4.6, 4.63, ax) * (1.0 - smoothstep(4.98, 5.01, ax));
        diffuseColor.rgb = mix(diffuseColor.rgb, vec3(0.78, 0.77, 0.75), kerb);
        float dash = step(0.56, fract(vWorld.z / 7.0));
        float laneLine = (1.0 - smoothstep(0.05, 0.07, abs(ax - 1.3))) * dash * onRoad;
        float edge = (1.0 - smoothstep(0.05, 0.07, abs(ax - 4.28))) * onRoad;
        diffuseColor.rgb = mix(diffuseColor.rgb, vec3(0.86, 0.85, 0.82), max(laneLine, edge));
        roughnessFactor = mix(0.92, 0.52, uWet * onRoad);`,
    })
    const geometry = new THREE.PlaneGeometry(130, 860, 16, 300)
    geometry.rotateX(-Math.PI / 2)
    this.mesh = unculled(new THREE.Mesh(geometry, material))
  }

  update(theme: LiveTheme, d: number) {
    this.uniforms.uWet.value = theme.wet
    this.mesh.position.z = -d - 280
  }
}

function wrap(value: number, from: number, span: number) {
  if (value >= from && value < from + span) return value
  return from + (((value - from) % span) + span) % span
}

function hash(value: number) {
  const x = Math.sin(value * 127.1) * 43758.5453
  return x - Math.floor(x)
}

export class Skyline {
  readonly group = new THREE.Group()
  private readonly count = 250
  private readonly span = 720
  private blocks: THREE.InstancedMesh
  private roofs: THREE.InstancedMesh
  private spots: number[] = []
  private material: THREE.MeshStandardMaterial
  private roofMaterial: THREE.MeshBasicMaterial
  private uniforms = {
    uWindowA: { value: new THREE.Color() },
    uWindowB: { value: new THREE.Color() },
    uDark: { value: 0.5 },
  }

  constructor() {
    this.material = curved(new THREE.MeshStandardMaterial({ roughness: 0.86, metalness: 0 }), {
      key: 'building',
      uniforms: this.uniforms,
      vertHead: 'varying vec3 vP; varying vec3 vN; varying float vSeed;',
      vertBody: `
        vec3 sizes = vec3(length(instanceMatrix[0].xyz), length(instanceMatrix[1].xyz), length(instanceMatrix[2].xyz));
        vP = position * sizes + sizes * 0.5;
        vN = normal;
        vSeed = sizes.x * 3.7 + sizes.y * 1.3 + sizes.z * 0.9;`,
      fragHead: 'uniform vec3 uWindowA, uWindowB; uniform float uDark; varying vec3 vP; varying vec3 vN; varying float vSeed;',
      fragBody: `
        if (abs(vN.y) < 0.5) {
          vec2 p = abs(vN.x) > 0.5 ? vP.zy : vP.xy;
          vec2 g = p / vec2(1.75, 2.35);
          vec2 cell = floor(g);
          vec2 f = fract(g);
          float pane = smoothstep(0.16, 0.19, f.x) * smoothstep(0.84, 0.81, f.x) * smoothstep(0.24, 0.27, f.y) * smoothstep(0.76, 0.73, f.y);
          // Far-away windows settle into an even tone instead of shimmering.
          float detail = 1.0 - smoothstep(0.22, 0.55, max(fwidth(g.x), fwidth(g.y)));
          pane = mix(0.26, pane, detail);
          float h = fract(sin(dot(cell + vSeed, vec2(12.9898, 78.233))) * 43758.5453);
          float lit = step(uDark, h) * detail;
          float shade = 0.84 + 0.24 * fract(vSeed * 0.71);
          diffuseColor.rgb *= shade;
          vec3 glass = mix(diffuseColor.rgb * 0.34, uWindowB * 0.34, 0.45);
          diffuseColor.rgb = mix(diffuseColor.rgb, glass, pane);
          totalEmissiveRadiance += pane * lit * uWindowA * 0.5;
          roughnessFactor = mix(roughnessFactor, 0.6, pane);
        }`,
    })
    this.blocks = unculled(new THREE.InstancedMesh(new THREE.BoxGeometry(1, 1, 1), this.material, this.count))
    this.roofMaterial = curved(new THREE.MeshBasicMaterial({ toneMapped: false }), { key: 'roof' })
    this.roofs = unculled(new THREE.InstancedMesh(new THREE.BoxGeometry(1, 1, 1), this.roofMaterial, this.count))
    this.group.add(this.blocks, this.roofs)
    this.reset()
  }

  private place(index: number, d: number, round: number) {
    const seed = index + round * 37
    const side = index % 2 ? 1 : -1
    const row = index % 4 < 2 ? 0 : 1
    const width = 7.5 + hash(seed) * 8
    const depth = 8 + hash(seed + 1) * 7
    const height = (row ? 28 : 11) + hash(seed + 2) * (row ? 62 : 28)
    const x = side * (13.5 + width / 2 + row * 15 + hash(seed + 3) * 3.5)
    dummy.rotation.set(0, 0, 0)
    dummy.position.set(x, height / 2, -d)
    dummy.scale.set(width, height, depth)
    dummy.updateMatrix()
    this.blocks.setMatrixAt(index, dummy.matrix)
    const hasRoof = hash(seed + 4) > 0.35
    dummy.position.set(x, height + 0.2, -d)
    dummy.scale.set(hasRoof ? width + 0.25 : 0, 0.34, hasRoof ? depth + 0.25 : 0)
    dummy.updateMatrix()
    this.roofs.setMatrixAt(index, dummy.matrix)
  }

  reset() {
    this.spots = Array.from({ length: this.count }, (_, index) => -40 + (index / this.count) * this.span)
    this.spots.forEach((d, index) => this.place(index, d, Math.floor(d / this.span)))
    this.blocks.instanceMatrix.needsUpdate = true
    this.roofs.instanceMatrix.needsUpdate = true
  }

  update(theme: LiveTheme, d: number) {
    this.material.color.copy(theme.building)
    this.uniforms.uWindowA.value.copy(theme.windowA)
    this.uniforms.uWindowB.value.copy(theme.windowB)
    this.uniforms.uDark.value = theme.dark
    this.roofMaterial.color.copy(theme.building).lerp(WHITE, 0.3)
    let moved = false
    for (let index = 0; index < this.count; index++) {
      // Scrolling runs both ways, so blocks wrap around the camera in either direction.
      const wrapped = wrap(this.spots[index], d - 42, this.span)
      if (wrapped !== this.spots[index]) {
        this.spots[index] = wrapped
        this.place(index, wrapped, Math.floor(wrapped / this.span))
        moved = true
      }
    }
    if (moved) {
      this.blocks.instanceMatrix.needsUpdate = true
      this.roofs.instanceMatrix.needsUpdate = true
    }
  }
}

/** Lamps and trees that loop past the road. */
export class Street {
  readonly group = new THREE.Group()
  private readonly span = 420
  private lamps: THREE.InstancedMesh[]
  private trees: THREE.InstancedMesh[]
  private lampSpots: number[] = []
  private treeSpots: number[] = []

  constructor() {
    const lamp = new Kit()
    lamp.add(G.cylinder(0.07, 0.11, 7.2, 8), '#20212a', { p: [0, 3.6, 0] })
    lamp.add(G.box(1.9, 0.08, 0.09, 0.03), '#20212a', { p: [-0.92, 7.16, 0] })
    lamp.add(G.box(0.72, 0.09, 0.26, 0.04), '#fff1cf', { p: [-1.62, 7.08, 0] }, 7)
    this.lamps = lamp.instanced(46)

    const tree = new Kit()
    tree.add(G.cylinder(0.14, 0.24, 2.6, 8), '#3a2730', { p: [0, 1.3, 0] })
    tree.add(G.sphere(1.25, 10, 8), '#1f6f58', { p: [0, 3.2, 0] })
    tree.add(G.sphere(0.92, 10, 8), '#2b8f6d', { p: [0.68, 2.85, 0.3] })
    tree.add(G.sphere(0.84, 10, 8), '#176050', { p: [-0.68, 3.0, -0.24] })
    this.trees = tree.instanced(50)
    this.group.add(...this.lamps, ...this.trees)

    this.reset()
  }

  private placeLamp(index: number) {
    const side = index % 2 ? 1 : -1
    dummy.position.set(side * 5.9, 0, -this.lampSpots[index])
    dummy.rotation.set(0, side > 0 ? 0 : Math.PI, 0)
    // Low enough to pass under the hoardings.
    dummy.scale.setScalar(0.72)
    dummy.updateMatrix()
    this.lamps.forEach((mesh) => mesh.setMatrixAt(index, dummy.matrix))
  }

  private placeTree(index: number) {
    const side = index % 2 ? 1 : -1
    const scale = 0.86 + hash(index + 9) * 0.5
    dummy.position.set(side * (15.4 + hash(index) * 2.4), 0, -this.treeSpots[index])
    dummy.rotation.set(0, hash(index + 3) * 6, 0)
    dummy.scale.setScalar(scale)
    dummy.updateMatrix()
    this.trees.forEach((mesh) => mesh.setMatrixAt(index, dummy.matrix))
  }

  reset() {
    this.lampSpots = Array.from({ length: 46 }, (_, index) => -24 + Math.floor(index / 2) * (this.span / 23) + (index % 2) * 9)
    this.treeSpots = Array.from({ length: 50 }, (_, index) => -20 + index * (this.span / 50) + hash(index + 5) * 4)
    this.lampSpots.forEach((_, index) => this.placeLamp(index))
    this.treeSpots.forEach((_, index) => this.placeTree(index))
    ;[...this.lamps, ...this.trees].forEach((mesh) => (mesh.instanceMatrix.needsUpdate = true))
  }

  update(d: number) {
    let lamps = false
    let trees = false
    this.lampSpots.forEach((spot, index) => {
      const wrapped = wrap(spot, d - 26, this.span)
      if (wrapped !== spot) {
        this.lampSpots[index] = wrapped
        this.placeLamp(index)
        lamps = true
      }
    })
    this.treeSpots.forEach((spot, index) => {
      const wrapped = wrap(spot, d - 26, this.span)
      if (wrapped !== spot) {
        this.treeSpots[index] = wrapped
        this.placeTree(index)
        trees = true
      }
    })
    if (lamps) this.lamps.forEach((mesh) => (mesh.instanceMatrix.needsUpdate = true))
    if (trees) this.trees.forEach((mesh) => (mesh.instanceMatrix.needsUpdate = true))
  }
}

export { glowMaterial }
