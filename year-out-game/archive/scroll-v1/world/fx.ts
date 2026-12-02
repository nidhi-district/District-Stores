import * as THREE from 'three'
import { bend, bendGLSL } from './bend'
import { unculled } from './kit'

export interface Emit {
  x: number
  y: number
  z: number
  color: THREE.ColorRepresentation
  count: number
  speed?: number
  up?: number
  size?: number
  life?: number
  gravity?: number
  drag?: number
  spread?: number
  brightness?: number
}

const tint = new THREE.Color()

export class Particles {
  readonly points: THREE.Points
  private cursor = 0
  private readonly position: Float32Array
  private readonly color: Float32Array
  private readonly size: Float32Array
  private readonly alpha: Float32Array
  private readonly velocity: Float32Array
  private readonly state: Float32Array
  private readonly geometry: THREE.BufferGeometry
  private readonly uniforms = { uBend: bend, uScale: { value: 900 } }

  constructor(readonly capacity: number, blending: THREE.Blending, private readonly softness = 0.05, private readonly opacity = 1) {
    this.position = new Float32Array(capacity * 3)
    this.color = new Float32Array(capacity * 3)
    this.size = new Float32Array(capacity)
    this.alpha = new Float32Array(capacity)
    this.velocity = new Float32Array(capacity * 3)
    // life, full life, base size, gravity, drag
    this.state = new Float32Array(capacity * 5)
    this.geometry = new THREE.BufferGeometry()
    this.geometry.setAttribute('position', new THREE.BufferAttribute(this.position, 3).setUsage(THREE.DynamicDrawUsage))
    this.geometry.setAttribute('aColor', new THREE.BufferAttribute(this.color, 3).setUsage(THREE.DynamicDrawUsage))
    this.geometry.setAttribute('aSize', new THREE.BufferAttribute(this.size, 1).setUsage(THREE.DynamicDrawUsage))
    this.geometry.setAttribute('aAlpha', new THREE.BufferAttribute(this.alpha, 1).setUsage(THREE.DynamicDrawUsage))
    const material = new THREE.ShaderMaterial({
      transparent: true,
      depthWrite: false,
      blending,
      uniforms: this.uniforms,
      vertexShader: `
        attribute vec3 aColor;
        attribute float aSize;
        attribute float aAlpha;
        uniform vec2 uBend;
        uniform float uScale;
        varying vec3 vColor;
        varying float vAlpha;
        void main() {
          vColor = aColor;
          vec4 mvPosition = modelViewMatrix * vec4(position, 1.0);
          ${bendGLSL}
          gl_Position = projectionMatrix * mvPosition;
          // Confetti fades before it reaches the lens, and never grows into a blob.
          vAlpha = aAlpha * smoothstep(3.0, 7.0, -mvPosition.z);
          gl_PointSize = min(aSize * uScale / max(-mvPosition.z, 0.5), uScale * 0.09);
        }`,
      fragmentShader: `
        varying vec3 vColor;
        varying float vAlpha;
        void main() {
          float r = length(gl_PointCoord - 0.5);
          float a = smoothstep(0.5, ${this.softness.toFixed(2)}, r);
          a = a * a * vAlpha * ${this.opacity.toFixed(2)};
          if (a < 0.004) discard;
          gl_FragColor = vec4(vColor, a);
          #include <colorspace_fragment>
        }`,
    })
    this.points = unculled(new THREE.Points(this.geometry, material))
    this.points.renderOrder = 8
  }

  setViewport(height: number, fov: number) {
    this.uniforms.uScale.value = height / (2 * Math.tan(THREE.MathUtils.degToRad(fov) / 2))
  }

  emit(options: Emit) {
    const { x, y, z, color, count, speed = 6, up = 0, size = 0.3, life = 0.9, gravity = 9, drag = 1.8, spread = 1, brightness = 1 } = options
    tint.set(color).multiplyScalar(Math.min(brightness, 1))
    for (let n = 0; n < count; n++) {
      const i = this.cursor
      this.cursor = (this.cursor + 1) % this.capacity
      const u = Math.random() * 2 - 1
      const angle = Math.random() * Math.PI * 2
      const radial = Math.sqrt(1 - u * u)
      const power = speed * (0.45 + Math.random() * 0.55)
      this.position[i * 3] = x + (Math.random() - 0.5) * spread * 0.4
      this.position[i * 3 + 1] = y + (Math.random() - 0.5) * spread * 0.4
      this.position[i * 3 + 2] = z + (Math.random() - 0.5) * spread * 0.4
      this.velocity[i * 3] = radial * Math.cos(angle) * power
      this.velocity[i * 3 + 1] = u * power + up
      this.velocity[i * 3 + 2] = radial * Math.sin(angle) * power
      this.color[i * 3] = tint.r
      this.color[i * 3 + 1] = tint.g
      this.color[i * 3 + 2] = tint.b
      const lifetime = life * (0.65 + Math.random() * 0.5)
      this.state.set([lifetime, lifetime, size * (0.6 + Math.random() * 0.8), gravity, drag], i * 5)
    }
  }

  clear() {
    this.state.fill(0)
    this.size.fill(0)
    this.alpha.fill(0)
    this.geometry.attributes.aSize.needsUpdate = true
    this.geometry.attributes.aAlpha.needsUpdate = true
  }

  update(dt: number) {
    for (let i = 0; i < this.capacity; i++) {
      const s = i * 5
      if (this.state[s] <= 0) {
        if (this.size[i] !== 0) {
          this.size[i] = 0
          this.alpha[i] = 0
        }
        continue
      }
      this.state[s] -= dt
      const fade = Math.max(this.state[s] / this.state[s + 1], 0)
      const damping = Math.exp(-this.state[s + 4] * dt)
      this.velocity[i * 3] *= damping
      this.velocity[i * 3 + 1] = this.velocity[i * 3 + 1] * damping - this.state[s + 3] * dt
      this.velocity[i * 3 + 2] *= damping
      this.position[i * 3] += this.velocity[i * 3] * dt
      this.position[i * 3 + 1] += this.velocity[i * 3 + 1] * dt
      this.position[i * 3 + 2] += this.velocity[i * 3 + 2] * dt
      this.size[i] = this.state[s + 2] * (0.45 + fade * 0.55)
      this.alpha[i] = fade
    }
    const attributes = this.geometry.attributes
    attributes.position.needsUpdate = true
    attributes.aColor.needsUpdate = true
    attributes.aSize.needsUpdate = true
    attributes.aAlpha.needsUpdate = true
  }
}

export class Rain {
  readonly lines: THREE.LineSegments
  private readonly uniforms = {
    uBend: bend,
    uTime: { value: 0 },
    uAlpha: { value: 0 },
    uCenter: { value: new THREE.Vector3() },
  }

  constructor(drops = 900) {
    const seed = new Float32Array(drops * 2 * 3)
    const end = new Float32Array(drops * 2)
    for (let i = 0; i < drops; i++) {
      const x = Math.random() * 56
      const y = Math.random() * 42
      const z = Math.random() * 110
      seed.set([x, y, z, x, y, z], i * 6)
      end[i * 2] = 0
      end[i * 2 + 1] = 1
    }
    const geometry = new THREE.BufferGeometry()
    geometry.setAttribute('position', new THREE.BufferAttribute(seed, 3))
    geometry.setAttribute('aEnd', new THREE.BufferAttribute(end, 1))
    const material = new THREE.ShaderMaterial({
      transparent: true,
      depthWrite: false,
      blending: THREE.NormalBlending,
      uniforms: this.uniforms,
      vertexShader: `
        attribute float aEnd;
        uniform vec2 uBend;
        uniform float uTime;
        uniform vec3 uCenter;
        varying float vEnd;
        void main() {
          vEnd = aEnd;
          vec3 p = position;
          p.y = mod(position.y - uTime * 44.0, 42.0) + aEnd * 1.7;
          p.x = mod(position.x - uCenter.x, 56.0) - 28.0 + uCenter.x + aEnd * 0.06;
          p.z = mod(position.z - uCenter.z, 110.0) - 88.0 + uCenter.z - aEnd * 0.34;
          vec4 mvPosition = modelViewMatrix * vec4(p, 1.0);
          ${bendGLSL}
          gl_Position = projectionMatrix * mvPosition;
        }`,
      fragmentShader: `
        uniform float uAlpha;
        varying float vEnd;
        void main() {
          gl_FragColor = vec4(0.82, 0.9, 0.96, (0.04 + vEnd * 0.28) * uAlpha);
          #include <colorspace_fragment>
        }`,
    })
    this.lines = unculled(new THREE.LineSegments(geometry, material))
    this.lines.renderOrder = 9
  }

  update(amount: number, time: number, center: THREE.Vector3) {
    this.lines.visible = amount > 0.01
    this.uniforms.uAlpha.value = amount
    this.uniforms.uTime.value = time
    this.uniforms.uCenter.value.copy(center)
  }
}
