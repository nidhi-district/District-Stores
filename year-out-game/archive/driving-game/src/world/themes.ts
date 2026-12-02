import * as THREE from 'three'

export interface Theme {
  top: string
  mid: string
  low: string
  fog: string
  windowA: string
  windowB: string
  accent: string
  sun: string
  building: string
  /** How many windows are dark, 0 to 1. */
  dark: number
  light: number
  wet: number
  rain: number
}

/** Twelve soft, matte skies for twelve months of Delhi. */
export const THEMES: Theme[] = [
  { top: '#6f86b8', mid: '#a7b8d6', low: '#e6dfe2', fog: '#c6ccdc', windowA: '#ffe2ae', windowB: '#3f557f', accent: '#34507f', sun: '#fff7ea', building: '#8d9bb8', dark: 0.86, light: 1.08, wet: 0.1, rain: 0 },
  { top: '#b06d8c', mid: '#e0a3a5', low: '#f8dcc6', fog: '#eabfb4', windowA: '#ffe6bd', windowB: '#6c4560', accent: '#b5473f', sun: '#fff4e2', building: '#c58e8c', dark: 0.84, light: 1.08, wet: 0, rain: 0 },
  { top: '#5aa7e6', mid: '#a3d3f0', low: '#fdeecb', fog: '#cfe5ef', windowA: '#fff2c9', windowB: '#3e6d95', accent: '#d9367f', sun: '#fffbe9', building: '#e2b98f', dark: 0.92, light: 1.2, wet: 0, rain: 0 },
  { top: '#2a2c63', mid: '#4b4a8f', low: '#8d7fc0', fog: '#5f5a9c', windowA: '#ffd98f', windowB: '#262a5b', accent: '#4a30d8', sun: '#f2ecff', building: '#55558f', dark: 0.66, light: 0.86, wet: 0.1, rain: 0 },
  { top: '#e38b5a', mid: '#f4b77c', low: '#fde3ad', fog: '#f5cb96', windowA: '#fff0c4', windowB: '#8b5740', accent: '#c75a26', sun: '#fff6d9', building: '#d9976d', dark: 0.92, light: 1.16, wet: 0, rain: 0 },
  { top: '#2c1e58', mid: '#67407f', low: '#c87a96', fog: '#7c5288', windowA: '#ffd2a8', windowB: '#2d2150', accent: '#c02f7e', sun: '#ffe6e0', building: '#5f4579', dark: 0.62, light: 0.88, wet: 0.15, rain: 0 },
  { top: '#54707e', mid: '#7f9aa4', low: '#b9cbcc', fog: '#92a9ae', windowA: '#ffe4ad', windowB: '#2f4852', accent: '#1f6d7d', sun: '#e6f0f1', building: '#6d8892', dark: 0.72, light: 0.96, wet: 0.8, rain: 1 },
  { top: '#3f8fe0', mid: '#8ec9f0', low: '#fff1cf', fog: '#c5e2f0', windowA: '#fff3cf', windowB: '#3b6c98', accent: '#e87a14', sun: '#fffcec', building: '#d8c9ad', dark: 0.94, light: 1.22, wet: 0, rain: 0 },
  { top: '#7a6aa8', mid: '#c698a8', low: '#fbd6a3', fog: '#dcb0a4', windowA: '#ffe6b4', windowB: '#5a4670', accent: '#b0417f', sun: '#fff2d6', building: '#a78aa0', dark: 0.82, light: 1.04, wet: 0, rain: 0 },
  { top: '#2e7f71', mid: '#73b89a', low: '#e8efb8', fog: '#a9d3ae', windowA: '#fff4c2', windowB: '#245a50', accent: '#17695b', sun: '#fbffe2', building: '#6fa58f', dark: 0.86, light: 1.08, wet: 0, rain: 0 },
  { top: '#1e1845', mid: '#4f2f6d', low: '#e58a4e', fog: '#6f4270', windowA: '#ffc766', windowB: '#2a1f4d', accent: '#cf6a14', sun: '#ffe8c0', building: '#4e3a6c', dark: 0.5, light: 0.84, wet: 0.1, rain: 0 },
  { top: '#141c45', mid: '#2e3a78', low: '#7f83c8', fog: '#454d8d', windowA: '#ffe2ae', windowB: '#1e2652', accent: '#3a35a8', sun: '#f2f3ff', building: '#3f4a80', dark: 0.7, light: 0.82, wet: 0.05, rain: 0 },
]

export class LiveTheme {
  top = new THREE.Color()
  mid = new THREE.Color()
  low = new THREE.Color()
  fog = new THREE.Color()
  windowA = new THREE.Color()
  windowB = new THREE.Color()
  accent = new THREE.Color()
  sun = new THREE.Color()
  building = new THREE.Color()
  dark = 0.5
  light = 1
  wet = 0
  rain = 0

  private a = new THREE.Color()
  private b = new THREE.Color()

  /** `position` runs from 0 (January) to 11 (December); each month holds, then crossfades into the next. */
  set(position: number) {
    const index = Math.min(Math.floor(position), THEMES.length - 1)
    const next = THEMES[Math.min(index + 1, THEMES.length - 1)]
    const from = THEMES[index]
    const fraction = THREE.MathUtils.smoothstep(position - index, 0.72, 1)
    const colors = ['top', 'mid', 'low', 'fog', 'windowA', 'windowB', 'accent', 'sun', 'building'] as const
    colors.forEach((key) => {
      this.a.set(from[key])
      this.b.set(next[key])
      this[key].copy(this.a).lerp(this.b, fraction)
    })
    this.dark = THREE.MathUtils.lerp(from.dark, next.dark, fraction)
    this.light = THREE.MathUtils.lerp(from.light, next.light, fraction)
    this.wet = THREE.MathUtils.lerp(from.wet, next.wet, fraction)
    this.rain = THREE.MathUtils.lerp(from.rain, next.rain, fraction)
  }
}
