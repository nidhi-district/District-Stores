import { Canvas, useFrame, useThree } from '@react-three/fiber'
import { useEffect, useRef } from 'react'
import * as THREE from 'three'
import { director } from './director'
import { Journey } from './world/Journey'

function World({ onReady }: { onReady: () => void }) {
  const { scene, camera, gl, size, viewport, setDpr } = useThree()
  const journey = useRef<Journey | null>(null)
  const frames = useRef({ time: 0, count: 0, dpr: Math.min(window.devicePixelRatio, 2) })

  // Built once, after mounting, so a discarded render can never add a second world to the scene.
  useEffect(() => {
    if (journey.current) return
    journey.current = new Journey(scene, camera as THREE.PerspectiveCamera, gl)
    onReady()
  }, [scene, camera, gl, onReady])

  useEffect(() => {
    scene.userData.drawingHeight = size.height * viewport.dpr
  }, [scene, size.height, viewport.dpr])

  useFrame((_, delta) => {
    director.update(Math.min(delta, 0.05))
    journey.current?.update(delta, director.u)
    // Keeps scrolling smooth on older phones by trading a little sharpness.
    const stats = frames.current
    stats.time += delta
    stats.count++
    if (stats.time > 2) {
      const fps = stats.count / stats.time
      if (fps < 42 && stats.dpr > 1) {
        stats.dpr = Math.max(stats.dpr - 0.25, 1)
        setDpr(stats.dpr)
      }
      stats.time = 0
      stats.count = 0
    }
  })
  return null
}

export function Stage({ onReady }: { onReady: () => void }) {
  return (
    <Canvas
      dpr={[1, 2]}
      camera={{ fov: 46, near: 0.1, far: 1500, position: [0, 62, 64] }}
      gl={{ antialias: true, stencil: false, powerPreference: 'high-performance', preserveDrawingBuffer: true }}
      onCreated={({ gl }) => {
        // Neutral keeps photos and paint their true colour.
        gl.toneMapping = THREE.NeutralToneMapping
        gl.toneMappingExposure = 1
      }}
      style={{ position: 'fixed', inset: 0, width: '100%', height: '100svh', pointerEvents: 'none' }}
    >
      <World onReady={onReady} />
    </Canvas>
  )
}
