import * as THREE from 'three'

/** One place or film a ticket can stand for. Photos come from the app; the films are the app's made-up titles. */
export interface Memory {
  name: string
  vertical: string
  photo?: string
  poster?: PosterName
}

type PosterName = 'monsoon' | 'mixtape' | 'dilli' | 'second' | 'chai' | 'rowh'

export const MEMORIES: Memory[] = [
  { name: 'Bigg Chill Cafe', vertical: 'Dining', photo: 'hub_place_bigchill' },
  { name: 'Zambar', vertical: 'Dining', photo: 'hub_place_zambar' },
  { name: 'The Potbelly Divine', vertical: 'Dining', photo: 'hub_place_potbelly' },
  { name: 'Hearth & Slice', vertical: 'Dining', photo: 'hub_place_oven' },
  { name: 'Vellam', vertical: 'Dining', photo: 'hub_place_vellam' },
  { name: 'The Brook', vertical: 'Dining', photo: 'hub_place_brook' },
  { name: 'The Velvet Lounge', vertical: 'Dining', photo: 'hub_place_velvet' },
  { name: 'The Drunken Botanist', vertical: 'Dining', photo: 'hub_place_botanist' },
  { name: 'Staple Bar & Bistro', vertical: 'Dining', photo: 'hub_place_staple' },
  { name: 'Wood Fire Pizzeria', vertical: 'Dining', photo: 'hub_place_pizza' },
  { name: 'The Last Monsoon', vertical: 'Movies', poster: 'monsoon' },
  { name: 'Monsoon Mixtape', vertical: 'Movies', poster: 'mixtape' },
  { name: 'Dilli After Dark', vertical: 'Movies', poster: 'dilli' },
  { name: 'Second Show', vertical: 'Movies', poster: 'second' },
  { name: 'Chai Break', vertical: 'Movies', poster: 'chai' },
  { name: 'Row H', vertical: 'Movies', poster: 'rowh' },
  { name: 'Neon Skies Live', vertical: 'Events', photo: 'plan_concert_hero' },
  { name: 'Sunday Flea', vertical: 'Events', photo: 'hub_fly_flea' },
  { name: 'Jazz Brunch', vertical: 'Events', photo: 'hub_fly_brunch' },
  { name: 'Winter on Ice', vertical: 'Events', photo: 'hub_fly_iskate' },
  { name: 'Snitch', vertical: 'Stores', photo: 'sdp_store_snitch' },
  { name: 'Flying Machine', vertical: 'Stores', photo: 'sdp_store_flying_machine' },
  { name: 'Daily Objects', vertical: 'Stores', photo: 'sdp_store_daily_objects' },
  { name: 'Nicobar', vertical: 'Stores', photo: 'rack_nicobar_kaftan' },
  { name: 'Zara', vertical: 'Stores', photo: 'rack_zara_dress' },
  { name: 'Smaash', vertical: 'Activities', photo: 'hub_rail_smaash' },
  { name: 'Timezone', vertical: 'Activities', photo: 'hub_rail_timezone' },
  { name: 'Sky Jumper', vertical: 'Activities', photo: 'hub_rail_skyjumper' },
  { name: 'Hampley’s Play', vertical: 'Activities', photo: 'hub_rail_hampley' },
  { name: 'iSKATE', vertical: 'Activities', photo: 'hub_place_iskate' },
  { name: 'Turf Night', vertical: 'Play', photo: 'hub_buzz_lawns' },
  { name: 'Court 3', vertical: 'Play', photo: 'plan_active_hero' },
]

export const CELL = { width: 288, height: 408 }
/** Cards are laid out at CELL size and painted larger, so a hoarding stays sharp. */
const SHARPNESS = 1.3
export const GRID = { columns: 8, rows: 4 }
/** Where the photo sits inside a card, in pixels. */
export const PHOTO = { x: 12, y: 12, width: 264, height: 312 }
/** The stub tears off this far down the card, as a fraction from the top. */
export const TEAR = 340 / CELL.height

const photos = import.meta.glob('./photos/*.jpg', { eager: true, query: '?url', import: 'default' }) as Record<string, string>

let atlasTexture: THREE.CanvasTexture | null = null
const thumbnails: string[] = []
const artwork: string[] = []

export const photoUrl = (name: string) => photos[`./photos/${name}.jpg`] ?? ''

export const atlas = {
  get texture() {
    return atlasTexture!
  },
  /** The grid position of a memory, counted from the texture's bottom-left. */
  cell(index: number): [number, number] {
    const column = index % GRID.columns
    const row = Math.floor(index / GRID.columns)
    return [column, GRID.rows - 1 - row]
  },
  /** The sharpest image of the place, for the story's photo prints. */
  art(index: number) {
    return artwork[index] ?? ''
  },
  /** A small image of the place, for the interface. */
  thumb(index: number) {
    return thumbnails[index] ?? ''
  },
}

function load(source: string) {
  return new Promise<HTMLImageElement>((resolve, reject) => {
    const image = new Image()
    image.onload = () => resolve(image)
    image.onerror = reject
    image.src = source
  })
}

function rounded(c: CanvasRenderingContext2D, x: number, y: number, w: number, h: number, r: number | number[]) {
  c.beginPath()
  c.roundRect(x, y, w, h, r)
}

function title(c: CanvasRenderingContext2D, lines: string[], w: number, bottom: number, size: number, color: string) {
  c.fillStyle = color
  c.textAlign = 'center'
  c.textBaseline = 'alphabetic'
  c.font = `${size}px Anton`
  lines.forEach((line, index) => c.fillText(line.toUpperCase(), w / 2, bottom - (lines.length - 1 - index) * size * 1.08))
}

const POSTERS: Record<PosterName, (c: CanvasRenderingContext2D, w: number, h: number) => void> = {
  monsoon(c, w, h) {
    const sky = c.createLinearGradient(0, 0, 0, h)
    sky.addColorStop(0, '#26335f')
    sky.addColorStop(0.62, '#c9705e')
    sky.addColorStop(1, '#f2b077')
    c.fillStyle = sky
    c.fillRect(0, 0, w, h)
    c.fillStyle = '#f9dfb7'
    c.beginPath()
    c.arc(w * 0.68, h * 0.34, 34, 0, Math.PI * 2)
    c.fill()
    ;[['#3b3a63', 0.62], ['#272749', 0.72]].forEach(([color, y], layer) => {
      c.fillStyle = color as string
      c.beginPath()
      c.moveTo(0, h)
      for (let x = 0; x <= w; x += 8) c.lineTo(x, h * (y as number) + Math.sin(x * 0.03 + layer * 2) * 17)
      c.lineTo(w, h)
      c.fill()
    })
    c.strokeStyle = 'rgba(255,255,255,.34)'
    c.lineWidth = 1.5
    for (let i = 0; i < 44; i++) {
      const x = (i * 47) % w
      const y = (i * 83) % (h * 0.72)
      c.beginPath()
      c.moveTo(x, y)
      c.lineTo(x - 5, y + 20)
      c.stroke()
    }
    title(c, ['The Last', 'Monsoon'], w, h - 18, 45, '#fff6e6')
  },
  mixtape(c, w, h) {
    c.fillStyle = '#ff6f91'
    c.fillRect(0, 0, w, h)
    c.fillStyle = '#2a1733'
    rounded(c, 26, 86, w - 52, 136, 12)
    c.fill()
    c.fillStyle = '#ffe9c9'
    rounded(c, 40, 100, w - 80, 72, 6)
    c.fill()
    c.fillStyle = '#2a1733'
    rounded(c, 70, 122, w - 140, 30, 15)
    c.fill()
    for (const x of [92, w - 92]) {
      c.fillStyle = '#ffe9c9'
      c.beginPath()
      c.arc(x, 137, 11, 0, Math.PI * 2)
      c.fill()
    }
    c.fillStyle = '#ffc23d'
    c.fillRect(40, 186, w - 80, 8)
    title(c, ['Monsoon'], w, 62, 46, '#2a1733')
    title(c, ['Mixtape'], w, h - 26, 54, '#2a1733')
  },
  dilli(c, w, h) {
    c.fillStyle = '#151b45'
    c.fillRect(0, 0, w, h)
    c.fillStyle = '#ffe9b8'
    c.beginPath()
    c.arc(w * 0.5, h * 0.33, 58, 0, Math.PI * 2)
    c.fill()
    c.fillStyle = '#151b45'
    c.beginPath()
    c.arc(w * 0.57, h * 0.3, 52, 0, Math.PI * 2)
    c.fill()
    c.fillStyle = '#0a0d29'
    const base = h * 0.72
    c.fillRect(0, base, w, h - base)
    c.beginPath()
    c.arc(w * 0.5, base, 46, Math.PI, 0)
    c.fill()
    c.fillRect(w * 0.5 - 3, base - 66, 6, 24)
    for (const x of [w * 0.16, w * 0.84]) {
      c.fillRect(x - 10, base - 92, 20, 92)
      c.beginPath()
      c.arc(x, base - 92, 10, Math.PI, 0)
      c.fill()
    }
    title(c, ['Dilli', 'After Dark'], w, h - 16, 37, '#ffe9b8')
  },
  second(c, w, h) {
    c.fillStyle = '#7b1731'
    c.fillRect(0, 0, w, h)
    for (let x = 0; x < w; x += 22) {
      c.fillStyle = x % 44 === 0 ? '#8f1f3d' : '#6a1229'
      c.fillRect(x, 0, 22, h)
    }
    c.fillStyle = '#f6e7c8'
    c.beginPath()
    c.arc(w / 2, 130, 72, 0, Math.PI * 2)
    c.fill()
    c.fillStyle = '#7b1731'
    c.textAlign = 'center'
    c.textBaseline = 'middle'
    c.font = '96px Anton'
    c.fillText('2', w / 2, 136)
    title(c, ['Second', 'Show'], w, h - 18, 45, '#f6e7c8')
  },
  chai(c, w, h) {
    c.fillStyle = '#167a6b'
    c.fillRect(0, 0, w, h)
    c.strokeStyle = '#d9f4e8'
    c.lineWidth = 5
    c.lineCap = 'round'
    for (const x of [w / 2 - 24, w / 2, w / 2 + 24]) {
      c.beginPath()
      c.moveTo(x, 106)
      c.bezierCurveTo(x - 16, 88, x + 16, 70, x, 44)
      c.stroke()
    }
    c.fillStyle = '#fff6e6'
    c.beginPath()
    c.moveTo(w / 2 - 54, 122)
    c.lineTo(w / 2 + 54, 122)
    c.lineTo(w / 2 + 40, 210)
    c.lineTo(w / 2 - 40, 210)
    c.fill()
    c.strokeStyle = '#fff6e6'
    c.lineWidth = 8
    c.beginPath()
    c.arc(w / 2 + 54, 156, 20, -Math.PI / 2, Math.PI / 2)
    c.stroke()
    c.fillStyle = '#b5652d'
    c.fillRect(w / 2 - 50, 122, 100, 13)
    title(c, ['Chai', 'Break'], w, h - 16, 40, '#fff6e6')
  },
  rowh(c, w, h) {
    c.fillStyle = '#4a30d8'
    c.fillRect(0, 0, w, h)
    for (let row = 0; row < 4; row++) {
      for (let seat = 0; seat < 6; seat++) {
        c.fillStyle = row === 2 && seat === 3 ? '#ffc23d' : '#2d1b96'
        rounded(c, 26 + seat * 36, 30 + row * 46, 30, 36, [10, 10, 4, 4])
        c.fill()
      }
    }
    title(c, ['Row H'], w, h - 26, 76, '#ffffff')
  },
}

function drawCover(c: CanvasRenderingContext2D, image: HTMLImageElement, x: number, y: number, w: number, h: number) {
  const scale = Math.max(w / image.width, h / image.height)
  const sw = w / scale
  const sh = h / scale
  c.drawImage(image, (image.width - sw) / 2, (image.height - sh) / 2, sw, sh, x, y, w, h)
}

const STUB_COLORS: Record<string, string> = {
  Dining: '#e5534b',
  Movies: '#5b50e0',
  Stores: '#1fa89c',
  Events: '#e0a21f',
  Activities: '#c56bd1',
  Play: '#2fa864',
}

function drawCard(c: CanvasRenderingContext2D, memory: Memory, image: HTMLImageElement | null) {
  const { width, height } = CELL
  c.fillStyle = '#fbf8f0'
  c.fillRect(0, 0, width, height)

  c.save()
  rounded(c, PHOTO.x, PHOTO.y, PHOTO.width, PHOTO.height, 10)
  c.clip()
  if (image) {
    drawCover(c, image, PHOTO.x, PHOTO.y, PHOTO.width, PHOTO.height)
  } else if (memory.poster) {
    c.translate(PHOTO.x, PHOTO.y)
    POSTERS[memory.poster](c, PHOTO.width, PHOTO.height)
  }
  c.restore()

  c.strokeStyle = 'rgba(26,20,36,.32)'
  c.lineWidth = 3
  c.lineCap = 'round'
  c.setLineDash([1, 9])
  c.beginPath()
  c.moveTo(20, height * TEAR)
  c.lineTo(width - 20, height * TEAR)
  c.stroke()
  c.setLineDash([])

  const label = memory.vertical === 'Movies' ? 'Row H · Seat 7' : memory.name
  c.fillStyle = '#1a1424'
  c.textAlign = 'center'
  c.textBaseline = 'middle'
  let size = 31
  c.font = `${size}px Anton`
  while (c.measureText(label.toUpperCase()).width > width - 34 && size > 16) {
    size -= 1
    c.font = `${size}px Anton`
  }
  c.fillText(label.toUpperCase(), width / 2, height * TEAR + 28)
  c.fillStyle = STUB_COLORS[memory.vertical] ?? '#5b50e0'
  c.fillRect(0, height - 9, width, 9)
}

/** Paints every card into one texture, so all 87 tickets stay a single draw call. */
export async function loadAtlas() {
  const canvas = document.createElement('canvas')
  canvas.width = Math.round(CELL.width * GRID.columns * SHARPNESS)
  canvas.height = Math.round(CELL.height * GRID.rows * SHARPNESS)
  const c = canvas.getContext('2d')!
  await Promise.all(
    MEMORIES.map(async (memory, index) => {
      const source = memory.photo ? photos[`./photos/${memory.photo}.jpg`] : undefined
      const image = source ? await load(source).catch(() => null) : null
      const column = index % GRID.columns
      const row = Math.floor(index / GRID.columns)
      c.save()
      c.scale(SHARPNESS, SHARPNESS)
      c.translate(column * CELL.width, row * CELL.height)
      c.beginPath()
      c.rect(0, 0, CELL.width, CELL.height)
      c.clip()
      drawCard(c, memory, image)
      c.restore()
    }),
  )
  const thumb = document.createElement('canvas')
  thumb.width = 264
  thumb.height = 312
  const small = thumb.getContext('2d')!
  MEMORIES.forEach((_, index) => {
    const column = index % GRID.columns
    const row = Math.floor(index / GRID.columns)
    small.drawImage(
      canvas,
      (column * CELL.width + PHOTO.x) * SHARPNESS,
      (row * CELL.height + PHOTO.y) * SHARPNESS,
      PHOTO.width * SHARPNESS,
      PHOTO.height * SHARPNESS,
      0,
      0,
      thumb.width,
      thumb.height,
    )
    thumbnails[index] = thumb.toDataURL('image/jpeg', 0.84)
  })
  const poster = document.createElement('canvas')
  poster.width = PHOTO.width * 3
  poster.height = PHOTO.height * 3
  const large = poster.getContext('2d')!
  MEMORIES.forEach((memory, index) => {
    if (memory.photo) {
      artwork[index] = photoUrl(memory.photo)
    } else if (memory.poster) {
      large.setTransform(3, 0, 0, 3, 0, 0)
      POSTERS[memory.poster](large, PHOTO.width, PHOTO.height)
      artwork[index] = poster.toDataURL('image/jpeg', 0.88)
    }
  })
  const texture = new THREE.CanvasTexture(canvas)
  texture.colorSpace = THREE.SRGBColorSpace
  texture.anisotropy = 8
  texture.generateMipmaps = true
  texture.minFilter = THREE.LinearMipmapLinearFilter
  atlasTexture = texture
}
