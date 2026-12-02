import * as THREE from 'three'

/** The whole city is bent in the vertex shader, so a straight road reads as a rollercoaster over a tiny planet. */
export const bend = { value: new THREE.Vector2(0, 0.001) }

export const bendGLSL = 'mvPosition.xy += vec2(uBend.x, -uBend.y) * mvPosition.z * mvPosition.z;'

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
    Object.assign(shader.uniforms, { uBend: bend }, patch.uniforms)
    shader.vertexShader = `uniform vec2 uBend;\n${patch.vertHead ?? ''}\n${shader.vertexShader}`
      .replace('#include <begin_vertex>', `#include <begin_vertex>\n${patch.vertBody ?? ''}`)
      .replace('#include <project_vertex>', `#include <project_vertex>\n${bendGLSL}\ngl_Position = projectionMatrix * mvPosition;`)
    if (patch.fragHead || patch.fragBody || patch.fragColor) {
      shader.fragmentShader = `${patch.fragHead ?? ''}\n${shader.fragmentShader}`
        .replace('#include <color_fragment>', `#include <color_fragment>\n${patch.fragColor ?? ''}`)
        .replace('#include <emissivemap_fragment>', `#include <emissivemap_fragment>\n${patch.fragBody ?? ''}`)
    }
  }
  material.customProgramCacheKey = () => `curved-${patch.key ?? 'plain'}`
  return material
}
