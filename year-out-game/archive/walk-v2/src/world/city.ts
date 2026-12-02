import * as THREE from 'three'
import { gateS, setSide } from './camera'
import { Kit, shapes as G } from './kit'
import { D } from './palette'
import type { Route } from './route'

/** How far the city has risen along the road. Everything past this point waits under the ground. */
export const rise = { front: { value: -40 } }
const SPAN = 12

export const ROAD = { half: 2.25, walk: 3.6 }

const dummy = new THREE.Object3D()
const v = new THREE.Vector3()

// The cinema, the stage and the wheel need open ground around them.
const OPEN_GROUND = [3, 4, 8].map((page) => ({ s: gateS(page) - 5.5, side: setSide(page) }))
const isOpenGround = (s: number, side: number, lateral: number) =>
  lateral < 21 && OPEN_GROUND.some((spot) => spot.side === side && Math.abs(s - spot.s) < 7.5)
// No lamp post stands directly in front of a set.
const SET_FRONTS = [2, 3, 4, 5, 6, 7, 8, 9].map((page) => ({ s: gateS(page) - 5.5, side: setSide(page) }))
const blocksSet = (s: number, side: number) => SET_FRONTS.some((spot) => spot.side === side && Math.abs(s - spot.s) < 3.6)

let seed = 7
const random = () => {
  seed = (seed * 16807) % 2147483647
  return (seed - 1) / 2147483646
}

const HEAD = `
  attribute float aS;
  uniform float uFront;
  float riseEase(float t) { float u = t - 1.0; return 1.0 + 2.4 * u * u * u + 1.4 * u * u; }
`

const FOG = `
  float fogAmount = smoothstep(46.0, 215.0, vDepth);
  color = mix(color, uFogColor, fogAmount);`

export class Ground {
  readonly mesh: THREE.Mesh
  private readonly uniforms = {
    uBase: { value: new THREE.Color(D.ground) },
    uGlow: { value: new THREE.Color(D.deep) },
    uCenter: { value: new THREE.Vector3() },
    uFogColor: { value: new THREE.Color(D.ground) },
  }

  constructor() {
    const material = new THREE.ShaderMaterial({
      uniforms: this.uniforms,
      depthWrite: false,
      vertexShader: `
        varying vec3 vWorld;
        varying float vDepth;
        void main() {
          vec4 w = modelMatrix * vec4(position, 1.0);
          vWorld = w.xyz;
          vec4 mv = viewMatrix * w;
          vDepth = -mv.z;
          gl_Position = projectionMatrix * mv;
        }`,
      fragmentShader: `
        uniform vec3 uBase, uGlow, uCenter, uFogColor;
        varying vec3 vWorld;
        varying float vDepth;
        void main() {
          float d = distance(vWorld.xz, uCenter.xz);
          vec3 color = mix(uBase, uGlow, exp(-d * d / 150.0) * 0.72);
          ${FOG}
          gl_FragColor = vec4(color, 1.0);
          #include <colorspace_fragment>
        }`,
    })
    this.mesh = new THREE.Mesh(new THREE.PlaneGeometry(1400, 1400), material)
    this.mesh.rotation.x = -Math.PI / 2
    this.mesh.position.y = -0.02
    this.mesh.frustumCulled = false
    this.mesh.renderOrder = -6
  }

  update(center: THREE.Vector3) {
    this.uniforms.uCenter.value.copy(center)
  }
}

export class Road {
  readonly mesh: THREE.Mesh
  private readonly uniforms = {
    uDrawn: { value: 0 },
    uRoad: { value: new THREE.Color(D.surface) },
    uWalk: { value: new THREE.Color(D.raised) },
    uPaint: { value: new THREE.Color(D.faint) },
    uEdge: { value: new THREE.Color(D.purple) },
    uFogColor: { value: new THREE.Color(D.ground) },
  }

  constructor(route: Route) {
    const step = 0.5
    const count = Math.ceil((route.length + 12) / step)
    const positions = new Float32Array((count + 1) * 6)
    const data = new Float32Array((count + 1) * 4)
    const indices: number[] = []
    for (let i = 0; i <= count; i++) {
      const s = -6 + i * step
      route.at(s, -ROAD.walk, 0.002, v)
      positions.set([v.x, v.y, v.z], i * 6)
      route.at(s, ROAD.walk, 0.002, v)
      positions.set([v.x, v.y, v.z], i * 6 + 3)
      data.set([-ROAD.walk, s, ROAD.walk, s], i * 4)
      if (i < count) {
        const a = i * 2
        indices.push(a, a + 2, a + 1, a + 1, a + 2, a + 3)
      }
    }
    const geometry = new THREE.BufferGeometry()
    geometry.setAttribute('position', new THREE.BufferAttribute(positions, 3))
    geometry.setAttribute('aRoad', new THREE.BufferAttribute(data, 2))
    geometry.setIndex(indices)
    const half = ROAD.half.toFixed(2)
    const material = new THREE.ShaderMaterial({
      uniforms: this.uniforms,
      side: THREE.DoubleSide,
      depthWrite: false,
      vertexShader: `
        attribute vec2 aRoad;
        varying vec2 vRoad;
        varying float vDepth;
        void main() {
          vRoad = aRoad;
          vec4 mv = modelViewMatrix * vec4(position, 1.0);
          vDepth = -mv.z;
          gl_Position = projectionMatrix * mv;
        }`,
      fragmentShader: `
        uniform float uDrawn;
        uniform vec3 uRoad, uWalk, uPaint, uEdge, uFogColor;
        varying vec2 vRoad;
        varying float vDepth;
        void main() {
          float edge = uDrawn - vRoad.y;
          if (edge < 0.0) discard;
          float lat = abs(vRoad.x);
          float aa = max(fwidth(vRoad.x), 0.002) * 1.2;
          vec3 color = mix(uRoad, uWalk, smoothstep(${half} - aa, ${half} + aa, lat));
          float dash = smoothstep(0.5 - fwidth(vRoad.y), 0.5, fract(vRoad.y / 1.8));
          float centre = (1.0 - smoothstep(0.032, 0.032 + aa, lat)) * dash;
          float line = 1.0 - smoothstep(0.03, 0.03 + aa, abs(lat - ${(ROAD.half - 0.14).toFixed(2)}));
          color = mix(color, uPaint, max(centre, line));
          color = mix(uEdge, color, smoothstep(0.0, 1.1, edge));
          ${FOG}
          gl_FragColor = vec4(color, 1.0);
          #include <colorspace_fragment>
        }`,
    })
    this.mesh = new THREE.Mesh(geometry, material)
    this.mesh.frustumCulled = false
    this.mesh.renderOrder = -5
  }

  update(drawn: number) {
    this.uniforms.uDrawn.value = drawn
  }
}

export class Skyline {
  readonly mesh: THREE.InstancedMesh

  constructor(route: Route) {
    const spots: { s: number; side: number; lateral: number; w: number; h: number; d: number }[] = []
    for (const side of [-1, 1]) {
      // Rows beside the road, then wide blocks that only show when the camera lifts off.
      const rows: [number, number, number, number, number][] = [
        [10.5, 3.2, 5, 3.2, 7],
        [17.5, 5, 7, 6, 13],
        [26, 6, 9, 8, 21],
        [38, 8, 12, 7, 19],
        [54, 9, 14, 6, 17],
        [74, 11, 16, 5, 15],
      ]
      for (const [lateral, wMin, wMax, hMin, hMax] of rows) {
        for (let s = -14 + random() * 4; s < route.length + 18; ) {
          const w = wMin + random() * (wMax - wMin)
          const h = hMin + random() ** 1.6 * (hMax - hMin)
          const d = wMin + random() * (wMax - wMin) * 0.8
          const spot = { s: s + w / 2, side, lateral: lateral + d / 2 + random() * 1.4, w, h, d }
          if (!isOpenGround(spot.s, side, spot.lateral)) spots.push(spot)
          s += w + 0.5 + random() * 1.1
        }
      }
    }
    const geometry = new THREE.BoxGeometry(1, 1.3, 1)
    geometry.translate(0, 0.35, 0)
    const material = new THREE.MeshStandardMaterial({ roughness: 0.9, metalness: 0 })
    material.onBeforeCompile = (shader) => {
      shader.uniforms.uFront = rise.front
      shader.uniforms.uWindowLit = { value: new THREE.Color(D.lilac) }
      shader.uniforms.uWindowDim = { value: new THREE.Color(D.ground) }
      shader.uniforms.uRoof = { value: new THREE.Color(D.line) }
      shader.vertexShader = `${HEAD}\nvarying vec3 vP; varying vec3 vN; varying float vSeed;\n${shader.vertexShader}`.replace(
        '#include <begin_vertex>',
        `#include <begin_vertex>
        vec3 sizes = vec3(length(instanceMatrix[0].xyz), length(instanceMatrix[1].xyz), length(instanceMatrix[2].xyz));
        vP = (position + vec3(0.5, 0.0, 0.5)) * sizes;
        vN = normal;
        vSeed = sizes.x * 3.7 + sizes.y * 1.3 + sizes.z * 0.9;
        transformed.y += riseEase(clamp((uFront - aS) / ${SPAN.toFixed(1)}, 0.0, 1.0)) - 1.0;
        transformed.y = max(transformed.y, 0.0);`,
      )
      shader.fragmentShader = `uniform vec3 uWindowLit, uWindowDim, uRoof; varying vec3 vP; varying vec3 vN; varying float vSeed;\n${shader.fragmentShader}`.replace(
        '#include <emissivemap_fragment>',
        `#include <emissivemap_fragment>
        if (vN.y > 0.5) {
          diffuseColor.rgb = uRoof;
        } else if (abs(vN.y) < 0.5) {
          vec2 p = abs(vN.x) > 0.5 ? vP.zy : vP.xy;
          vec2 g = p / vec2(0.74, 1.02);
          vec2 cell = floor(g);
          vec2 f = fract(g);
          float w = max(fwidth(g.x), fwidth(g.y));
          float detail = 1.0 - smoothstep(0.26, 0.6, w);
          float aa = max(w, 0.01);
          float pane = smoothstep(0.18 - aa, 0.18 + aa, f.x) * smoothstep(0.82 + aa, 0.82 - aa, f.x) * smoothstep(0.24 - aa, 0.24 + aa, f.y) * smoothstep(0.76 + aa, 0.76 - aa, f.y);
          pane = mix(0.2, pane, detail);
          float h = fract(sin(dot(cell + vSeed, vec2(12.9898, 78.233))) * 43758.5453);
          diffuseColor.rgb = mix(diffuseColor.rgb, uWindowDim, pane);
          float lit = step(0.94, h) * detail;
          totalEmissiveRadiance += pane * lit * uWindowLit * (0.16 + 0.24 * fract(h * 13.0));
        }`,
      )
    }
    material.customProgramCacheKey = () => 'skyline'
    this.mesh = new THREE.InstancedMesh(geometry, material, spots.length)
    this.mesh.frustumCulled = false
    const tint = new THREE.Color()
    const positions = new Float32Array(spots.length)
    const colors = [D.surface, D.raised, D.line]
    spots.forEach((spot, index) => {
      route.at(spot.s, spot.side * spot.lateral, 0, v)
      dummy.position.copy(v)
      dummy.rotation.set(0, route.yaw(spot.s), 0)
      dummy.scale.set(spot.w, spot.h, spot.d)
      dummy.updateMatrix()
      this.mesh.setMatrixAt(index, dummy.matrix)
      this.mesh.setColorAt(index, tint.set(colors[index % 3]))
      positions[index] = spot.s + Math.abs(spot.lateral) * 0.12
    })
    geometry.setAttribute('aS', new THREE.InstancedBufferAttribute(positions, 1))
  }
}

/** Lamps and trees that pop up with the city. */
export class Street {
  readonly group = new THREE.Group()

  constructor(route: Route) {
    const lamp = new Kit()
    lamp.add(G.cylinder(0.035, 0.05, 2.5, 8), D.raised, { p: [0, 1.25, 0] })
    lamp.add(G.box(0.62, 0.035, 0.05, 0.012), D.raised, { p: [-0.3, 2.48, 0] })
    lamp.add(G.box(0.26, 0.04, 0.11, 0.015), D.text, { p: [-0.56, 2.45, 0] }, true)
    const tree = new Kit()
    tree.add(G.cylinder(0.05, 0.085, 0.9, 7), D.faint, { p: [0, 0.45, 0] })
    tree.add(G.sphere(0.52, 10, 8), D.raised, { p: [0, 1.24, 0] })
    tree.add(G.sphere(0.38, 10, 8), D.line, { p: [0.28, 1.05, 0.13] })
    tree.add(G.sphere(0.34, 10, 8), D.surface, { p: [-0.28, 1.1, -0.1] })

    const items: { kit: Kit; spots: { s: number; side: number; lateral: number; scale: number }[] }[] = [
      { kit: lamp, spots: [] },
      { kit: tree, spots: [] },
    ]
    for (let s = 6; s < route.length; s += 5.5) {
      if (!blocksSet(s, 1)) items[0].spots.push({ s, side: 1, lateral: ROAD.half + 0.3, scale: 1 })
      if (!blocksSet(s + 2.75, -1)) items[0].spots.push({ s: s + 2.75, side: -1, lateral: ROAD.half + 0.3, scale: 1 })
    }
    for (let s = 0; s < route.length; s += 2.8) {
      if (random() <= 0.55) continue
      const spot = { s: s + random(), side: random() > 0.5 ? 1 : -1, lateral: 9.1 + random() * 1.1, scale: 0.85 + random() * 0.6 }
      if (!isOpenGround(spot.s, spot.side, spot.lateral)) items[1].spots.push(spot)
    }
    const material = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.85 })
    const glow = new THREE.MeshBasicMaterial({ vertexColors: true, toneMapped: false })
    const pop = (target: THREE.Material, key: string) => {
      target.onBeforeCompile = (shader) => {
        shader.uniforms.uFront = rise.front
        shader.vertexShader = `${HEAD}\n${shader.vertexShader}`.replace(
          '#include <begin_vertex>',
          `#include <begin_vertex>
          transformed *= max(riseEase(clamp((uFront - aS - 1.0) / 5.0, 0.0, 1.0)), 0.0001);`,
        )
      }
      target.customProgramCacheKey = () => key
    }
    pop(material, 'street-solid')
    pop(glow, 'street-glow')
    for (const { kit, spots } of items) {
      const meshes: THREE.InstancedMesh[] = []
      const positions = new Float32Array(spots.length)
      spots.forEach((spot, index) => (positions[index] = spot.s))
      for (const [geometry, target] of [[kit.solidGeometry, material], [kit.lightGeometry, glow]] as const) {
        if (!geometry) continue
        geometry.setAttribute('aS', new THREE.InstancedBufferAttribute(positions, 1))
        const mesh = new THREE.InstancedMesh(geometry, target, spots.length)
        mesh.frustumCulled = false
        meshes.push(mesh)
      }
      spots.forEach((spot, index) => {
        route.at(spot.s, spot.side * spot.lateral, 0, v)
        dummy.position.copy(v)
        dummy.rotation.set(0, route.yaw(spot.s) + (spot.side > 0 ? 0 : Math.PI), 0)
        dummy.scale.setScalar(spot.scale)
        dummy.updateMatrix()
        meshes.forEach((mesh) => mesh.setMatrixAt(index, dummy.matrix))
      })
      this.group.add(...meshes)
    }
  }
}

/** Every step you took stays on the road behind you. */
export class Footprints {
  readonly mesh: THREE.InstancedMesh
  private readonly walked = { value: -10 }

  constructor(route: Route, from: number, to: number, stride: number) {
    const canvas = document.createElement('canvas')
    canvas.width = 64
    canvas.height = 128
    const c = canvas.getContext('2d')!
    c.fillStyle = '#000'
    c.fillRect(0, 0, 64, 128)
    c.fillStyle = '#fff'
    c.beginPath()
    c.ellipse(32, 44, 21, 40, 0, 0, Math.PI * 2)
    c.fill()
    c.beginPath()
    c.ellipse(32, 102, 16, 20, 0, 0, Math.PI * 2)
    c.fill()
    const texture = new THREE.CanvasTexture(canvas)
    const material = new THREE.MeshBasicMaterial({ color: D.lilac, alphaMap: texture, transparent: true, opacity: 0.62, depthWrite: false, toneMapped: false })
    material.onBeforeCompile = (shader) => {
      shader.uniforms.uWalked = this.walked
      shader.vertexShader = `attribute float aS; uniform float uWalked;\n${shader.vertexShader}`.replace(
        '#include <begin_vertex>',
        `#include <begin_vertex>
        transformed *= smoothstep(0.0, 0.32, uWalked - aS);`,
      )
    }
    material.customProgramCacheKey = () => 'footprints'
    const geometry = new THREE.PlaneGeometry(0.2, 0.42)
    geometry.rotateX(-Math.PI / 2)
    geometry.rotateY(Math.PI)
    const count = Math.floor((to - from) / (stride / 2))
    this.mesh = new THREE.InstancedMesh(geometry, material, count)
    this.mesh.frustumCulled = false
    this.mesh.renderOrder = 1
    const positions = new Float32Array(count)
    for (let i = 0; i < count; i++) {
      const s = from + (i * stride) / 2
      positions[i] = s
      route.at(s, (i % 2 ? 1 : -1) * 0.14, 0.012, v)
      dummy.position.copy(v)
      dummy.rotation.set(0, route.yaw(s), 0)
      dummy.scale.setScalar(1)
      dummy.updateMatrix()
      this.mesh.setMatrixAt(i, dummy.matrix)
    }
    geometry.setAttribute('aS', new THREE.InstancedBufferAttribute(positions, 1))
  }

  update(walked: number) {
    this.walked.value = walked
  }
}

export const makeSky = () => {
  const material = new THREE.ShaderMaterial({
    side: THREE.BackSide,
    depthWrite: false,
    uniforms: { uTop: { value: new THREE.Color(D.ground) }, uHorizon: { value: new THREE.Color(D.deep) } },
    vertexShader: 'varying vec3 vDir; void main() { vDir = normalize(position); gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }',
    fragmentShader: `
      uniform vec3 uTop, uHorizon;
      varying vec3 vDir;
      void main() {
        float h = normalize(vDir).y;
        vec3 color = mix(uHorizon, uTop, smoothstep(-0.02, 0.34, h));
        gl_FragColor = vec4(color, 1.0);
        #include <colorspace_fragment>
      }`,
  })
  const mesh = new THREE.Mesh(new THREE.SphereGeometry(900, 24, 14), material)
  mesh.frustumCulled = false
  mesh.renderOrder = -10
  return mesh
}
