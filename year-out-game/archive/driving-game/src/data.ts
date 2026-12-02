import { MEMORIES } from './atlas'

export interface Vertical {
  name: string
  count: number
  color: string
}

export interface YearData {
  name: string
  year: string
  outings: number
  tables: number
  movies: number
  movieHours: number
  liveNights: number
  usualSpot: string
  usualVisits: number
  topEvent: string
  hub: string
  hubVisits: number
  plusOne: string
  plusOneCount: number
  saved: number
  ticketsSaved: number
  persona: string
  percentile: number
  city: string
  link: string
  mix: Vertical[]
  months: (number | null)[]
}

interface NativeBridge {
  postMessage(message: unknown): void
}

declare global {
  interface Window {
    __YEAR_OUT__?: Partial<YearData>
    __YEAR_OUT_DEBUG__?: { auto?: boolean; seek?: number; start?: boolean; advance?: number }
    __yearOutPause?: () => void
    webkit?: { messageHandlers?: { yearOut?: NativeBridge } }
  }
}

const sample: YearData = {
  name: 'Nidhi',
  year: '2026',
  outings: 87,
  tables: 38,
  movies: 21,
  movieHours: 47,
  liveNights: 9,
  usualSpot: 'Bigg Chill Cafe',
  usualVisits: 9,
  topEvent: 'Neon Skies Live',
  hub: 'DLF Emporio',
  hubVisits: 14,
  plusOne: 'Aanya',
  plusOneCount: 23,
  saved: 18420,
  ticketsSaved: 46,
  persona: 'The Plan Maker',
  percentile: 6,
  city: 'Delhi NCR',
  link: 'https://www.district.in',
  mix: [
    { name: 'Dining', count: 38, color: '#ff6f59' },
    { name: 'Movies', count: 21, color: '#8f6bff' },
    { name: 'Stores', count: 11, color: '#3fe0d0' },
    { name: 'Events', count: 9, color: '#ffc23d' },
    { name: 'Activities', count: 5, color: '#ff6fd0' },
    { name: 'Play', count: 3, color: '#62f58f' },
  ],
  months: [5, 6, 7, 8, 6, 7, 9, 8, 10, 9, 12, null],
}

export const year: YearData = { ...sample, ...window.__YEAR_OUT__ }
export const native = () => window.webkit?.messageHandlers?.yearOut

const query = new URLSearchParams(window.location.search)
const injected = window.__YEAR_OUT_DEBUG__ ?? {}
export const debug = {
  auto: injected.auto ?? query.has('auto'),
  seek: injected.seek ?? Number(query.get('seek') ?? 0),
  start: injected.start ?? query.has('start'),
  advance: injected.advance ?? Number(query.get('advance') ?? 0),
}

export const rupees = (value: number) => `₹${Math.round(value).toLocaleString('en-IN')}`

export const MONTHS = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December']
export const LANE = 2.6
export const MONTH_LENGTH = 150
export const ROAD_START = 46
export const ROAD_END = ROAD_START + MONTH_LENGTH * 12
export const monthStart = (month: number) => ROAD_START + month * MONTH_LENGTH
const VENUE_AHEAD = 27
const VENUE_GAP = 24

export type ObstacleKind = 'couch' | 'cow' | 'monday' | 'cones'

export interface TicketSpot {
  lane: number
  d: number
  lift: number
  color: string
  vertical: string
  month: number
  /** Which photo or poster this plan shows. */
  memory: number
  /** The side of the street its place stands on, and how far along. */
  side: -1 | 1
  venue: number
}

export interface ObstacleSpot {
  kind: ObstacleKind
  lane: number
  d: number
}

function random(seed: number) {
  let s = seed >>> 0
  return () => {
    s = (s + 0x6d2b79f5) >>> 0
    let t = Math.imul(s ^ (s >>> 15), 1 | s)
    t ^= t + Math.imul(t ^ (t >>> 7), 61 | t)
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296
  }
}

/** The year becomes the road: every ticket is one real plan, in the month it happened. */
export function buildLevel(data: YearData) {
  const r = random(2026)
  const pool = data.mix.flatMap((vertical) => {
    const places = MEMORIES.map((memory, index) => ({ memory, index })).filter(({ memory }) => memory.vertical === vertical.name)
    const usual = places.find(({ memory }) => memory.name === data.usualSpot)
    const others = usual ? places.filter((place) => place !== usual) : places
    return Array.from({ length: vertical.count }, (_, n) => {
      // Their usual really does turn up as many times as they went.
      const place = usual && n < data.usualVisits ? usual : others[n % Math.max(others.length, 1)]
      return { ...vertical, memory: place?.index ?? 0 }
    })
  })
  for (let i = pool.length - 1; i > 0; i--) {
    const j = Math.floor(r() * (i + 1))
    ;[pool[i], pool[j]] = [pool[j], pool[i]]
  }

  const tickets: TicketSpot[] = []
  const obstacles: ObstacleSpot[] = []
  let drawn = 0

  data.months.forEach((count, month) => {
    if (!count) return
    const start = monthStart(month) + 24
    const span = MONTH_LENGTH - 42
    const groups: number[] = []
    for (let left = count; left > 0; ) {
      const size = Math.min(left, 2 + Math.floor(r() * 3))
      groups.push(size)
      left -= size
    }
    const step = span / groups.length

    groups.forEach((size, group) => {
      const from = start + group * step
      const gap = Math.min(5.8, (step - 8) / Math.max(size - 1, 1))
      let lane = Math.floor(r() * 3) - 1
      const firstLane = lane
      const shape = r()
      const hop = size >= 3 && month >= 1 && shape > 0.68
      const hopIndex = Math.floor(size / 2)

      for (let i = 0; i < size; i++) {
        if (shape < 0.34 && i > 0 && i % 2 === 0) {
          const options = [lane - 1, lane + 1].filter((value) => Math.abs(value) <= 1)
          lane = options[Math.floor(r() * options.length)]
        }
        const vertical = pool[drawn++ % pool.length]
        const d = from + i * gap
        const lifted = hop && i === hopIndex
        tickets.push({ lane, d, lift: lifted ? 2.1 : 0, color: vertical.color, vertical: vertical.name, month, memory: vertical.memory, side: 1, venue: d })
        if (lifted) obstacles.push({ kind: 'couch', lane, d })
      }

      // Things that keep you home, always leaving the group's own lane open.
      const blockers = [-1, 0, 1].filter((value) => value !== firstLane)
      const blocked = month < 3 ? 1 : r() > 0.45 ? 2 : 1
      const kinds: ObstacleKind[] = month < 2 ? ['couch', 'cones'] : ['couch', 'cow', 'monday', 'cones']
      for (let i = 0; i < blocked; i++) {
        const at = blockers.splice(Math.floor(r() * blockers.length), 1)[0]
        obstacles.push({ kind: kinds[Math.floor(r() * kinds.length)], lane: at, d: from - 2.5 })
      }
    })
  })

  tickets.sort((a, b) => a.d - b.d)
  obstacles.sort((a, b) => a.d - b.d)

  // Each plan's place stands just up the road from its ticket, so it colours in right in front of you.
  const nextFree: Record<string, number> = { '-1': 0, '1': 0 }
  tickets.forEach((ticket, index) => {
    const wanted = ticket.d + VENUE_AHEAD
    const preferred: -1 | 1 = ticket.lane === 0 ? (index % 2 ? 1 : -1) : (ticket.lane as -1 | 1)
    const other = -preferred as -1 | 1
    const side = nextFree[preferred] <= wanted + 5 || nextFree[preferred] <= nextFree[other] ? preferred : other
    ticket.side = side
    ticket.venue = Math.max(wanted, nextFree[side])
    nextFree[side] = ticket.venue + VENUE_GAP
  })
  return { tickets, obstacles }
}

export function rankFor(caught: number, total: number) {
  const share = total ? caught / total : 0
  if (share === 1) return { title: 'Never Cancelled', line: 'Every single plan. Your calendar is scared of you.' }
  if (share >= 0.8) return { title: year.persona, line: 'If there’s a group chat, you’re the one who booked.' }
  if (share >= 0.5) return { title: 'Fashionably Late', line: 'You got there. Eventually. With snacks.' }
  return { title: 'Couch Survivor', line: 'The sofa almost won. Run it back.' }
}
