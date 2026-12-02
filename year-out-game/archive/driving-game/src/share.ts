import { atlas } from './atlas'
import { native, rankFor, rupees, year } from './data'
import { useGame } from './store'

const W = 1080
const H = 1920

function cover(context: CanvasRenderingContext2D, source: HTMLCanvasElement) {
  const scale = Math.max(W / source.width, H / source.height)
  const width = source.width * scale
  const height = source.height * scale
  context.drawImage(source, (W - width) / 2, (H - height) / 2, width, height)
}

function fit(context: CanvasRenderingContext2D, text: string, font: (size: number) => string, size: number, maxWidth: number) {
  let current = size
  context.font = font(current)
  while (context.measureText(text).width > maxWidth && current > 20) {
    current -= 4
    context.font = font(current)
  }
  return current
}

function loadImage(source: string) {
  return new Promise<HTMLImageElement | null>((resolve) => {
    const image = new Image()
    image.onload = () => resolve(image)
    image.onerror = () => resolve(null)
    image.src = source
  })
}

export async function posterCanvas(caught: number, bestCombo: number) {
  const photos = await Promise.all(useGame.getState().places.slice(0, 5).map((memory) => loadImage(atlas.thumb(memory))))
  const total = year.outings
  const rank = rankFor(caught, total)
  const canvas = document.createElement('canvas')
  canvas.width = W
  canvas.height = H
  const c = canvas.getContext('2d')!
  const stage = document.querySelector('canvas')
  c.fillStyle = '#07031a'
  c.fillRect(0, 0, W, H)
  if (stage) cover(c, stage)

  const fade = c.createLinearGradient(0, 620, 0, H)
  fade.addColorStop(0, 'rgba(7,3,26,0)')
  fade.addColorStop(0.42, 'rgba(7,3,26,.82)')
  fade.addColorStop(1, 'rgba(7,3,26,.98)')
  c.fillStyle = fade
  c.fillRect(0, 620, W, H - 620)
  const top = c.createLinearGradient(0, 0, 0, 280)
  top.addColorStop(0, 'rgba(7,3,26,.7)')
  top.addColorStop(1, 'rgba(7,3,26,0)')
  c.fillStyle = top
  c.fillRect(0, 0, W, 280)

  c.textBaseline = 'alphabetic'
  c.fillStyle = '#ffffff'
  c.font = '800 54px "Be Vietnam Pro"'
  c.fillText('district', 72, 118)
  c.textAlign = 'right'
  c.font = '600 30px "Be Vietnam Pro"'
  c.fillText(`YOUR YEAR OUT ${year.year}`, W - 72, 112)
  c.textAlign = 'left'

  const x = 72
  const ticketY = 800
  const ticketW = W - 144
  const ticketH = 1000
  const tear = ticketY + 800
  c.save()
  c.beginPath()
  c.roundRect(x, ticketY, ticketW, ticketH, 40)
  c.arc(x, tear, 30, Math.PI / 2, -Math.PI / 2, true)
  c.closePath()
  c.moveTo(x + ticketW, tear - 30)
  c.arc(x + ticketW, tear, 30, -Math.PI / 2, Math.PI / 2, true)
  c.closePath()
  c.fillStyle = '#f8f5ea'
  c.fill('evenodd')
  c.restore()

  c.fillStyle = '#100a19'
  c.font = '600 30px "Be Vietnam Pro"'
  c.fillText('ADMIT ONE', x + 48, ticketY + 72)
  c.textAlign = 'right'
  c.fillText(year.year, x + ticketW - 48, ticketY + 72)
  c.textAlign = 'left'

  const headline = `${year.name} caught ${caught}/${total}`
  fit(c, headline.toUpperCase(), (size) => `${size}px Anton`, 118, ticketW - 96)
  c.fillStyle = '#4a30f0'
  c.fillText(headline.toUpperCase(), x + 48, ticketY + 208)

  c.fillStyle = '#100a19'
  fit(c, rank.title.toUpperCase(), (size) => `${size}px Anton`, 72, ticketW - 96)
  c.fillText(rank.title.toUpperCase(), x + 48, ticketY + 306)
  c.font = '600 32px "Be Vietnam Pro"'
  c.fillText(rank.line, x + 48, ticketY + 362, ticketW - 96)

  const gap = 12
  const photoW = (ticketW - 96 - gap * 4) / 5
  const photoH = 196
  photos.forEach((photo, index) => {
    if (!photo) return
    const left = x + 48 + index * (photoW + gap)
    c.save()
    c.beginPath()
    c.roundRect(left, ticketY + 400, photoW, photoH, 12)
    c.clip()
    const scale = Math.max(photoW / photo.width, photoH / photo.height)
    c.drawImage(photo, left + (photoW - photo.width * scale) / 2, ticketY + 400 + (photoH - photo.height * scale) / 2, photo.width * scale, photo.height * scale)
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
    c.font = `${index === 3 ? 44 : 62}px Anton`
    c.fillStyle = '#100a19'
    c.fillText(value, left, ticketY + 686)
    c.font = '600 25px "Be Vietnam Pro"'
    c.fillText(label, left, ticketY + 728)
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
  c.font = '42px Anton'
  c.fillText('THINK YOU CAN BEAT MY YEAR?', x + 48, tear + 86)
  c.font = '600 28px "Be Vietnam Pro"'
  c.fillText(`Best streak ${bestCombo}  ·  district.in`, x + 48, tear + 136)
  let bar = x + ticketW - 208
  const widths = [6, 3, 10, 3, 4, 8, 3, 12, 4, 6, 3, 9, 3, 5, 10, 4]
  widths.forEach((width, index) => {
    if (index % 2 === 0) c.fillRect(bar, tear + 44, width, 104)
    bar += width + 2
  })
  return canvas
}

export async function shareRun(caught: number, bestCombo: number) {
  const canvas = await posterCanvas(caught, bestCombo)
  const caption = `I caught ${caught} of my ${year.outings} plans in ${year.year}. Think you can beat my year? ${year.link}`
  const bridge = native()
  if (bridge) {
    bridge.postMessage({ type: 'share', image: canvas.toDataURL('image/jpeg', 0.92), caption })
    return
  }
  const blob = await new Promise<Blob | null>((resolve) => canvas.toBlob(resolve, 'image/jpeg', 0.92))
  if (blob) {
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
}
