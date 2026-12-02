import * as THREE from 'three'
import personUrl from './person.bin?inline'
import { D } from './palette'

type Side = 'L' | 'R'

interface PersonData {
  bones: { name: string; parent: string | null; position: [number, number, number] }[]
  parts: { name: string; vertices: number; triangles: number; position: number; normal: number; joints: number; weights: number; index: number }[]
}

let cache: { data: PersonData; body: ArrayBuffer; start: number } | null = null

function read() {
  if (cache) return cache
  const base64 = personUrl.slice(personUrl.indexOf(',') + 1)
  const binary = atob(base64)
  const bytes = new Uint8Array(binary.length)
  for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i)
  const length = new DataView(bytes.buffer).getUint32(0, true)
  const data = JSON.parse(new TextDecoder().decode(bytes.subarray(4, 4 + length))) as PersonData
  const start = 4 + length + ((4 - (length % 4)) % 4)
  cache = { data, body: bytes.buffer.slice(start), start }
  return cache
}

const geometries = new Map<string, THREE.BufferGeometry>()

function geometryFor(part: PersonData['parts'][number], body: ArrayBuffer) {
  const existing = geometries.get(part.name)
  if (existing) return existing
  const packed = new Int16Array(body, part.position, part.vertices * 3)
  const position = new Float32Array(part.vertices * 3)
  for (let i = 0; i < position.length; i++) position[i] = packed[i] / 16000
  const geometry = new THREE.BufferGeometry()
  geometry.setAttribute('position', new THREE.BufferAttribute(position, 3))
  geometry.setAttribute('normal', new THREE.BufferAttribute(new Int8Array(body, part.normal, part.vertices * 3), 3, true))
  geometry.setAttribute('skinIndex', new THREE.BufferAttribute(new Uint8Array(body, part.joints, part.vertices * 4), 4))
  geometry.setAttribute('skinWeight', new THREE.BufferAttribute(new Uint8Array(body, part.weights, part.vertices * 4), 4, true))
  geometry.setIndex(new THREE.BufferAttribute(new Uint16Array(body, part.index, part.triangles * 3), 1))
  geometries.set(part.name, geometry)
  return geometry
}

export interface Outfit {
  jacket: string
  ribbing: string
  pants: string
  skin: string
  hair: string
  hairStyle: 'hairShort' | 'hairLong'
  cap?: string
  shoe: string
  midsole: string
  outsole: string
  laces: string
  /** A wordmark printed across the back of the jacket. */
  printed?: boolean
}

export const YOU: Outfit = {
  jacket: D.purple,
  ribbing: D.lilac,
  pants: D.raised,
  skin: D.text,
  hair: D.raised,
  hairStyle: 'hairShort',
  cap: D.lilac,
  shoe: D.text,
  midsole: D.text,
  outsole: D.purple,
  laces: D.lilac,
  printed: true,
}

export const PLUS_ONE: Outfit = {
  jacket: D.lilac,
  ribbing: D.purple,
  pants: D.line,
  skin: D.text,
  hair: D.deep,
  hairStyle: 'hairLong',
  shoe: D.purple,
  midsole: D.text,
  outsole: D.lilac,
  laces: D.text,
}

let printTexture: THREE.CanvasTexture | null = null

function wordmark() {
  if (printTexture) return printTexture
  const canvas = document.createElement('canvas')
  canvas.width = 512
  canvas.height = 256
  const c = canvas.getContext('2d')!
  c.fillStyle = '#000'
  c.fillRect(0, 0, 512, 256)
  c.fillStyle = '#fff'
  c.font = '800 112px "Be Vietnam Pro"'
  c.textAlign = 'center'
  c.textBaseline = 'middle'
  c.fillText('district', 256, 128)
  printTexture = new THREE.CanvasTexture(canvas)
  printTexture.anisotropy = 4
  return printTexture
}

function jacketMaterial(color: string, printed: boolean) {
  const material = new THREE.MeshStandardMaterial({ color, roughness: 0.74, metalness: 0 })
  if (!printed) return material
  const print = wordmark()
  material.onBeforeCompile = (shader) => {
    shader.uniforms.uPrint = { value: print }
    shader.vertexShader = `varying vec3 vBind;\n${shader.vertexShader}`.replace('#include <begin_vertex>', '#include <begin_vertex>\nvBind = position;')
    shader.fragmentShader = `uniform sampler2D uPrint; varying vec3 vBind;\n${shader.fragmentShader}`.replace(
      '#include <color_fragment>',
      `#include <color_fragment>
      vec2 printUv = vec2(0.5 - vBind.x / 0.27, 0.5 + (vBind.y - 1.27) / 0.135);
      float printInk = texture2D(uPrint, clamp(printUv, 0.0, 1.0)).r;
      float printMask = step(vBind.z, -0.05) * step(0.0, printUv.x) * step(printUv.x, 1.0) * step(0.0, printUv.y) * step(printUv.y, 1.0);
      diffuseColor.rgb = mix(diffuseColor.rgb, vec3(0.93), printInk * printMask);
`,
    )
  }
  material.customProgramCacheKey = () => 'jacket-printed'
  return material
}

const toRad = THREE.MathUtils.degToRad
const X = new THREE.Vector3(1, 0, 0)
const Y = new THREE.Vector3(0, 1, 0)
const FORWARD = new THREE.Vector3(0, 0, 1)

const a = new THREE.Vector3()
const b = new THREE.Vector3()
const c = new THREE.Vector3()
const knee = new THREE.Vector3()
const dir = new THREE.Vector3()
const pole = new THREE.Vector3()
const q1 = new THREE.Quaternion()
const q2 = new THREE.Quaternion()
const q3 = new THREE.Quaternion()
const hipsWorld = new THREE.Quaternion()

/** Foot geometry, from the ankle, in metres. */
const FOOT = { ankle: 0.098, heel: -0.095, ball: 0.124 }
export const STRIDE = 1.42
const STANCE = 0.62
const BIAS = -0.055

const smooth = (t: number) => t * t * t * (t * (t * 6 - 15) + 10)
const ramp = (e0: number, e1: number, v: number) => {
  const t = Math.min(1, Math.max(0, (v - e0) / (e1 - e0)))
  return t * t * (3 - 2 * t)
}

/** Foot pitch through the cycle: heel strike, flat, heel rises, pushes off, then swings through. Positive is toes up. */
function footPitch(u: number) {
  if (u < 0.1) return 0.32 * (1 - ramp(0, 0.1, u))
  if (u < 0.34) return 0
  if (u < STANCE) return -0.92 * ramp(0.34, STANCE, u) ** 1.25
  const v = (u - STANCE) / (1 - STANCE)
  if (v < 0.42) return THREE.MathUtils.lerp(-0.92, -0.2, ramp(0, 0.42, v))
  return THREE.MathUtils.lerp(-0.2, 0.32, ramp(0.42, 1, v))
}

function stanceAnkle(u: number, out: THREE.Vector2) {
  const z = STRIDE * (STANCE / 2 - u) + BIAS
  const pitch = footPitch(u)
  const cos = Math.cos(pitch)
  const sin = Math.sin(pitch)
  if (pitch >= 0) {
    const dz = -FOOT.heel
    out.set(z + FOOT.heel + dz * cos - FOOT.ankle * sin, dz * sin + FOOT.ankle * cos)
  } else {
    const dz = -FOOT.ball
    out.set(z + FOOT.ball + dz * cos - FOOT.ankle * sin, dz * sin + FOOT.ankle * cos)
  }
  return out
}

const toeOff = stanceAnkle(STANCE - 1e-4, new THREE.Vector2())
const heelStrike = stanceAnkle(0, new THREE.Vector2())
const ankle2 = new THREE.Vector2()

function ankleAt(u: number, out: THREE.Vector2) {
  if (u < STANCE) return stanceAnkle(u, out)
  const v = (u - STANCE) / (1 - STANCE)
  const m = smooth(v)
  const lift = 0.1 * Math.sin(Math.PI * v ** 0.82) ** 1.15
  return out.set(THREE.MathUtils.lerp(toeOff.x, heelStrike.x, m), THREE.MathUtils.lerp(toeOff.y, heelStrike.y, m) + lift)
}

/** A skinned figure with a planted-foot walk. `phase` advances one for each full stride, so feet never slide on the ground. */
export class Person {
  readonly root = new THREE.Group()
  readonly meshes: THREE.SkinnedMesh[] = []
  private readonly bones = new Map<string, THREE.Bone>()
  private readonly rest = new Map<string, THREE.Vector3>()
  private readonly lengths = { thigh: 0, shin: 0 }
  private readonly thighDir = new THREE.Vector3()
  private readonly shinDir = new THREE.Vector3()

  constructor(outfit: Outfit = YOU, shadows = true) {
    const { data, body } = read()
    const bindPositions = new Map<string, THREE.Vector3>()
    data.bones.forEach((entry) => {
      const bone = new THREE.Bone()
      bone.name = entry.name
      const world = new THREE.Vector3(...entry.position)
      bindPositions.set(entry.name, world)
      if (entry.parent) {
        const parentWorld = bindPositions.get(entry.parent)!
        bone.position.copy(world).sub(parentWorld)
        this.bones.get(entry.parent)!.add(bone)
      }
      this.bones.set(entry.name, bone)
      this.rest.set(entry.name, bone.position.clone())
    })
    const ordered = data.bones.map((entry) => this.bones.get(entry.name)!)
    const skeletonRoot = this.bones.get('root')!
    this.root.add(skeletonRoot)
    // The skeleton reads its bind pose from world matrices, so they must be current first.
    this.root.updateMatrixWorld(true)
    const skeleton = new THREE.Skeleton(ordered)

    const materials: Record<string, THREE.Material> = {
      jacket: jacketMaterial(outfit.jacket, !!outfit.printed),
      ribbing: new THREE.MeshStandardMaterial({ color: outfit.ribbing, roughness: 0.82 }),
      pants: new THREE.MeshStandardMaterial({ color: outfit.pants, roughness: 0.78 }),
      skin: new THREE.MeshStandardMaterial({ color: outfit.skin, roughness: 0.62 }),
      hair: new THREE.MeshStandardMaterial({ color: outfit.hair, roughness: 0.6 }),
      shoe: new THREE.MeshStandardMaterial({ color: outfit.shoe, roughness: 0.55 }),
      midsole: new THREE.MeshStandardMaterial({ color: outfit.midsole, roughness: 0.7 }),
      outsole: new THREE.MeshStandardMaterial({ color: outfit.outsole, roughness: 0.62 }),
      laces: new THREE.MeshStandardMaterial({ color: outfit.laces, roughness: 0.7 }),
      cap: new THREE.MeshStandardMaterial({ color: outfit.cap ?? outfit.hair, roughness: 0.68 }),
    }
    data.parts.forEach((part) => {
      if ((part.name === 'hairShort' || part.name === 'hairLong') && part.name !== outfit.hairStyle) return
      if (part.name === 'cap' && !outfit.cap) return
      const material = part.name.startsWith('hair') ? materials.hair : materials[part.name]
      const mesh = new THREE.SkinnedMesh(geometryFor(part, body), material)
      mesh.frustumCulled = false
      mesh.castShadow = shadows
      mesh.bind(skeleton, new THREE.Matrix4())
      this.root.add(mesh)
      this.meshes.push(mesh)
    })

    const hip = bindPositions.get('thighL')!
    const kneeBind = bindPositions.get('shinL')!
    const ankleBind = bindPositions.get('footL')!
    this.lengths.thigh = hip.distanceTo(kneeBind)
    this.lengths.shin = kneeBind.distanceTo(ankleBind)
    this.thighDir.copy(kneeBind).sub(hip).normalize()
    this.shinDir.copy(ankleBind).sub(kneeBind).normalize()
    this.pose(0, 0, 0, 0)
  }

  private bone(name: string) {
    return this.bones.get(name)!
  }

  private leg(side: Side, ankle: THREE.Vector3, hipsPosition: THREE.Vector3, pitch: number, toe: number, splay: number) {
    const thigh = this.bone(`thigh${side}`)
    const shin = this.bone(`shin${side}`)
    const foot = this.bone(`foot${side}`)
    const toeBone = this.bone(`toe${side}`)

    a.copy(this.rest.get(`thigh${side}`)!).applyQuaternion(hipsWorld).add(hipsPosition)
    dir.copy(ankle).sub(a)
    const reach = this.lengths.thigh + this.lengths.shin - 0.0015
    const distance = Math.min(dir.length(), reach)
    dir.normalize()
    const along = (this.lengths.thigh ** 2 - this.lengths.shin ** 2 + distance ** 2) / (2 * distance)
    const height = Math.sqrt(Math.max(this.lengths.thigh ** 2 - along ** 2, 0))
    pole.copy(FORWARD).addScaledVector(dir, -FORWARD.dot(dir)).normalize()
    knee.copy(a).addScaledVector(dir, along).addScaledVector(pole, height)
    c.copy(a).addScaledVector(dir, distance)

    b.copy(knee).sub(a).normalize()
    q1.setFromUnitVectors(this.thighDir, b)
    thigh.quaternion.copy(hipsWorld).invert().multiply(q1)

    b.copy(c).sub(knee).normalize()
    q2.setFromUnitVectors(this.shinDir, b)
    shin.quaternion.copy(q1).invert().multiply(q2)

    q3.setFromAxisAngle(X, -pitch)
    q3.premultiply(new THREE.Quaternion().setFromAxisAngle(Y, (side === 'L' ? 1 : -1) * splay))
    foot.quaternion.copy(q2).invert().multiply(q3)
    toeBone.quaternion.setFromAxisAngle(X, toe)
  }

  /**
   * @param phase full strides walked; the fraction is where the left foot is in its cycle
   * @param walk 0 stands still, 1 is a full walk
   * @param time seconds, for breathing and idle sway
   * @param look -1 looks down, 1 looks up at a billboard
   */
  pose(phase: number, walk: number, time: number, look: number) {
    const uL = phase - Math.floor(phase)
    const uR = (uL + 0.5) % 1
    const w = ramp(0, 1, walk)
    const breath = Math.sin(time * 1.5)
    const sway = Math.sin(time * 0.62)

    const stand = (side: Side) => {
      const sign = side === 'L' ? 1 : -1
      return new THREE.Vector3(sign * 0.118, FOOT.ankle, (side === 'L' ? 0.035 : -0.03) - 0.022)
    }
    const walkFoot = (u: number, side: Side) => {
      ankleAt(u, ankle2)
      const sign = side === 'L' ? 1 : -1
      return new THREE.Vector3(sign * 0.096, ankle2.y, ankle2.x - 0.022)
    }
    const footL = stand('L').lerp(walkFoot(uL, 'L'), w)
    const footR = stand('R').lerp(walkFoot(uR, 'R'), w)

    const pelvisYaw = Math.sin(uL * Math.PI * 2 + Math.PI / 2) * toRad(7) * w
    const pelvisRoll = Math.sin((uL - 0.12) * Math.PI * 2) * toRad(3.4) * w
    const lateral = Math.sin((uL + 0.08) * Math.PI * 2) * 0.024 * w + sway * 0.012 * (1 - w)

    hipsWorld.setFromEuler(new THREE.Euler(toRad(3.5) * w, pelvisYaw, pelvisRoll + sway * toRad(1.1) * (1 - w), 'YXZ'))
    const hips = this.bone('hips')

    // The hips ride as high as both planted legs allow, which gives the natural rise and fall of a walk.
    const hipLocalL = this.rest.get('thighL')!
    const hipLocalR = this.rest.get('thighR')!
    const reach = this.lengths.thigh + this.lengths.shin - 0.004
    const allowed = (foot: THREE.Vector3, local: THREE.Vector3) => {
      a.copy(local).applyQuaternion(hipsWorld)
      const dx = lateral + a.x - foot.x
      const dz = a.z - foot.z
      return foot.y - a.y + Math.sqrt(Math.max(reach * reach - dx * dx - dz * dz, 0.01))
    }
    const limitL = allowed(footL, hipLocalL)
    const limitR = allowed(footR, hipLocalR)
    const k = 0.05
    const blend = Math.max(k - Math.abs(limitL - limitR), 0) / k
    const limit = Math.min(limitL, limitR) - blend * blend * k * 0.25
    const standing = 0.972 + breath * 0.0035
    const hipY = THREE.MathUtils.lerp(standing, Math.min(limit, 0.985), w)
    const hipsPosition = new THREE.Vector3(lateral, hipY, 0.012 * w)
    hips.position.copy(hipsPosition)
    hips.quaternion.copy(hipsWorld)

    this.leg('L', footL, hipsPosition, footPitch(uL) * w, Math.min(footPitch(uL), 0) * w * (uL < STANCE ? 1 : 0.42), toRad(6))
    this.leg('R', footR, hipsPosition, footPitch(uR) * w, Math.min(footPitch(uR), 0) * w * (uR < STANCE ? 1 : 0.42), toRad(6))

    const counter = -pelvisYaw
    this.bone('spine').rotation.set(toRad(1.2) * w + breath * 0.004, counter * 0.75, -pelvisRoll * 0.7)
    this.bone('chest').rotation.set(toRad(1.4) * w - breath * 0.006, counter * 0.95, -pelvisRoll * 0.3 - sway * toRad(0.7) * (1 - w))
    const up = Math.max(look, 0)
    this.bone('neck').rotation.set(-toRad(16) * up + look * -toRad(3) * (look < 0 ? 1 : 0), -counter * 0.6, 0)
    this.bone('head').rotation.set(-toRad(19) * up + toRad(2) * Math.sin(uL * Math.PI * 4) * w, -counter * 0.55, pelvisRoll * 0.3)

    const swing = Math.sin(uL * Math.PI * 2 + Math.PI / 2)
    for (const [side, sign, phaseSign] of [['L', 1, -1], ['R', -1, 1]] as const) {
      const amount = phaseSign * swing
      const forward = (amount + 1) / 2
      this.bone(`upperArm${side}`).rotation.set(
        -toRad(23) * amount * w + toRad(3.5) * (1 - w) + breath * 0.004,
        0,
        -sign * (toRad(5.5) + sway * toRad(0.5) * (1 - w)),
      )
      this.bone(`foreArm${side}`).rotation.set(-toRad(12 + 26 * forward) * w - toRad(11) * (1 - w), sign * toRad(5), 0)
      this.bone(`hand${side}`).rotation.set(toRad(4), 0, sign * toRad(3))
    }
  }
}
