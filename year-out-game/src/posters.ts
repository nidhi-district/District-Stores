import { LINES, type Line, type Pick, type PosterName, rupees, year } from './data'
import { D } from './world/palette'

const photos = import.meta.glob('./photos/*.jpg', { eager: true, query: '?url', import: 'default' }) as Record<string, string>
const images = new Map<string, HTMLImageElement>()

function load(name: string) {
  const source = photos[`./photos/${name}.jpg`]
  if (!source) return Promise.resolve()
  return new Promise<void>((resolve) => {
    const image = new Image()
    image.onload = () => {
      images.set(name, image)
      resolve()
    }
    image.onerror = () => resolve()
    image.src = source
  })
}

export async function loadPhotos() {
  const names = new Set<string>()
  names.add('plan_concert_hero')
  LINES.forEach((line) => [line.hero, ...line.picks].forEach((pick) => pick.photo && names.add(pick.photo)))
  await Promise.all([...names].map(load))
}

export const photo = (name: string) => images.get(name)

type Ctx = CanvasRenderingContext2D

export function cover(c: Ctx, image: CanvasImageSource & { width: number; height: number }, x: number, y: number, w: number, h: number, focusY = 0.5) {
  const scale = Math.max(w / image.width, h / image.height)
  const sw = w / scale
  const sh = h / scale
  c.drawImage(image, (image.width - sw) / 2, (image.height - sh) * focusY, sw, sh, x, y, w, h)
}

function title(c: Ctx, lines: string[], w: number, bottom: number, size: number, color: string) {
  c.fillStyle = color
  c.textAlign = 'center'
  c.textBaseline = 'alphabetic'
  c.font = `${size}px Anton`
  lines.forEach((line, index) => c.fillText(line.toUpperCase(), w / 2, bottom - (lines.length - 1 - index) * size * 1.08))
}

const POSTERS: Record<PosterName, (c: Ctx, w: number, h: number) => void> = {
  doraemon(c, w, h) {
    c.fillStyle = D.deep
    c.fillRect(0, 0, w, h)
    // An abstract pocket-and-bell motif: no character art.
    const portrait = h > w
    const u = Math.min(w, h)
    const cy = h * (portrait ? 0.4 : 0.44)
    c.fillStyle = D.purple
    c.beginPath()
    c.arc(w / 2, cy, u * 0.3, 0, Math.PI * 2)
    c.fill()
    c.strokeStyle = D.lilac
    c.lineWidth = u * 0.012
    for (let i = 1; i <= 3; i++) {
      c.beginPath()
      c.arc(w / 2, cy, u * (0.3 + i * 0.075), 0, Math.PI * 2)
      c.globalAlpha = 0.46 - i * 0.12
      c.stroke()
    }
    c.globalAlpha = 1
    c.fillStyle = D.text
    c.beginPath()
    c.arc(w / 2, cy, u * 0.09, 0, Math.PI * 2)
    c.fill()
    c.fillStyle = D.deep
    c.fillRect(w / 2 - u * 0.09, cy - u * 0.012, u * 0.18, u * 0.024)
    c.beginPath()
    c.arc(w / 2, cy + u * 0.035, u * 0.016, 0, Math.PI * 2)
    c.fill()
    if (portrait) title(c, ['Doraemon'], w, h - h * 0.08, h * 0.15, D.text)
  },
  monsoon(c, w, h) {
    const sky = c.createLinearGradient(0, 0, 0, h)
    sky.addColorStop(0, '#26335f')
    sky.addColorStop(0.62, '#c9705e')
    sky.addColorStop(1, '#f2b077')
    c.fillStyle = sky
    c.fillRect(0, 0, w, h)
    c.fillStyle = '#f9dfb7'
    c.beginPath()
    c.arc(w * 0.68, h * 0.34, w * 0.13, 0, Math.PI * 2)
    c.fill()
    ;[['#3b3a63', 0.62], ['#272749', 0.72]].forEach(([color, y], layer) => {
      c.fillStyle = color as string
      c.beginPath()
      c.moveTo(0, h)
      for (let x = 0; x <= w; x += 6) c.lineTo(x, h * (y as number) + Math.sin((x / w) * 8 + layer * 2) * h * 0.05)
      c.lineTo(w, h)
      c.fill()
    })
    title(c, ['The Last', 'Monsoon'], w, h - h * 0.06, h * 0.145, '#fff6e6')
  },
  mixtape(c, w, h) {
    c.fillStyle = '#ff6f91'
    c.fillRect(0, 0, w, h)
    c.fillStyle = '#2a1733'
    c.beginPath()
    c.roundRect(w * 0.1, h * 0.28, w * 0.8, h * 0.44, w * 0.05)
    c.fill()
    c.fillStyle = '#ffe9c9'
    c.beginPath()
    c.roundRect(w * 0.15, h * 0.32, w * 0.7, h * 0.23, w * 0.02)
    c.fill()
    c.fillStyle = '#2a1733'
    c.beginPath()
    c.roundRect(w * 0.26, h * 0.39, w * 0.48, h * 0.1, h * 0.05)
    c.fill()
    for (const x of [0.35, 0.65]) {
      c.fillStyle = '#ffe9c9'
      c.beginPath()
      c.arc(w * x, h * 0.44, w * 0.04, 0, Math.PI * 2)
      c.fill()
    }
    title(c, ['Monsoon'], w, h * 0.2, h * 0.145, '#2a1733')
    title(c, ['Mixtape'], w, h - h * 0.08, h * 0.17, '#2a1733')
  },
  dilli(c, w, h) {
    c.fillStyle = '#151b45'
    c.fillRect(0, 0, w, h)
    c.fillStyle = '#ffe9b8'
    c.beginPath()
    c.arc(w * 0.5, h * 0.33, w * 0.22, 0, Math.PI * 2)
    c.fill()
    c.fillStyle = '#151b45'
    c.beginPath()
    c.arc(w * 0.57, h * 0.3, w * 0.2, 0, Math.PI * 2)
    c.fill()
    c.fillStyle = '#0a0d29'
    const base = h * 0.72
    c.fillRect(0, base, w, h - base)
    c.beginPath()
    c.arc(w * 0.5, base, w * 0.17, Math.PI, 0)
    c.fill()
    for (const x of [w * 0.16, w * 0.84]) {
      c.fillRect(x - w * 0.04, base - h * 0.3, w * 0.08, h * 0.3)
      c.beginPath()
      c.arc(x, base - h * 0.3, w * 0.04, Math.PI, 0)
      c.fill()
    }
    title(c, ['Dilli', 'After Dark'], w, h - h * 0.05, h * 0.118, '#ffe9b8')
  },
}

/** Draws a pick's photo or poster into a rounded frame. */
export function drawPick(c: Ctx, pick: Pick, x: number, y: number, w: number, h: number, radius: number, focusY = 0.5) {
  c.save()
  c.beginPath()
  c.roundRect(x, y, w, h, radius)
  c.clip()
  c.fillStyle = D.raised
  c.fillRect(x, y, w, h)
  const image = pick.photo ? images.get(pick.photo) : undefined
  if (image) {
    cover(c, image, x, y, w, h, focusY)
  } else if (pick.poster) {
    c.translate(x, y)
    POSTERS[pick.poster](c, w, h)
  }
  c.restore()
}

function fitText(c: Ctx, text: string, font: (size: number) => string, size: number, maxWidth: number) {
  let current = size
  c.font = font(current)
  while (c.measureText(text).width > maxWidth && current > 18) {
    current -= 2
    c.font = font(current)
  }
  return current
}

export const POSTER = { w: 1080, h: 1610, tear: 1302, margin: 62 }

/** Where the rolling number sits on a ticket, in poster pixels. */
export interface CounterSlot {
  x: number
  y: number
  digitW: number
  digitH: number
  digits: number
  comma: boolean
}

const anton = (size: number) => `${size}px Anton`
const viet = (weight: number) => (size: number) => `${weight} ${size}px "Be Vietnam Pro"`

function base(c: Ctx, label: string) {
  const { w, h, margin } = POSTER
  c.fillStyle = D.surface
  c.fillRect(0, 0, w, h)
  const wash = c.createLinearGradient(0, 0, 0, 560)
  wash.addColorStop(0, D.deep)
  wash.addColorStop(1, D.surface)
  c.fillStyle = wash
  c.fillRect(0, 0, w, 560)

  c.textBaseline = 'alphabetic'
  c.textAlign = 'left'
  c.fillStyle = D.lilac
  c.font = viet(700)(40)
  c.fillText(label.toUpperCase(), margin, 92)
  c.textAlign = 'right'
  c.fillStyle = D.muted
  c.font = viet(600)(36)
  c.fillText(year.year, w - margin, 92)
  c.textAlign = 'left'
}

function perforation(c: Ctx) {
  const { w, tear, margin } = POSTER
  c.strokeStyle = D.faint
  c.lineWidth = 5
  c.lineCap = 'round'
  c.setLineDash([1, 18])
  c.beginPath()
  c.moveTo(margin, tear)
  c.lineTo(w - margin, tear)
  c.stroke()
  c.setLineDash([])
}

function stub(c: Ctx, smallLeft: string, bigLeft: string, lineLeft: string, smallRight: string, bigRight: string) {
  const { w, tear, margin } = POSTER
  c.textAlign = 'left'
  c.fillStyle = D.muted
  c.font = viet(600)(32)
  c.fillText(smallLeft.toUpperCase(), margin, tear + 66)
  const leftWidth = w - margin * 2 - 330
  fitText(c, bigLeft.toUpperCase(), anton, 86, leftWidth)
  c.fillStyle = D.lilac
  c.fillText(bigLeft.toUpperCase(), margin, tear + 172)
  c.fillStyle = D.text
  fitText(c, lineLeft, viet(600), 38, leftWidth)
  c.fillText(lineLeft, margin, tear + 240)

  c.textAlign = 'right'
  c.fillStyle = D.muted
  c.font = viet(600)(32)
  c.fillText(smallRight.toUpperCase(), w - margin, tear + 66)
  c.fillStyle = D.text
  c.font = anton(86)
  c.fillText(bigRight, w - margin, tear + 172)
  c.textAlign = 'left'
}

/** A line-of-business ticket: its number, your top place, your other picks, and the best offer you used. */
export function paintLine(c: Ctx, line: Line): CounterSlot {
  const { w, tear, margin } = POSTER
  base(c, line.label)

  const digits = String(line.count).length
  const slot: CounterSlot = { x: margin - 4, y: 116, digitW: 108, digitH: 262, digits, comma: false }
  c.fillStyle = D.text
  const nounX = margin + digits * slot.digitW + 26
  c.fillStyle = D.text
  const words = line.noun.toUpperCase().split(' ')
  const lineOne = words.slice(0, Math.ceil(words.length / 2)).join(' ')
  const lineTwo = words.slice(Math.ceil(words.length / 2)).join(' ')
  const nounMax = w - margin - nounX
  const size = Math.min(fitText(c, lineOne, anton, 88, nounMax), fitText(c, lineTwo || lineOne, anton, 88, nounMax))
  c.font = anton(size)
  if (lineTwo) {
    c.fillText(lineOne, nounX, 252)
    c.fillStyle = D.lilac
    c.fillText(lineTwo, nounX, 252 + size * 1.14)
  } else {
    c.fillStyle = D.lilac
    c.fillText(lineOne, nounX, 306)
  }

  // Top place
  const heroY = 410
  const heroH = 572
  const heroW = w - margin * 2
  const small = line.id === 'events' || line.id === 'comedy'
  if (small) {
    // These portraits are small originals, so they sit as a medallion on a stage instead of being blown up.
    const stage = c.createLinearGradient(0, heroY, 0, heroY + heroH)
    stage.addColorStop(0, D.deep)
    stage.addColorStop(1, D.raised)
    c.save()
    c.beginPath()
    c.roundRect(margin, heroY, heroW, heroH, 28)
    c.clip()
    c.fillStyle = stage
    c.fillRect(margin, heroY, heroW, heroH)
    c.globalAlpha = 0.34
    c.fillStyle = D.purple
    c.beginPath()
    c.moveTo(w / 2 - 70, heroY - 20)
    c.lineTo(w / 2 + 70, heroY - 20)
    c.lineTo(w / 2 + 340, heroY + heroH)
    c.lineTo(w / 2 - 340, heroY + heroH)
    c.fill()
    c.globalAlpha = 1
    c.restore()
    const radius = 186
    const cx = w / 2
    const cy = heroY + 216
    c.save()
    c.beginPath()
    c.arc(cx, cy, radius, 0, Math.PI * 2)
    c.clip()
    drawPick(c, line.hero, cx - radius, cy - radius, radius * 2, radius * 2, 0, 0.2)
    c.restore()
    c.strokeStyle = D.lilac
    c.lineWidth = 8
    c.beginPath()
    c.arc(cx, cy, radius + 4, 0, Math.PI * 2)
    c.stroke()
    c.textAlign = 'center'
    c.fillStyle = D.text
    fitText(c, line.hero.name.toUpperCase(), anton, 68, heroW - 80)
    c.fillText(line.hero.name.toUpperCase(), cx, heroY + heroH - 72)
    c.fillStyle = D.lilac
    c.font = viet(600)(34)
    c.fillText(line.hero.note, cx, heroY + heroH - 24)
    c.textAlign = 'left'
  } else {
    drawPick(c, line.hero, margin, heroY, heroW, heroH, 28, line.id === 'shopping' ? 0.16 : 0.5)
    const shade = c.createLinearGradient(0, heroY + heroH - 210, 0, heroY + heroH)
    shade.addColorStop(0, 'rgba(19,19,22,0)')
    shade.addColorStop(1, 'rgba(19,19,22,.9)')
    c.save()
    c.beginPath()
    c.roundRect(margin, heroY, heroW, heroH, 28)
    c.clip()
    c.fillStyle = shade
    c.fillRect(margin, heroY + heroH - 210, heroW, 210)
    c.restore()
    c.fillStyle = D.text
    fitText(c, line.hero.name.toUpperCase(), anton, 66, heroW - 60)
    c.fillText(line.hero.name.toUpperCase(), margin + 30, heroY + heroH - 70)
    c.fillStyle = D.lilac
    c.font = viet(600)(34)
    c.fillText(line.hero.note, margin + 30, heroY + heroH - 22)
  }

  // Other picks
  const picksY = heroY + heroH + 22
  const picksH = tear - picksY - 26
  const count = line.picks.length
  const gap = 16
  const pickW = (w - margin * 2 - gap * (count - 1)) / count
  line.picks.forEach((pick, index) => {
    const x = margin + index * (pickW + gap)
    drawPick(c, pick, x, picksY, pickW, picksH, 18)
    const fade = c.createLinearGradient(0, picksY + picksH - 110, 0, picksY + picksH)
    fade.addColorStop(0, 'rgba(19,19,22,0)')
    fade.addColorStop(1, 'rgba(19,19,22,.92)')
    c.save()
    c.beginPath()
    c.roundRect(x, picksY, pickW, picksH, 18)
    c.clip()
    c.fillStyle = fade
    c.fillRect(x, picksY + picksH - 110, pickW, 110)
    c.restore()
    c.fillStyle = D.text
    fitText(c, pick.name, viet(700), 30, pickW - 28)
    c.fillText(pick.name, x + 14, picksY + picksH - 16)
  })

  perforation(c)
  stub(c, 'Best offer', line.offer.title, line.offer.where, 'You saved', rupees(line.saved))
  return slot
}

/** The cover card: who this year belongs to, and a peek at where it went. */
export function paintIntro(c: Ctx) {
  const { w, margin } = POSTER
  base(c, 'District presents')
  c.fillStyle = D.muted
  c.font = viet(600)(42)
  c.fillText(`${year.name}, this is`, margin, 196)
  c.font = anton(272)
  c.fillStyle = D.text
  c.fillText('YOUR', margin, 470)
  c.fillText('YEAR', margin, 752)
  c.fillStyle = D.lilac
  c.fillText('OUT', margin, 1034)

  const picks = [LINES[0].hero, LINES[2].hero, LINES[4].hero]
  const gap = 14
  const cell = (w - margin * 2 - gap * 2) / 3
  picks.forEach((pick, index) => drawPick(c, pick, margin + index * (cell + gap), 1080, cell, 180, 18, 0.35))
  perforation(c)
  stub(c, 'Admit one', year.name, 'Swipe up to step out', 'Year', year.year)
  return null
}

/** The opening ticket: how many times you stepped out, split by line of business. */
export function paintCount(c: Ctx): CounterSlot {
  const { w, tear, margin } = POSTER
  base(c, 'Your year out')
  c.fillStyle = D.text
  c.font = anton(96)
  c.fillText('YOU STEPPED OUT', margin, 216)
  const slot: CounterSlot = { x: margin - 6, y: 238, digitW: 168, digitH: 410, digits: 2, comma: false }
  c.fillStyle = D.lilac
  c.font = anton(120)
  c.fillText('TIMES', margin + 2 * slot.digitW + 34, 620)

  const max = Math.max(...LINES.map((line) => line.count))
  const listY = 700
  const row = (tear - listY - 34) / LINES.length
  LINES.forEach((line, index) => {
    const y = listY + index * row
    c.fillStyle = D.text
    c.font = viet(700)(40)
    c.fillText(line.label, margin, y + row * 0.68)
    const barX = margin + 266
    const barW = w - margin * 2 - 266 - 96
    c.fillStyle = D.raised
    c.beginPath()
    c.roundRect(barX, y + row * 0.22, barW, row * 0.52, 12)
    c.fill()
    c.fillStyle = index === 0 ? D.lilac : D.purple
    c.beginPath()
    c.roundRect(barX, y + row * 0.22, Math.max(barW * (line.count / max), 26), row * 0.52, 12)
    c.fill()
    c.fillStyle = D.text
    c.textAlign = 'right'
    c.font = anton(52)
    c.fillText(String(line.count), w - margin, y + row * 0.72)
    c.textAlign = 'left'
  })
  perforation(c)
  stub(c, 'Admit one', year.name, 'Swipe to see where you went', 'Plans', String(year.outings))
  return slot
}

/** The savings ticket: a receipt of every line of business. */
export function paintSaved(c: Ctx): CounterSlot {
  const { w, tear, margin } = POSTER
  base(c, 'Offers you used')
  c.fillStyle = D.text
  c.font = anton(96)
  c.fillText('YOU SAVED', margin, 216)
  c.fillStyle = D.lilac
  c.font = anton(226)
  c.fillText('₹', margin - 4, 470)
  const slot: CounterSlot = { x: margin + 136, y: 248, digitW: 105, digitH: 256, digits: 5, comma: true }

  const listY = 560
  const row = (tear - listY - 30) / LINES.length
  LINES.forEach((line, index) => {
    const y = listY + index * row
    c.fillStyle = D.muted
    c.font = viet(600)(34)
    fitText(c, line.offer.title, viet(600), 34, 360)
    c.fillText(line.offer.title, margin + 300, y + row * 0.62)
    c.fillStyle = D.text
    c.font = viet(700)(40)
    c.fillText(line.label, margin, y + row * 0.64)
    c.textAlign = 'right'
    c.font = anton(52)
    c.fillText(rupees(line.saved), w - margin, y + row * 0.7)
    c.textAlign = 'left'
    if (index < LINES.length - 1) {
      c.fillStyle = D.line
      c.fillRect(margin, y + row - 1, w - margin * 2, 2)
    }
  })
  perforation(c)
  stub(c, 'Your biggest saver', LINES[0].label, `${rupees(LINES[0].saved)} off your tables`, 'Across', `${LINES.length} lines`)
  return slot
}

/** The last ticket: the whole year on one stub. It is also what gets shared. */
export function paintFinal(c: Ctx) {
  const { w, margin } = POSTER
  base(c, 'Your year out')
  c.fillStyle = D.muted
  c.font = viet(600)(40)
  c.fillText(`${year.name}, you are`, margin, 190)
  c.fillStyle = D.text
  c.font = anton(176)
  c.fillText('THE PLAN', margin, 384)
  c.fillStyle = D.lilac
  c.fillText('MAKER', margin, 574)

  const top = LINES.slice(0, 3).map((line) => line.hero)
  const gap = 16
  const cell = (w - margin * 2 - gap * 2) / 3
  top.forEach((pick, index) => drawPick(c, pick, margin + index * (cell + gap), 626, cell, 372, 20, 0.3))

  const stats: [string, string][] = [
    [String(year.outings), 'Plans'],
    [rupees(year.saved), 'Saved'],
    [String(LINES.length), 'Lines of fun'],
  ]
  const columns = [0, 0.27, 0.68]
  stats.forEach(([value, label], index) => {
    const x = margin + columns[index] * (w - margin * 2)
    c.fillStyle = D.text
    c.font = anton(index === 1 ? 82 : 104)
    c.fillText(value, x, 1140)
    c.fillStyle = D.muted
    c.font = viet(600)(34)
    c.fillText(label, x, 1196)
  })
  perforation(c)
  stub(c, 'Admit one', 'Where did yours go?', 'See your year on district.in', 'Year', year.year)
  return null
}

/** Rolling digits, stacked 0 to 9. */
export function digitStrip() {
  const canvas = document.createElement('canvas')
  canvas.width = 216
  canvas.height = 4000
  const c = canvas.getContext('2d')!
  c.fillStyle = '#000'
  c.fillRect(0, 0, 216, 4000)
  c.fillStyle = '#fff'
  c.font = '332px Anton'
  c.textAlign = 'center'
  c.textBaseline = 'alphabetic'
  for (let i = 0; i < 10; i++) c.fillText(String(i), 108, 400 * i + 349)
  return canvas
}
