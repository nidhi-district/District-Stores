import { atlas, MEMORIES } from './atlas'
import { native, rupees, year } from './data'

const W = 1080
const H = 1920

/** One standout place from each part of their year. */
export function highlights() {
  const names = [year.usualSpot, 'The Last Monsoon', year.topEvent, 'Zara', 'iSKATE']
  return names.map((name) => MEMORIES.findIndex((memory) => memory.name === name)).filter((index) => index >= 0)
}

function cover(context: CanvasRenderingContext2D, source: HTMLCanvasElement) {
  const scale = Math.max(W / source.width, H / source.height)
  const width = source.width * scale
  const height = source.height * scale
  context.drawImage(source, (W - width) / 2, (H - height) / 2, width, height)
}

function fit(context: CanvasRenderingContext2D, text: string, size: number, maxWidth: number) {
  let current = size
  context.font = `${current}px Anton`
  while (context.measureText(text).width > maxWidth && current > 20) {
    current -= 4
    context.font = `${current}px Anton`
  }
}

function loadImage(source: string) {
  return new Promise<HTMLImageElement | null>((resolve) => {
    const image = new Image()
    image.onload = () => resolve(image)
    image.onerror = () => resolve(null)
    image.src = source
  })
}

async function posterCanvas() {
  const photos = await Promise.all(highlights().map((memory) => loadImage(atlas.thumb(memory))))
  const canvas = document.createElement('canvas')
  canvas.width = W
  canvas.height = H
  const c = canvas.getContext('2d')!
  c.fillStyle = '#17132e'
  c.fillRect(0, 0, W, H)
  const stage = document.querySelector('canvas')
  if (stage) cover(c, stage)

  const top = c.createLinearGradient(0, 0, 0, 300)
  top.addColorStop(0, 'rgba(13,8,30,.72)')
  top.addColorStop(1, 'rgba(13,8,30,0)')
  c.fillStyle = top
  c.fillRect(0, 0, W, 300)
  const fade = c.createLinearGradient(0, 560, 0, H)
  fade.addColorStop(0, 'rgba(13,8,30,0)')
  fade.addColorStop(0.5, 'rgba(13,8,30,.72)')
  fade.addColorStop(1, 'rgba(13,8,30,.94)')
  c.fillStyle = fade
  c.fillRect(0, 560, W, H - 560)

  c.textBaseline = 'alphabetic'
  c.fillStyle = '#ffffff'
  c.font = '800 54px "Be Vietnam Pro"'
  c.fillText('district', 72, 118)
  c.textAlign = 'right'
  c.font = '600 30px "Be Vietnam Pro"'
  c.fillText(`YOUR YEAR OUT ${year.year}`, W - 72, 112)
  c.textAlign = 'left'

  const x = 72
  const ticketY = 640
  const ticketW = W - 144
  const ticketH = 1160
  const tear = ticketY + 960
  c.beginPath()
  c.roundRect(x, ticketY, ticketW, ticketH, 40)
  c.moveTo(x + 30, tear)
  c.arc(x, tear, 30, 0, Math.PI * 2)
  c.moveTo(x + ticketW + 30, tear)
  c.arc(x + ticketW, tear, 30, 0, Math.PI * 2)
  c.fillStyle = '#f8f5ea'
  c.fill('evenodd')

  c.fillStyle = '#100a19'
  c.font = '600 30px "Be Vietnam Pro"'
  c.fillText('ADMIT ONE', x + 48, ticketY + 72)
  c.textAlign = 'right'
  c.fillText(year.year, x + ticketW - 48, ticketY + 72)
  c.textAlign = 'left'

  const headline = `${year.name}’s Year Out`.toUpperCase()
  fit(c, headline, 124, ticketW - 96)
  c.fillStyle = '#4a30f0'
  c.fillText(headline, x + 48, ticketY + 216)
  c.fillStyle = '#100a19'
  fit(c, year.persona.toUpperCase(), 72, ticketW - 96)
  c.fillText(year.persona.toUpperCase(), x + 48, ticketY + 314)
  c.font = '600 34px "Be Vietnam Pro"'
  c.fillText(`I went out ${year.outings} times in ${year.year}.`, x + 48, ticketY + 372)

  const gap = 12
  const main = (ticketW - 96 - gap) * 0.58
  const side = ticketW - 96 - gap - main
  const height = 340
  const slots = [
    { left: x + 48, top: ticketY + 410, width: main, height },
    { left: x + 48 + main + gap, top: ticketY + 410, width: side, height: (height - gap) / 2 },
    { left: x + 48 + main + gap, top: ticketY + 410 + (height + gap) / 2, width: side, height: (height - gap) / 2 },
  ]
  slots.forEach((slot, index) => {
    const photo = photos[index]
    if (!photo) return
    c.save()
    c.beginPath()
    c.roundRect(slot.left, slot.top, slot.width, slot.height, 14)
    c.clip()
    const scale = Math.max(slot.width / photo.width, slot.height / photo.height)
    c.drawImage(photo, slot.left + (slot.width - photo.width * scale) / 2, slot.top + (slot.height - photo.height * scale) / 2, photo.width * scale, photo.height * scale)
    c.restore()
  })

  const stats: [string, string][] = [
    [String(year.tables), 'Tables'],
    [String(year.movies), 'Movies'],
    [String(year.liveNights), 'Nights live'],
    [rupees(year.saved), 'Saved'],
  ]
  const column = (ticketW - 96) / 4
  stats.forEach(([value, label], index) => {
    const left = x + 48 + index * column
    c.font = `${index === 3 ? 46 : 66}px Anton`
    c.fillStyle = '#100a19'
    c.fillText(value, left, ticketY + 856)
    c.font = '600 26px "Be Vietnam Pro"'
    c.fillText(label, left, ticketY + 900)
  })

  c.setLineDash([3, 18])
  c.lineCap = 'round'
  c.lineWidth = 6
  c.strokeStyle = 'rgba(16,10,25,.55)'
  c.beginPath()
  c.moveTo(x + 48, tear)
  c.lineTo(x + ticketW - 48, tear)
  c.stroke()
  c.setLineDash([])

  c.fillStyle = '#100a19'
  c.font = '46px Anton'
  c.fillText('WHERE DID YOUR YEAR GO?', x + 48, tear + 90)
  c.font = '600 30px "Be Vietnam Pro"'
  c.fillText('See yours on district.in', x + 48, tear + 142)
  let bar = x + ticketW - 208
  ;[6, 3, 10, 3, 4, 8, 3, 12, 4, 6, 3, 9, 3, 5, 10, 4].forEach((width, index) => {
    if (index % 2 === 0) c.fillRect(bar, tear + 48, width, 104)
    bar += width + 2
  })
  return canvas
}

export async function shareYear() {
  const canvas = await posterCanvas()
  const caption = `I went out ${year.outings} times in ${year.year}. Where did your year go? ${year.link}`
  const bridge = native()
  if (bridge) {
    bridge.postMessage({ type: 'share', image: canvas.toDataURL('image/jpeg', 0.92), caption })
    return
  }
  const blob = await new Promise<Blob | null>((resolve) => canvas.toBlob(resolve, 'image/jpeg', 0.92))
  if (!blob) return
  const file = new File([blob], `district-year-out-${year.year}.jpg`, { type: 'image/jpeg' })
  if (navigator.canShare?.({ files: [file] })) {
    await navigator.share({ files: [file], text: caption }).catch(() => undefined)
    return
  }
  const link = document.createElement('a')
  link.href = URL.createObjectURL(blob)
  link.download = file.name
  link.click()
  URL.revokeObjectURL(link.href)
}
