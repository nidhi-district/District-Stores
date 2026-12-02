import { audio } from './audio'
import { debugScroll, native } from './data'
import { CHAPTERS, formatCount } from './story'

const clamp = (value: number, low = 0, high = 1) => Math.min(high, Math.max(low, value))
const ease = (edge0: number, edge1: number, value: number) => {
  const t = clamp((value - edge0) / (edge1 - edge0))
  return t * t * (3 - 2 * t)
}

interface Section {
  element: HTMLElement
  pin: HTMLElement
  start: number
  travel: number
  counters: { element: HTMLElement; to: number; format?: 'rupees' }[]
}

/** Reads the page's real scroll and turns it into chapter progress for the words, photos and camera. */
class ScrollDirector {
  private sections: Section[] = []
  private target = 0
  private smooth = 0
  private active = -1
  private jumped = false
  private monthDots: HTMLElement[] = []
  private shownMonth = -2
  private hint: HTMLElement | null = null

  /** The camera's position in chapters. */
  get u() {
    return this.smooth
  }

  attach(root: HTMLElement) {
    this.sections = [...root.querySelectorAll<HTMLElement>('[data-chapter]')].map((element) => ({
      element,
      pin: element.querySelector<HTMLElement>('.pin')!,
      start: 0,
      travel: 1,
      counters: [...element.querySelectorAll<HTMLElement>('[data-count]')].map((counter) => ({
        element: counter,
        to: Number(counter.dataset.count),
        format: counter.dataset.format as 'rupees' | undefined,
      })),
    }))
    this.monthDots = [...document.querySelectorAll<HTMLElement>('.months span')]
    this.hint = document.querySelector<HTMLElement>('.scroll-hint')
    this.measure()
    window.addEventListener('resize', this.measure)
    if (debugScroll !== null && !this.jumped) {
      this.jumped = true
      window.scrollTo(0, debugScroll * (document.documentElement.scrollHeight - window.innerHeight))
      this.read()
      this.smooth = this.target
    }
  }

  detach() {
    window.removeEventListener('resize', this.measure)
  }

  private measure = () => {
    this.sections.forEach((section) => {
      section.start = section.element.offsetTop
      section.travel = Math.max(section.element.offsetHeight - section.pin.offsetHeight, 1)
    })
  }

  private read() {
    const y = window.scrollY
    let index = this.sections.length - 1
    for (let i = 0; i < this.sections.length; i++) {
      if (y < this.sections[i].start + this.sections[i].travel) {
        index = i
        break
      }
    }
    const section = this.sections[index]
    const local = section ? clamp((y - section.start) / section.travel) : 0
    // Each chapter's camera rests at its middle, and glides between rests.
    const position = clamp(index + local - 0.5, 0, CHAPTERS.length - 1)
    const whole = Math.floor(position)
    this.target = whole + ease(0.14, 0.86, position - whole)
    this.paint(index, local)
  }

  private paint(index: number, local: number) {
    this.sections.forEach((section, i) => {
      const near = Math.abs(i - index) <= 1
      section.element.classList.toggle('is-near', near)
      if (!near) {
        section.pin.style.opacity = '0'
        return
      }
      let progress = i === index ? local : i < index ? 1 : 0
      const first = i === 0
      const last = i === this.sections.length - 1
      const fadeIn = first ? 1 : ease(0.02, 0.2, progress)
      const fadeOut = last ? 1 : 1 - ease(0.82, 0.98, progress)
      if (last) progress = Math.min(progress * 1.6, 1)
      section.pin.style.opacity = String(fadeIn * fadeOut)
      section.pin.style.setProperty('--l', progress.toFixed(4))
      section.pin.style.pointerEvents = i === index ? '' : 'none'
      section.counters.forEach((counter) => {
        const amount = ease(0.1, 0.46, progress)
        counter.element.textContent = formatCount(counter.to * amount, counter.format)
      })
    })

    if (index !== this.active) {
      if (this.active >= 0) native()?.postMessage({ type: 'haptic', style: 'light' })
      this.active = index
    }
    const month = CHAPTERS[index].month ?? -1
    if (month !== this.shownMonth) {
      this.shownMonth = month
      this.monthDots.forEach((dot, i) => {
        dot.classList.toggle('done', i < month)
        dot.classList.toggle('now', i === month)
      })
      audio.intensity = Math.max(month, 0)
      audio.setMuffled(month === 6 ? 0.42 : 0)
    }
    this.hint?.classList.toggle('is-gone', window.scrollY > 40)
  }

  update(dt: number) {
    if (!this.sections.length) return
    this.read()
    this.smooth += (this.target - this.smooth) * (1 - Math.exp(-dt * 8))
    if (Math.abs(this.target - this.smooth) < 0.0002) this.smooth = this.target
  }
}

export const director = new ScrollDirector()
