import * as THREE from 'three'

/** The whole city is bent in the vertex shader, so a straight road reads as a rollercoaster over a tiny planet. */
export const bend = { value: new THREE.Vector2(0, 0.001) }

/** Everything past `front` is a pencil sketch. Scrolling moves the front up the road, so colour floods in behind it. */
export const ink = { front: { value: -60 }, amount: { value: 1 } }

export const bendGLSL = 'mvPosition.xy += vec2(uBend.x, -uBend.y) * mvPosition.z * mvPosition.z;'

const INK_VERTEX = `
  vec4 inkWorld = vec4(transformed, 1.0);
  #ifdef USE_INSTANCING
    inkWorld = instanceMatrix * inkWorld;
  #endif
  vInkD = -(modelMatrix * inkWorld).z;`

const INK_FRAGMENT = `
  float inkTone = dot(outgoingLight, vec3(0.3, 0.59, 0.11));
  vec3 inkColor = mix(vec3(0.15, 0.15, 0.19), vec3(0.86, 0.83, 0.76), smoothstep(0.02, 0.6, inkTone));
  outgoingLight = mix(outgoingLight, inkColor, smoothstep(uInkFront - 7.0, uInkFront + 26.0, vInkD) * uInkAmount);`

export interface Patch {
  key?: string
  uniforms?: Record<string, THREE.IUniform>
  vertHead?: string
  vertBody?: string
  fragHead?: string
  fragBody?: string
  /** Runs right after the base colour is known, in lit and unlit materials alike. */
  fragColor?: string
}

export function curved<T extends THREE.Material>(material: T, patch: Patch = {}): T {
  material.onBeforeCompile = (shader) => {
    Object.assign(shader.uniforms, { uBend: bend, uInkFront: ink.front, uInkAmount: ink.amount }, patch.uniforms)
    shader.vertexShader = `uniform vec2 uBend;\nvarying float vInkD;\n${patch.vertHead ?? ''}\n${shader.vertexShader}`
      .replace('#include <begin_vertex>', `#include <begin_vertex>\n${patch.vertBody ?? ''}`)
      .replace('#include <project_vertex>', `#include <project_vertex>\n${INK_VERTEX}\n${bendGLSL}\ngl_Position = projectionMatrix * mvPosition;`)
    shader.fragmentShader = `uniform float uInkFront, uInkAmount;\nvarying float vInkD;\n${patch.fragHead ?? ''}\n${shader.fragmentShader}`
      .replace('#include <color_fragment>', `#include <color_fragment>\n${patch.fragColor ?? ''}`)
      .replace('#include <emissivemap_fragment>', `#include <emissivemap_fragment>\n${patch.fragBody ?? ''}`)
      .replace('#include <opaque_fragment>', `${INK_FRAGMENT}\n#include <opaque_fragment>`)
  }
  material.customProgramCacheKey = () => `curved-${patch.key ?? 'plain'}`
  return material
}
