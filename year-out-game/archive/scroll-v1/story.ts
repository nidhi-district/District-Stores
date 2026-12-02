import { monthStart, rupees, year } from './data'

export interface Print {
  /** A place from the atlas, or a named photo. */
  place?: string
  photo?: string
  label?: string
  note?: string
  /** Left and top, in percent of the screen. */
  x: number
  y: number
  /** Width, in percent of the screen. */
  w: number
  turn: number
  /** How far it travels while the chapter scrolls, in percent of the screen height. */
  drift: number
  ratio: string
}

/** Where the camera rests for a chapter. Eye and look are relative to `d`, the distance along the road. */
export interface Rig {
  d: number
  eye: [number, number, number]
  look: [number, number, number]
  fov: number
}

export interface Chapter {
  id: string
  /** Scroll length, in screen heights. */
  length: number
  month: number | null
  kicker?: string
  title?: string
  /** Counts up from zero as the chapter arrives. */
  count?: { to: number; format?: 'rupees'; after?: string; before?: string }
  line?: string
  color: string
  prints: Print[]
  rig: Rig
}

export const CHAPTERS: Chapter[] = [
  {
    id: 'hero',
    length: 1.1,
    month: null,
    color: '#dfff51',
    prints: [],
    rig: { d: 0, eye: [0, 62, 64], look: [0, 0, -110], fov: 46 },
  },
  {
    id: 'january',
    length: 1.5,
    month: 0,
    kicker: 'In 2026',
    count: { to: year.outings, before: 'You went out ', after: ' times' },
    line: 'Every plan put a place back on your map.',
    color: '#dfff51',
    prints: [],
    rig: { d: 66, eye: [-2.2, 7.2, 13.5], look: [0.5, 2.6, -13], fov: 52 },
  },
  {
    id: 'february',
    length: 1.9,
    month: 1,
    kicker: 'February',
    count: { to: year.tables, after: ' tables' },
    line: `${year.usualSpot} knows your order by now.`,
    color: '#ff9c86',
    prints: [
      { place: 'Bigg Chill Cafe', note: `${year.usualVisits} visits`, x: 7, y: 40, w: 62, turn: -3, drift: 12, ratio: '4 / 5' },
      { place: 'Zambar', x: 55, y: 31, w: 40, turn: 5, drift: 30, ratio: '1 / 1' },
      { place: 'Vellam', x: 50, y: 72, w: 45, turn: -4, drift: 22, ratio: '5 / 4' },
    ],
    rig: { d: 250, eye: [1.6, 4.6, 11], look: [-1.5, 6, -26], fov: 58 },
  },
  {
    id: 'march',
    length: 1.4,
    month: 2,
    kicker: 'March',
    title: 'Holi hai!',
    line: 'You wore white. Bold choice.',
    color: '#ff74c8',
    prints: [],
    rig: { d: 392, eye: [0, 3.6, 10], look: [0, 6.4, -30], fov: 60 },
  },
  {
    id: 'april',
    length: 1.9,
    month: 3,
    kicker: 'April',
    count: { to: year.movies, after: ' movies' },
    line: `${year.movieHours} hours in the dark. Always Row H, Seat 7.`,
    color: '#d3c4ff',
    prints: [
      { place: 'The Last Monsoon', x: 5, y: 32, w: 40, turn: -4, drift: 14, ratio: '264 / 312' },
      { place: 'Dilli After Dark', x: 56, y: 30, w: 39, turn: 4, drift: 26, ratio: '264 / 312' },
      { place: 'Monsoon Mixtape', x: 34, y: 46, w: 32, turn: 2, drift: 20, ratio: '264 / 312' },
    ],
    rig: { d: 522, eye: [-1, 7.4, 8], look: [4.4, 1.6, -18], fov: 60 },
  },
  {
    id: 'may',
    length: 1.8,
    month: 4,
    kicker: 'May',
    title: '44° outside',
    line: 'So you shopped in the AC. 11 times.',
    color: '#ffc45f',
    prints: [
      { place: 'Zara', x: 6, y: 37, w: 46, turn: -4, drift: 26, ratio: '4 / 5' },
      { place: 'Nicobar', x: 49, y: 44, w: 45, turn: 3, drift: 12, ratio: '4 / 5' },
      { place: 'Flying Machine', x: 13, y: 71, w: 40, turn: 4, drift: 24, ratio: '1 / 1' },
    ],
    rig: { d: 700, eye: [2, 4.8, 10], look: [-2, 7, -26], fov: 58 },
  },
  {
    id: 'june',
    length: 1.8,
    month: 5,
    kicker: 'June',
    count: { to: year.liveNights, after: ' nights live' },
    line: `${year.topEvent} was the loudest.`,
    color: '#ff86d8',
    prints: [
      { place: 'Neon Skies Live', x: 8, y: 38, w: 60, turn: 3, drift: 12, ratio: '4 / 5' },
      { place: 'Jazz Brunch', x: 54, y: 70, w: 41, turn: -5, drift: 26, ratio: '5 / 4' },
    ],
    rig: { d: 850, eye: [0, 4.2, 6], look: [0, 7.5, -40], fov: 62 },
  },
  {
    id: 'july',
    length: 1.7,
    month: 6,
    kicker: 'July',
    title: 'It poured',
    line: 'So you went ice skating.',
    color: '#8ff0ff',
    prints: [
      { place: 'iSKATE', x: 6, y: 42, w: 72, turn: -2, drift: 12, ratio: '16 / 10' },
      { place: 'Timezone', x: 48, y: 66, w: 46, turn: 4, drift: 26, ratio: '5 / 4' },
    ],
    rig: { d: 1000, eye: [-1.6, 4.4, 10], look: [1.2, 6, -28], fov: 58 },
  },
  {
    id: 'august',
    length: 1.7,
    month: 7,
    kicker: 'August',
    count: { to: year.hubVisits, after: ' hub visits' },
    line: `${year.hub} is basically your second home.`,
    color: '#ffb163',
    prints: [{ photo: 'hub_emporio', label: year.hub, note: `${year.hubVisits} visits`, x: 8, y: 42, w: 84, turn: -2, drift: 12, ratio: '1 / 1' }],
    rig: { d: 1150, eye: [0, 3.6, 8], look: [0, 9, -40], fov: 64 },
  },
  {
    id: 'september',
    length: 1.6,
    month: 8,
    kicker: 'September',
    title: `${year.plusOne} came along`,
    line: `${year.plusOneCount} plans together. Your most-booked plus-one.`,
    color: '#ff9fe0',
    prints: [],
    rig: { d: 1256, eye: [3.4, 3.4, 9], look: [-3.6, 2.8, -6], fov: 46 },
  },
  {
    id: 'october',
    length: 1.5,
    month: 9,
    kicker: 'October',
    count: { to: year.saved, format: 'rupees', after: ' saved' },
    line: `That’s about ${year.ticketsSaved} movie tickets.`,
    color: '#dfff51',
    prints: [],
    rig: { d: 1450, eye: [0, 6.4, 13], look: [0, 7, -20], fov: 60 },
  },
  {
    id: 'november',
    length: 1.8,
    month: 10,
    kicker: 'November',
    title: 'Happy Diwali',
    line: 'Your busiest month. 12 plans, zero sleep.',
    color: '#ffcb62',
    prints: [
      { place: 'The Velvet Lounge', x: 7, y: 40, w: 56, turn: -3, drift: 14, ratio: '5 / 4' },
      { place: 'The Drunken Botanist', x: 45, y: 62, w: 49, turn: 4, drift: 26, ratio: '5 / 4' },
    ],
    rig: { d: 1620, eye: [1.8, 4.2, 10], look: [-1.2, 8.5, -34], fov: 62 },
  },
  {
    id: 'december',
    length: 1.3,
    month: 11,
    kicker: 'December',
    title: 'Still wide open',
    line: 'The road’s clear. Where to next?',
    color: '#dfff51',
    prints: [],
    rig: { d: 1780, eye: [0, 5, 11], look: [0, 4.4, -30], fov: 56 },
  },
  {
    id: 'end',
    length: 1.2,
    month: 11,
    color: '#dfff51',
    prints: [],
    rig: { d: 1640, eye: [0, 66, 72], look: [0, 2, -130], fov: 48 },
  },
]

export const formatCount = (value: number, format?: 'rupees') =>
  format === 'rupees' ? rupees(value) : Math.round(value).toLocaleString('en-IN')

export const AANYA_STOP = monthStart(8) + 16
