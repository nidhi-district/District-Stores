// Sculpts the walking figure from signed distance fields, skins it to a skeleton and writes src/world/person.bin.
// Everything is generated here, so the character carries no third-party model or licence.
import { mkdirSync, writeFileSync } from 'node:fs'
import { dirname, resolve } from 'node:path'
import { fileURLToPath } from 'node:url'

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..')

const clamp = (v, a, b) => Math.min(b, Math.max(a, v))
const smin = (a, b, k) => {
  const h = Math.max(k - Math.abs(a - b), 0) / k
  return Math.min(a, b) - h * h * k * 0.25
}
const smax = (a, b, k) => -smin(-a, -b, k)

function roundCone(px, py, pz, ax, ay, az, bx, by, bz, r1, r2) {
  const bax = bx - ax
  const bay = by - ay
  const baz = bz - az
  const l2 = bax * bax + bay * bay + baz * baz
  const rr = r1 - r2
  const a2 = l2 - rr * rr
  const il2 = 1 / l2
  const pax = px - ax
  const pay = py - ay
  const paz = pz - az
  const y = pax * bax + pay * bay + paz * baz
  const z = y - l2
  const qx = pax * l2 - bax * y
  const qy = pay * l2 - bay * y
  const qz = paz * l2 - baz * y
  const x2 = qx * qx + qy * qy + qz * qz
  const y2 = y * y * l2
  const z2 = z * z * l2
  const k = Math.sign(rr) * rr * rr * x2
  if (Math.sign(z) * a2 * z2 > k) return Math.sqrt(x2 + z2) * il2 - r2
  if (Math.sign(y) * a2 * y2 < k) return Math.sqrt(x2 + y2) * il2 - r1
  return (Math.sqrt(x2 * a2 * il2) + y * rr) * il2 - r1
}

function ellipsoid(px, py, pz, cx, cy, cz, rx, ry, rz) {
  const x = px - cx
  const y = py - cy
  const z = pz - cz
  const k0 = Math.hypot(x / rx, y / ry, z / rz)
  const k1 = Math.hypot(x / (rx * rx), y / (ry * ry), z / (rz * rz))
  return k1 < 1e-9 ? -Math.min(rx, ry, rz) : (k0 * (k0 - 1)) / k1
}

// ---------------------------------------------------------------------------
// Joints, in metres. The figure faces +Z; +X is its left.
const J = {
  hips: [0, 0.985, 0],
  spine: [0, 1.12, -0.006],
  chest: [0, 1.3, -0.014],
  neck: [0, 1.525, -0.016],
  head: [0, 1.595, 0],
  shoulder: [0.196, 1.468, -0.014],
  elbow: [0.256, 1.2, -0.024],
  wrist: [0.3, 0.98, 0.008],
  fingers: [0.322, 0.83, 0.04],
  hip: [0.094, 0.965, 0],
  knee: [0.102, 0.525, 0.014],
  ankle: [0.106, 0.098, -0.022],
  ball: [0.106, 0.026, 0.102],
  toe: [0.106, 0.03, 0.195],
}

function pants(x, y, z) {
  const X = Math.abs(x)
  let d = ellipsoid(x, y, z, 0, 0.985, -0.006, 0.158, 0.145, 0.118)
  const thigh = roundCone(X, y, z, 0.096, 0.97, 0, 0.104, 0.53, 0.016, 0.096, 0.07)
  const shin = roundCone(X, y, z, 0.104, 0.53, 0.016, 0.109, 0.12, -0.016, 0.07, 0.07)
  d = smin(d, thigh, 0.05)
  d = smin(d, shin, 0.03)
  d = smax(d, y - 1.07, 0.02)
  return smax(d, 0.108 - y, 0.014)
}

const forearmAxis = (() => {
  const a = [J.wrist[0] - J.elbow[0], J.wrist[1] - J.elbow[1], J.wrist[2] - J.elbow[2]]
  const l = Math.hypot(...a)
  return a.map((v) => v / l)
})()

function pastWrist(X, y, z, offset) {
  return (X - J.wrist[0]) * forearmAxis[0] + (y - J.wrist[1]) * forearmAxis[1] + (z - J.wrist[2]) * forearmAxis[2] - offset
}

function jacket(x, y, z) {
  const X = Math.abs(x)
  const torso = roundCone(x, y, (z + 0.014) / 0.76, 0, 0.9, 0, 0, 1.33, 0, 0.178, 0.204) * 0.86
  const yoke = roundCone(X, y, z, 0, 1.474, -0.016, 0.186, 1.452, -0.014, 0.092, 0.084)
  let d = smin(torso, yoke, 0.07)
  const upper = roundCone(X, y, z, 0.196, 1.464, -0.014, 0.256, 1.2, -0.024, 0.082, 0.07)
  const fore = smax(roundCone(X, y, z, 0.256, 1.2, -0.024, 0.302, 0.96, 0.012, 0.07, 0.058), pastWrist(X, y, z, -0.034), 0.016)
  d = smin(d, upper, 0.045)
  d = smin(d, fore, 0.018)
  return smax(d, 0.975 - y, 0.024)
}

function ribbing(x, y, z) {
  const X = Math.abs(x)
  const hem = smax(
    smax(roundCone(x, y, (z + 0.014) / 0.76, 0, 0.86, 0, 0, 1.06, 0, 0.176, 0.179) * 0.86 + 0.002, y - 0.998, 0.022),
    0.93 - y,
    0.022,
  )
  const cuff = smax(
    smax(roundCone(X, y, z, 0.286, 1.04, -0.004, 0.306, 0.945, 0.014, 0.058, 0.053), pastWrist(X, y, z, 0.008), 0.018),
    -pastWrist(X, y, z, -0.052),
    0.018,
  )
  const ring = Math.hypot(x, (z + 0.018) / 0.92) - 0.082
  const collar = Math.hypot(ring, (y - 1.522) * 0.9) - 0.03
  return Math.min(hem, cuff, collar)
}

function skin(x, y, z) {
  const X = Math.abs(x)
  let head = ellipsoid(x, y, z, 0, 1.708, 0.012, 0.094, 0.122, 0.11)
  head = smin(head, roundCone(x, y, z, 0, 1.68, 0.036, 0, 1.606, 0.066, 0.078, 0.04), 0.036)
  head = smin(head, ellipsoid(x, y, z, 0, 1.676, 0.126, 0.011, 0.024, 0.016), 0.022)
  head = smin(head, ellipsoid(X, y, z, 0.094, 1.686, 0.002, 0.011, 0.028, 0.019), 0.006)
  head = smin(head, roundCone(x, y, z, 0, 1.49, -0.02, 0, 1.63, 0, 0.054, 0.05), 0.022)
  const [wx, wy, wz] = J.wrist
  let hand = roundCone(X, y, z, wx + 0.002, wy - 0.008, wz + 0.004, wx + 0.016, wy - 0.086, wz + 0.022, 0.034, 0.038)
  hand = smin(hand, roundCone(X, y, z, wx + 0.02, wy - 0.104, wz + 0.032, wx + 0.014, wy - 0.154, wz + 0.046, 0.031, 0.024), 0.014)
  hand = smin(hand, roundCone(X, y, z, wx - 0.014, wy - 0.04, wz + 0.036, wx - 0.017, wy - 0.098, wz + 0.068, 0.015, 0.012), 0.014)
  return Math.min(head, hand)
}

function hairShort(x, y, z) {
  let d = ellipsoid(x, y, z, 0, 1.716, -0.016, 0.098, 0.108, 0.113)
  d = smax(d, 1.71 + 1.05 * z - y, 0.02)
  return smax(d, 1.63 - y, 0.018)
}

function cap(x, y, z) {
  let dome = ellipsoid(x, y, z, 0, 1.75, -0.004, 0.106, 0.098, 0.122)
  dome = smax(dome, 1.752 - y, 0.012)
  const band = smax(smax(ellipsoid(x, y, z, 0, 1.75, -0.004, 0.109, 0.1, 0.125), y - 1.778, 0.008), 1.748 - y, 0.008)
  const peak = smax(smax(ellipsoid(x, y + (z - 0.1) * 0.13, z, 0, 1.75, 0.112, 0.094, 0.014, 0.112), 0.05 - z, 0.012), 1.72 - y, 0.006)
  return Math.min(smin(dome, band, 0.006), peak)
}

function hairLong(x, y, z) {
  let d = ellipsoid(x, y, z, 0, 1.736, -0.006, 0.106, 0.11, 0.126)
  d = smax(d, 1.7 + 0.62 * z - y, 0.018)
  const fall = roundCone(x, y, z, 0, 1.66, -0.088, 0, 1.3, -0.128, 0.098, 0.052)
  return smin(d, smax(fall, z - 0.025, 0.03), 0.04)
}

function shoeUpper(x, y, z) {
  const X = Math.abs(x) - 0.106
  let d = ellipsoid(X, y, z, 0, 0.056, 0.118, 0.06, 0.05, 0.106)
  d = smin(d, ellipsoid(X, y, z, 0, 0.084, 0.012, 0.06, 0.078, 0.122), 0.035)
  d = smin(d, ellipsoid(X, y, z, 0, 0.074, -0.104, 0.054, 0.074, 0.06), 0.03)
  d = smin(d, roundCone(X, y, z, 0, 0.09, -0.06, 0, 0.165, -0.05, 0.054, 0.058), 0.025)
  return smax(d, 0.026 - y, 0.005)
}

function stadium(X, z, from, to, radius) {
  const zc = clamp(z, from, to)
  return Math.hypot(X, z - zc) - radius
}

function midsole(x, y, z) {
  const X = Math.abs(x) - 0.106
  const q = stadium(X, z, -0.112, 0.15, 0.067)
  const h = Math.abs(y - 0.033) - 0.022
  return Math.min(Math.max(q, h), 0) + Math.hypot(Math.max(q, 0), Math.max(h, 0)) - 0.007
}

function outsole(x, y, z) {
  const X = Math.abs(x) - 0.106
  const q = stadium(X, z, -0.112, 0.152, 0.069)
  const h = Math.abs(y - 0.008) - 0.006
  return Math.min(Math.max(q, h), 0) + Math.hypot(Math.max(q, 0), Math.max(h, 0)) - 0.003
}

function laces(x, y, z) {
  const X = Math.abs(x) - 0.106
  let d = 1
  for (let i = 0; i < 5; i++) {
    const t = i / 4
    const lz = 0.06 - t * 0.075 + 0.03
    const ly = 0.112 + t * 0.046
    d = Math.min(d, roundCone(X, y, z, -0.03, ly - 0.006, lz, 0.03, ly - 0.006, lz, 0.0065, 0.0065))
    d = Math.min(d, ellipsoid(X, y, z, 0, ly + 0.002, lz, 0.034, 0.008, 0.009))
  }
  return d
}

// ---------------------------------------------------------------------------
const BONES = [
  ['root', null, [0, 0, 0]],
  ['hips', 'root', J.hips],
  ['spine', 'hips', J.spine],
  ['chest', 'spine', J.chest],
  ['neck', 'chest', J.neck],
  ['head', 'neck', J.head],
]
for (const [suffix, sign] of [['L', 1], ['R', -1]]) {
  const m = (p) => [p[0] * sign, p[1], p[2]]
  BONES.push(
    [`upperArm${suffix}`, 'chest', m(J.shoulder)],
    [`foreArm${suffix}`, `upperArm${suffix}`, m(J.elbow)],
    [`hand${suffix}`, `foreArm${suffix}`, m(J.wrist)],
    [`thigh${suffix}`, 'hips', m(J.hip)],
    [`shin${suffix}`, `thigh${suffix}`, m(J.knee)],
    [`foot${suffix}`, `shin${suffix}`, m(J.ankle)],
    [`toe${suffix}`, `foot${suffix}`, m(J.ball)],
  )
}
const boneIndex = new Map(BONES.map(([name], index) => [name, index]))

// Capsules that decide which bones move which skin: name, from, to, nominal radius.
const CAPSULES = [
  ['hips', [-0.1, 0.96, 0], [0.1, 0.96, 0], 0.13],
  ['hips', [0, 0.93, 0], [0, 1.07, 0], 0.135],
  ['spine', [0, 1.08, -0.006], [0, 1.24, -0.012], 0.15],
  ['chest', [0, 1.26, -0.014], [0, 1.46, -0.016], 0.155],
  ['neck', [0, 1.5, -0.018], [0, 1.6, -0.004], 0.052],
  ['head', [0, 1.62, 0.012], [0, 1.82, 0.012], 0.092],
]
for (const [suffix, sign] of [['L', 1], ['R', -1]]) {
  const m = (p) => [p[0] * sign, p[1], p[2]]
  CAPSULES.push(
    [`upperArm${suffix}`, m(J.shoulder), m(J.elbow), 0.076],
    [`foreArm${suffix}`, m(J.elbow), m(J.wrist), 0.062],
    [`hand${suffix}`, m(J.wrist), m(J.fingers), 0.036],
    [`thigh${suffix}`, m(J.hip), m(J.knee), 0.086],
    [`shin${suffix}`, m(J.knee), m(J.ankle), 0.068],
    [`foot${suffix}`, m(J.ankle), m([0.106, 0.05, 0.09]), 0.06],
    [`toe${suffix}`, m(J.ball), m(J.toe), 0.05],
  )
}

const onlySide = (names) => (x) => {
  const suffix = x >= 0 ? 'L' : 'R'
  return names.map((name) => (name.endsWith('*') ? `${name.slice(0, -1)}${suffix}` : name))
}

const PARTS = [
  { name: 'jacket', sdf: jacket, bounds: [[-0.42, 0.86, -0.24], [0.42, 1.63, 0.22]], step: 0.0165, bones: onlySide(['hips', 'spine', 'chest', 'neck', 'upperArm*', 'foreArm*', 'hand*']) },
  { name: 'ribbing', sdf: ribbing, bounds: [[-0.42, 0.88, -0.2], [0.42, 1.6, 0.2]], step: 0.0125, bones: onlySide(['hips', 'spine', 'chest', 'neck', 'upperArm*', 'foreArm*', 'hand*']) },
  { name: 'pants', sdf: pants, bounds: [[-0.3, 0.07, -0.2], [0.3, 1.11, 0.2]], step: 0.0165, bones: onlySide(['hips', 'spine', 'thigh*', 'shin*', 'foot*']) },
  { name: 'skin', sdf: skin, bounds: [[-0.4, 0.78, -0.14], [0.4, 1.86, 0.18]], step: 0.0125, bones: onlySide(['chest', 'neck', 'head', 'foreArm*', 'hand*']) },
  { name: 'hairShort', sdf: hairShort, bounds: [[-0.14, 1.58, -0.17], [0.14, 1.86, 0.14]], step: 0.0125, bones: onlySide(['head']) },
  { name: 'cap', sdf: cap, bounds: [[-0.15, 1.68, -0.16], [0.15, 1.88, 0.25]], step: 0.009, bones: onlySide(['head']) },
  { name: 'hairLong', sdf: hairLong, bounds: [[-0.15, 1.2, -0.24], [0.15, 1.88, 0.16]], step: 0.0145, bones: onlySide(['head', 'neck', 'chest']) },
  { name: 'shoe', sdf: shoeUpper, bounds: [[-0.19, 0.0, -0.2], [0.19, 0.24, 0.26]], step: 0.0125, bones: onlySide(['foot*', 'toe*']) },
  { name: 'midsole', sdf: midsole, bounds: [[-0.19, -0.012, -0.21], [0.19, 0.085, 0.25]], step: 0.011, bones: onlySide(['foot*', 'toe*']) },
  { name: 'outsole', sdf: outsole, bounds: [[-0.19, -0.02, -0.21], [0.19, 0.035, 0.25]], step: 0.0105, bones: onlySide(['foot*', 'toe*']) },
  { name: 'laces', sdf: laces, bounds: [[-0.16, 0.08, -0.05], [0.16, 0.19, 0.12]], step: 0.0072, bones: onlySide(['foot*', 'toe*']) },
]

const CORNERS = [[0, 0, 0], [1, 0, 0], [0, 1, 0], [1, 1, 0], [0, 0, 1], [1, 0, 1], [0, 1, 1], [1, 1, 1]]
const EDGES = [[0, 1], [2, 3], [4, 5], [6, 7], [0, 2], [1, 3], [4, 6], [5, 7], [0, 4], [1, 5], [2, 6], [3, 7]]

function surfaceNets(sdf, [low, high], h) {
  const nx = Math.ceil((high[0] - low[0]) / h) + 1
  const ny = Math.ceil((high[1] - low[1]) / h) + 1
  const nz = Math.ceil((high[2] - low[2]) / h) + 1
  const grid = new Float32Array(nx * ny * nz)
  const id = (i, j, k) => i + nx * (j + ny * k)
  for (let k = 0; k < nz; k++) for (let j = 0; j < ny; j++) for (let i = 0; i < nx; i++) {
    grid[id(i, j, k)] = sdf(low[0] + i * h, low[1] + j * h, low[2] + k * h)
  }
  const cells = new Int32Array(nx * ny * nz).fill(-1)
  const points = []
  const values = new Float32Array(8)
  for (let k = 0; k < nz - 1; k++) for (let j = 0; j < ny - 1; j++) for (let i = 0; i < nx - 1; i++) {
    let inside = 0
    for (let c = 0; c < 8; c++) {
      values[c] = grid[id(i + CORNERS[c][0], j + CORNERS[c][1], k + CORNERS[c][2])]
      if (values[c] < 0) inside++
    }
    if (inside === 0 || inside === 8) continue
    let sx = 0
    let sy = 0
    let sz = 0
    let count = 0
    for (const [a, b] of EDGES) {
      if (values[a] < 0 === values[b] < 0) continue
      const t = values[a] / (values[a] - values[b])
      sx += CORNERS[a][0] + t * (CORNERS[b][0] - CORNERS[a][0])
      sy += CORNERS[a][1] + t * (CORNERS[b][1] - CORNERS[a][1])
      sz += CORNERS[a][2] + t * (CORNERS[b][2] - CORNERS[a][2])
      count++
    }
    cells[id(i, j, k)] = points.length / 3
    points.push(low[0] + (i + sx / count) * h, low[1] + (j + sy / count) * h, low[2] + (k + sz / count) * h)
  }
  const indices = []
  const quad = (a, b, c, d, flip) => {
    if (a < 0 || b < 0 || c < 0 || d < 0) return
    if (flip) indices.push(a, c, b, a, d, c)
    else indices.push(a, b, c, a, c, d)
  }
  for (let k = 1; k < nz - 1; k++) for (let j = 1; j < ny - 1; j++) for (let i = 1; i < nx - 1; i++) {
    const v = grid[id(i, j, k)] < 0
    if (v !== grid[id(i + 1, j, k)] < 0) quad(cells[id(i, j - 1, k - 1)], cells[id(i, j, k - 1)], cells[id(i, j, k)], cells[id(i, j - 1, k)], !v)
    if (v !== grid[id(i, j + 1, k)] < 0) quad(cells[id(i - 1, j, k - 1)], cells[id(i - 1, j, k)], cells[id(i, j, k)], cells[id(i, j, k - 1)], !v)
    if (v !== grid[id(i, j, k + 1)] < 0) quad(cells[id(i - 1, j - 1, k)], cells[id(i, j - 1, k)], cells[id(i, j, k)], cells[id(i - 1, j, k)], !v)
  }

  // Settle each vertex onto the true surface and take its normal from the field, so shading stays smooth at any grid size.
  const normals = new Float32Array(points.length)
  const e = h * 0.3
  for (let n = 0; n < points.length; n += 3) {
    let x = points[n]
    let y = points[n + 1]
    let z = points[n + 2]
    let gx = 0
    let gy = 0
    let gz = 0
    for (let it = 0; it < 3; it++) {
      gx = (sdf(x + e, y, z) - sdf(x - e, y, z)) / (2 * e)
      gy = (sdf(x, y + e, z) - sdf(x, y - e, z)) / (2 * e)
      gz = (sdf(x, y, z + e) - sdf(x, y, z - e)) / (2 * e)
      const g2 = gx * gx + gy * gy + gz * gz
      if (g2 < 1e-8) break
      const d = sdf(x, y, z)
      const move = clamp(d / g2, -h, h)
      if (it < 2) {
        x -= gx * move
        y -= gy * move
        z -= gz * move
      }
    }
    const l = Math.hypot(gx, gy, gz) || 1
    points[n] = x
    points[n + 1] = y
    points[n + 2] = z
    normals[n] = gx / l
    normals[n + 1] = gy / l
    normals[n + 2] = gz / l
  }
  return { positions: Float32Array.from(points), normals, indices }
}

function segmentDistance(p, a, b) {
  const ab = [b[0] - a[0], b[1] - a[1], b[2] - a[2]]
  const ap = [p[0] - a[0], p[1] - a[1], p[2] - a[2]]
  const t = clamp((ap[0] * ab[0] + ap[1] * ab[1] + ap[2] * ab[2]) / (ab[0] * ab[0] + ab[1] * ab[1] + ab[2] * ab[2]), 0, 1)
  return Math.hypot(ap[0] - ab[0] * t, ap[1] - ab[1] * t, ap[2] - ab[2] * t)
}

function skinWeights(positions, allowed) {
  const count = positions.length / 3
  const joints = new Uint8Array(count * 4)
  const weights = new Uint8Array(count * 4)
  const blend = 0.075
  for (let v = 0; v < count; v++) {
    const p = [positions[v * 3], positions[v * 3 + 1], positions[v * 3 + 2]]
    const names = allowed(p[0])
    const nearest = new Map()
    for (const [name, a, b, r] of CAPSULES) {
      if (!names.includes(name)) continue
      const d = segmentDistance(p, a, b) - r
      nearest.set(name, Math.min(nearest.get(name) ?? Infinity, d))
    }
    const entries = [...nearest.entries()]
    const least = Math.min(...entries.map(([, d]) => d))
    const scored = entries
      .map(([name, d]) => [boneIndex.get(name), Math.max(0, 1 - (d - least) / blend) ** 2])
      .filter(([, w]) => w > 0.002)
      .sort((a, b) => b[1] - a[1])
      .slice(0, 4)
    const total = scored.reduce((sum, [, w]) => sum + w, 0)
    let used = 0
    scored.forEach(([bone, w], i) => {
      const byte = i === scored.length - 1 ? 255 - used : Math.round((w / total) * 255)
      joints[v * 4 + i] = bone
      weights[v * 4 + i] = byte
      used += byte
    })
  }
  return { joints, weights }
}

// ---------------------------------------------------------------------------
const header = { bones: BONES.map(([name, parent, position]) => ({ name, parent, position })), parts: [] }
const chunks = []
let offset = 0
const append = (typed) => {
  const bytes = new Uint8Array(typed.buffer, typed.byteOffset, typed.byteLength)
  const pad = (4 - (offset % 4)) % 4
  if (pad) {
    chunks.push(new Uint8Array(pad))
    offset += pad
  }
  const at = offset
  chunks.push(bytes)
  offset += bytes.length
  return at
}

let totalTriangles = 0
for (const part of PARTS) {
  const { positions, normals, indices } = surfaceNets(part.sdf, part.bounds, part.step)
  const { joints, weights } = skinWeights(positions, part.bones)
  const count = positions.length / 3
  const packedPosition = new Int16Array(count * 3)
  const packedNormal = new Int8Array(count * 3)
  for (let i = 0; i < count * 3; i++) {
    packedPosition[i] = Math.round(positions[i] * 16000)
    packedNormal[i] = Math.round(clamp(normals[i], -1, 1) * 127)
  }
  const index = new Uint16Array(indices)
  header.parts.push({
    name: part.name,
    vertices: count,
    triangles: indices.length / 3,
    position: append(packedPosition),
    normal: append(packedNormal),
    joints: append(joints),
    weights: append(weights),
    index: append(index),
  })
  totalTriangles += indices.length / 3
  console.log(`${part.name.padEnd(10)} ${String(count).padStart(6)} verts ${String(indices.length / 3).padStart(6)} tris`)
}

const json = new TextEncoder().encode(JSON.stringify(header))
const prefix = new Uint32Array([json.length])
const jsonPad = (4 - (json.length % 4)) % 4
const size = 4 + json.length + jsonPad + offset
const out = new Uint8Array(size)
out.set(new Uint8Array(prefix.buffer), 0)
out.set(json, 4)
let cursor = 4 + json.length + jsonPad
for (const chunk of chunks) {
  out.set(chunk, cursor)
  cursor += chunk.length
}
const target = resolve(root, 'src/world/person.bin')
mkdirSync(dirname(target), { recursive: true })
writeFileSync(target, out)
console.log(`person.bin ${(size / 1024).toFixed(0)} KB, ${totalTriangles} triangles`)
