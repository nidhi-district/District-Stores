import * as THREE from 'three'
import type { Route } from './route'

/** Intro, the count, seven lines of business, savings, the final stub, then the look back. */
export const PAGES = 12
/** The final card. The page after it turns round to look back over every card on the road. */
export const LAST_CARD = 10
/** Metres of road between two cards. */
export const SPACING = 18
/** How far ahead of the camera a card rests when it fills the screen. */
export const REST = 7.6
/** Eye height. Cards rest centred on it, so the road never tilts. */
export const EYE = 2.65
const START = 4

/** Where the camera is along the road at a (fractional) page. Straight and linear: the pager does the easing. */
export const cameraS = (c: number) => START + THREE.MathUtils.clamp(c, 0, LAST_CARD) * SPACING
/** Where a page's card stands. */
export const cardS = (page: number) => cameraS(page) + REST
/** Which side of the road each page's set stands on. */
export const setSide = (page: number) => (page % 2 ? 1 : -1)

const VERTICAL_FOV = 50
/** The narrowest screen the card is framed for. Narrower screens widen the lens so the card keeps its full width. */
const FRAME_ASPECT = 0.47

const smooth = (from: number, to: number, t: number) => THREE.MathUtils.smoothstep(t, from, to)

/** Where the look back ends up: above and past the final card, facing back down the road. */
const BACK = { radius: 14, side: 2, height: 9, pitch: THREE.MathUtils.degToRad(-18), reach: 44 }

/**
 * A dolly down the middle of the road. It never turns, rolls or swings, until the very end, when it circles
 * round the final card and rises, so the whole year stands in a line behind it.
 */
export class CameraPath {
  private readonly eye = new THREE.Vector3()
  private readonly look = new THREE.Vector3()
  private readonly pivot = new THREE.Vector3()
  private readonly far = new THREE.Vector3()
  private readonly along = new THREE.Vector3()
  private readonly across = new THREE.Vector3()

  constructor(private readonly route: Route) {}

  apply(c: number, camera: THREE.PerspectiveCamera) {
    const s = cameraS(c)
    if (c <= LAST_CARD) {
      this.route.at(s, 0, EYE, this.eye)
      this.route.at(s + 30, 0, EYE, this.look)
    } else {
      // Circle round the final card, starting exactly where the dolly stopped, while rising above the road.
      const t = Math.min(c - LAST_CARD, 1)
      const end = cardS(LAST_CARD)
      const orbit = Math.PI * smooth(0.04, 0.96, t)
      const radius = REST + (BACK.radius - REST) * smooth(0, 1, t)
      this.route.at(end, 0, 0, this.pivot)
      this.route.tangent(end, this.along)
      this.across.set(-this.along.z, 0, this.along.x)
      this.eye
        .copy(this.pivot)
        .addScaledVector(this.along, -Math.cos(orbit) * radius)
        .addScaledVector(this.across, Math.sin(orbit) * radius * 0.55 + BACK.side * smooth(0.5, 1, t))
        .setY(EYE + (BACK.height - EYE) * smooth(0, 0.75, t))
      // Eyes on the card through the turn, then down the road it came along.
      this.route.at(end - BACK.reach + BACK.radius, 0, BACK.height - Math.tan(-BACK.pitch) * BACK.reach, this.far)
      this.look.copy(this.pivot).setY(EYE).lerp(this.far, smooth(0.6, 1, t))
    }
    camera.position.copy(this.eye)
    camera.up.set(0, 1, 0)
    camera.lookAt(this.look)
    const fit = camera.aspect < FRAME_ASPECT ? FRAME_ASPECT / camera.aspect : 1
    const fov = THREE.MathUtils.radToDeg(2 * Math.atan(Math.tan(THREE.MathUtils.degToRad(VERTICAL_FOV / 2)) * fit))
    if (Math.abs(fov - camera.fov) > 1e-3) {
      camera.fov = fov
      camera.updateProjectionMatrix()
    }
  }

  /** Half the visible height at the resting distance, in metres. */
  halfHeight(camera: THREE.PerspectiveCamera) {
    return REST * Math.tan(THREE.MathUtils.degToRad(camera.fov / 2))
  }
}
