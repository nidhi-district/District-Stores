export type PosterName = 'doraemon' | 'monsoon' | 'mixtape' | 'dilli'

export interface Pick {
  name: string
  photo?: string
  poster?: PosterName
}

/** An Apple Music track, played as its official 30-second preview. Title and artist come back from Apple. */
export interface Track {
  id: number
  label: string
}

export type LineId = 'dining' | 'movies' | 'events' | 'comedy' | 'shopping' | 'salons' | 'play'

export interface Line {
  id: LineId
  label: string
  count: number
  noun: string
  saved: number
  hero: Pick & { note: string }
  picks: Pick[]
  offer: { title: string; where: string }
  track?: Track
}

interface NativeBridge {
  postMessage(message: unknown): void
}

declare global {
  interface Window {
    __YEAR_OUT__?: { name?: string; year?: string; link?: string }
    __YEAR_OUT_DEBUG__?: { page?: number }
    __yearOutPause?: () => void
    __yearOutMusic?: (state: { playing: boolean; title?: string; artist?: string }) => void
    webkit?: { messageHandlers?: { yearOut?: NativeBridge } }
  }
}

export const native = () => window.webkit?.messageHandlers?.yearOut

/** Sample year for the prototype. Counts add up to `outings`, savings add up to `saved`. */
export const LINES: Line[] = [
  {
    id: 'dining',
    label: 'Dining',
    count: 38,
    noun: 'Tables booked',
    saved: 9840,
    hero: { name: 'Bigg Chill Cafe', note: 'Your usual · 9 visits', photo: 'hub_place_bigchill' },
    picks: [
      { name: 'Zambar', photo: 'hub_place_zambar' },
      { name: 'Vellam', photo: 'hub_place_vellam' },
      { name: 'The Potbelly', photo: 'hub_place_potbelly' },
    ],
    offer: { title: 'Flat 20% OFF', where: 'The Potbelly Divine' },
  },
  {
    id: 'movies',
    label: 'Movies',
    count: 21,
    noun: 'Movies watched',
    saved: 2760,
    hero: { name: 'Doraemon', note: 'Your most-rewatched', poster: 'doraemon' },
    picks: [
      { name: 'The Last Monsoon', poster: 'monsoon' },
      { name: 'Monsoon Mixtape', poster: 'mixtape' },
      { name: 'Dilli After Dark', poster: 'dilli' },
    ],
    offer: { title: 'Buy 1 Get 1', where: 'PVR Select Citywalk' },
    track: { id: 1608670992, label: 'Doraemon' },
  },
  {
    id: 'events',
    label: 'Events',
    count: 9,
    noun: 'Nights live',
    saved: 1420,
    hero: { name: 'Shakira', note: 'Your biggest night', photo: 'pf_comm_shakira' },
    picks: [
      { name: 'Lollapalooza', photo: 'pf_comm_lolla' },
      { name: 'Rolling Loud', photo: 'pf_comm_rollingloud' },
      { name: 'Sunday Flea', photo: 'hub_fly_flea' },
    ],
    offer: { title: 'Early bird ₹500 OFF', where: 'Lollapalooza India' },
    track: { id: 371784883, label: 'Shakira' },
  },
  {
    id: 'comedy',
    label: 'Comedy',
    count: 4,
    noun: 'Shows, zero regrets',
    saved: 480,
    hero: { name: 'Samay Raina', note: 'Still Alive', photo: 'pf_comm_samay' },
    picks: [
      { name: 'Jazz Brunch', photo: 'hub_fly_brunch' },
      { name: 'The Velvet', photo: 'hub_place_velvet' },
      { name: 'The Brook', photo: 'hub_place_brook' },
    ],
    offer: { title: 'Flat ₹150 OFF', where: 'Your first comedy night' },
  },
  {
    id: 'shopping',
    label: 'Shopping',
    count: 7,
    noun: 'Store runs',
    saved: 2340,
    hero: { name: 'Nicobar', note: 'Your go-to store', photo: 'rack_nicobar_kaftan' },
    picks: [
      { name: 'Zara', photo: 'rack_zara_dress' },
      { name: 'Flying Machine', photo: 'sdp_store_flying_machine' },
      { name: 'Snitch', photo: 'sdp_store_snitch' },
    ],
    offer: { title: 'Flat ₹700 OFF', where: 'Nicobar' },
  },
  {
    id: 'salons',
    label: 'Salons',
    count: 3,
    noun: 'Glow-ups',
    saved: 760,
    hero: { name: 'Geetanjali Salon', note: 'Your regular chair', photo: 'hub_place_geetanjali' },
    picks: [
      { name: 'Tony & Guy', photo: 'hub_place_toni' },
      { name: 'Geetanjali', photo: 'hub_place_geetanjali' },
    ],
    offer: { title: 'Flat 25% OFF', where: 'Tony & Guy' },
  },
  {
    id: 'play',
    label: 'Play',
    count: 5,
    noun: 'Games and outings',
    saved: 820,
    hero: { name: 'iSKATE', note: 'You stayed upright. Mostly.', photo: 'hub_fly_iskate' },
    picks: [
      { name: 'Smaash', photo: 'hub_rail_smaash' },
      { name: 'Timezone', photo: 'hub_rail_timezone' },
      { name: 'Turf Night', photo: 'hub_buzz_lawns' },
    ],
    offer: { title: 'Flat 20% OFF', where: 'Smaash' },
  },
]

export const year = {
  name: window.__YEAR_OUT__?.name ?? 'Nidhi',
  year: window.__YEAR_OUT__?.year ?? '2026',
  link: window.__YEAR_OUT__?.link ?? 'https://www.district.in',
  persona: 'The Plan Maker',
  outings: LINES.reduce((sum, line) => sum + line.count, 0),
  saved: LINES.reduce((sum, line) => sum + line.saved, 0),
}

export const rupees = (value: number) => `₹${Math.round(value).toLocaleString('en-IN')}`

const query = new URLSearchParams(window.location.search)
/** Debug only: opens on a given page of the journey. */
export const debugPage = window.__YEAR_OUT_DEBUG__?.page ?? (query.has('page') ? Number(query.get('page')) : null)
