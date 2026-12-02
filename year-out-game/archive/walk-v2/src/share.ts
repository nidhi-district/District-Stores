import { native, year } from './data'
import { paintFinal, POSTER } from './posters'
import { D } from './world/palette'

const W = 1080
const H = 1920

function posterCanvas() {
  const canvas = document.createElement('canvas')
  canvas.width = W
  canvas.height = H
  const c = canvas.getContext('2d')!
  c.fillStyle = D.ground
  c.fillRect(0, 0, W, H)
  const wash = c.createLinearGradient(0, 0, 0, 900)
  wash.addColorStop(0, D.deep)
  wash.addColorStop(1, D.ground)
  c.fillStyle = wash
  c.fillRect(0, 0, W, 900)

  c.fillStyle = D.text
  c.textBaseline = 'alphabetic'
  c.font = '800 54px "Be Vietnam Pro"'
  c.fillText('district', 72, 118)
  const scale = (W - 120) / POSTER.w
  const height = POSTER.h * scale
  const top = 118 + (H - 118 - height) / 2
  c.save()
  c.translate(60, top)
  c.beginPath()
  c.roundRect(0, 0, POSTER.w * scale, height, 34)
  c.clip()
  c.scale(scale, scale)
  paintFinal(c)
  c.restore()
  return canvas
}

export async function shareYear() {
  const canvas = posterCanvas()
  const caption = `I stepped out ${year.outings} times in ${year.year}. Where did your year go? ${year.link}`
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
