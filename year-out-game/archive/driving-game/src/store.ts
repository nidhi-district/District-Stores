import { create } from 'zustand'

export type Phase = 'intro' | 'countdown' | 'play' | 'paused' | 'finale' | 'result'

export interface Callout {
  id: number
  kicker: string
  title: string
  line: string
  color: string
}

export interface Postcard {
  id: number
  memory: number
  note: string
}

interface GameState {
  phase: Phase
  month: number
  caught: number
  combo: number
  bestCombo: number
  hits: number
  count: number
  saved: number
  boosting: boolean
  muted: boolean
  callout: Callout | null
  toast: { id: number; text: string } | null
  postcard: Postcard | null
  /** Everywhere they went this run, most-visited first. */
  places: number[]
}

export const initialRun = {
  month: 0,
  caught: 0,
  combo: 0,
  bestCombo: 0,
  hits: 0,
  count: 3,
  saved: 0,
  boosting: false,
  callout: null,
  toast: null,
  postcard: null,
  places: [] as number[],
}

export const useGame = create<GameState>(() => ({
  phase: 'intro',
  muted: false,
  ...initialRun,
}))
