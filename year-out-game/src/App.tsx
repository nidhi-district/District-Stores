import { useCallback, useEffect, useRef, useState } from 'react'
import { debugPage, LINES, native, rupees, year } from './data'
import { Pager } from './pager'
import { shareYear } from './share'
import { LAST_CARD, PAGES } from './world/camera'
import { Journey } from './world/Journey'

const lineAt = (page: number) => (page >= 2 && page < 2 + LINES.length ? LINES[page - 2] : null)

function describe(page: number) {
  const line = lineAt(page)
  if (line) return `${line.label}: ${line.count} ${line.noun}. Top pick ${line.hero.name}. Best offer ${line.offer.title} at ${line.offer.where}. You saved ${rupees(line.saved)}.`
  if (page === 0) return `${year.name}, this is your ${year.year} out. Swipe up to begin.`
  if (page === 1) return `You stepped out ${year.outings} times.`
  if (page === LAST_CARD - 1) return `You saved ${rupees(year.saved)}.`
  if (page === LAST_CARD) return `You are ${year.persona}. ${year.outings} plans in ${year.year}.`
  return `That was your ${year.year}, every plan in one line. Share it, or walk it again.`
}

function playFor(page: number, on: boolean) {
  const track = lineAt(page)?.track
  native()?.postMessage(on ? { type: 'music', id: track?.id ?? 0 } : { type: 'music', stop: true })
}

const haptic = (style: string) => native()?.postMessage({ type: 'haptic', style })

export function App() {
  const surface = useRef<HTMLDivElement>(null)
  const canvas = useRef<HTMLCanvasElement>(null)
  const fill = useRef<HTMLElement>(null)
  const pager = useRef<Pager | null>(null)
  const sound = useRef(true)
  const [page, setPage] = useState(() => debugPage ?? 0)
  const [ready, setReady] = useState(false)
  const [soundOn, setSoundOn] = useState(true)
  const [playing, setPlaying] = useState<{ title?: string; artist?: string } | null>(null)

  useEffect(() => {
    const element = surface.current!
    const journey = new Journey(canvas.current!)
    const start = debugPage ?? 0
    const instance = new Pager(
      element,
      PAGES,
      start,
      (next) => {
        setPage(next)
        haptic('light')
        playFor(next, sound.current)
      },
      (arrived) => haptic(arrived === PAGES - 1 ? 'success' : 'medium'),
    )
    pager.current = instance
    // Dev only: freeze the journey part-way between headings to inspect a transition.
    if (import.meta.env.DEV) Object.assign(window, { __seek: (c: number) => instance.seek(c) })

    const resize = () => journey.resize(window.innerWidth, window.innerHeight, Math.min(window.devicePixelRatio || 1, 2))
    resize()
    window.addEventListener('resize', resize)
    journey.warm()
    journey.jump(start)
    setReady(true)

    let frame = 0
    let last = performance.now()
    const loop = (now: number) => {
      const dt = Math.min((now - last) / 1000, 1 / 20)
      last = now
      instance.update(dt)
      journey.frame(instance.c, dt, now / 1000)
      // One line that fills with the scroll itself, not in steps.
      if (fill.current) fill.current.style.transform = `scaleX(${Math.min(Math.max(instance.c / (PAGES - 1), 0), 1)})`
      frame = requestAnimationFrame(loop)
    }
    frame = requestAnimationFrame(loop)

    window.__yearOutPause = () => native()?.postMessage({ type: 'music', pause: true })
    window.__yearOutMusic = (state) => setPlaying(state.playing && state.title ? { title: state.title, artist: state.artist } : null)
    return () => {
      cancelAnimationFrame(frame)
      window.removeEventListener('resize', resize)
      instance.dispose()
      journey.dispose()
      window.__yearOutPause = undefined
      window.__yearOutMusic = undefined
    }
  }, [])

  const toggleSound = useCallback(() => {
    sound.current = !sound.current
    setSoundOn(sound.current)
    playFor(pager.current?.target ?? 0, sound.current)
  }, [])

  const last = page === PAGES - 1

  return (
    <div ref={surface} className="surface">
      <canvas ref={canvas} aria-hidden="true" />
      <p className="sr" aria-live="polite">{describe(page)}</p>

      <header className="top">
        <div className="progress" aria-hidden="true">
          <i ref={fill} />
        </div>
        <div className="bar">
          <button className="round" aria-label={soundOn ? 'Mute music' : 'Play music'} onClick={toggleSound}>
            <svg viewBox="0 0 24 24" width="18" height="18" aria-hidden="true">
              <path fill="currentColor" d="M4 9.5v5h3.4L12 18.6V5.4L7.4 9.5H4Z" />
              {soundOn
                ? <path fill="none" stroke="currentColor" strokeWidth="1.9" strokeLinecap="round" d="M15.4 9a4.2 4.2 0 0 1 0 6M18 6.6a7.6 7.6 0 0 1 0 10.8" />
                : <path fill="none" stroke="currentColor" strokeWidth="1.9" strokeLinecap="round" d="m16 9.5 5 5m0-5-5 5" />}
            </svg>
          </button>
          {soundOn && playing && (
            <div className="playing" role="status">
              <i aria-hidden="true"><b /><b /><b /></i>
              <span><strong>{playing.title}</strong> {playing.artist}</span>
            </div>
          )}
          <button className="round" aria-label="Close" onClick={() => native()?.postMessage({ type: 'close' })}>
            <svg viewBox="0 0 24 24" width="18" height="18" aria-hidden="true">
              <path fill="none" stroke="currentColor" strokeWidth="2.1" strokeLinecap="round" d="m6.5 6.5 11 11m0-11-11 11" />
            </svg>
          </button>
        </div>
      </header>

      <div className={`hint${ready && page === 0 ? ' show' : ''}`} aria-hidden="true">
        <svg viewBox="0 0 24 24" width="20" height="20"><path fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round" strokeLinejoin="round" d="m6 14 6-6 6 6" /></svg>
        Swipe up to step out
      </div>

      <div className={`actions${last ? ' show' : ''}`}>
        <button className="primary" tabIndex={last ? 0 : -1} onClick={() => void shareYear()}>Share your year</button>
        <button className="secondary" tabIndex={last ? 0 : -1} onClick={() => pager.current?.goTo(0)}>Walk it again</button>
      </div>
    </div>
  )
}
