import { useCallback, useEffect, useRef, useState } from 'react'
import { atlas, MEMORIES, photoUrl } from './atlas'
import { audio } from './audio'
import { MONTHS, native, rupees, year } from './data'
import { director } from './director'
import { highlights, shareYear } from './share'
import { Stage } from './Stage'
import { CHAPTERS, type Chapter, formatCount, type Print } from './story'

const close = () => native()?.postMessage({ type: 'close' })

function art(print: Print) {
  if (print.photo) return photoUrl(print.photo)
  const index = MEMORIES.findIndex((memory) => memory.name === print.place)
  return index >= 0 ? atlas.art(index) : ''
}

function PhotoPrint({ print }: { print: Print }) {
  const name = print.label ?? print.place ?? ''
  const style = {
    '--x': `${print.x}%`,
    '--y': `${print.y}%`,
    '--w': `${print.w}%`,
    '--turn': `${print.turn}deg`,
    '--drift': print.drift,
    '--ratio': print.ratio,
  } as React.CSSProperties
  return (
    <figure className="print" style={style}>
      <img src={art(print)} alt={name} decoding="async" />
      <figcaption>
        <b>{name}</b>
        {print.note && <span>{print.note}</span>}
      </figcaption>
    </figure>
  )
}

function Hero() {
  return (
    <div className="hero">
      <div className="brand">district</div>
      <p className="hero-year">{year.year}, in {year.outings} plans</p>
      <h1>Your<br />Year<br />Out</h1>
      <p className="hero-line">Your city is a sketch.<br />Scroll to colour it back in.</p>
      <div className="scroll-hint" aria-hidden="true"><i />Scroll</div>
    </div>
  )
}

function Plusone() {
  return (
    <div className="admit" aria-hidden="true">
      <div className="stub you"><b>{year.name.charAt(0)}</b><span>You</span></div>
      <div className="stub them"><b>{year.plusOne.charAt(0)}</b><span>{year.plusOne}</span></div>
    </div>
  )
}

function Ending() {
  const [busy, setBusy] = useState(false)
  return (
    <div className="ending">
      <div className="ticket">
        <div className="ticket-top">
          <header><span>ADMIT ONE</span><span>{year.year}</span></header>
          <h2>{year.name}’s<br />Year Out</h2>
          <div className="rank">{year.persona}</div>
          <div className="places">
            {highlights().map((memory) => <img key={memory} src={atlas.thumb(memory)} alt={MEMORIES[memory].name} />)}
          </div>
        </div>
        <div className="ticket-stats">
          <div><b>{year.outings}</b><span>Plans</span></div>
          <div><b>{year.tables}</b><span>Tables</span></div>
          <div><b>{year.movies}</b><span>Movies</span></div>
          <div><b>{rupees(year.saved)}</b><span>Saved</span></div>
        </div>
      </div>
      <button
        className="primary"
        disabled={busy}
        onClick={async () => {
          setBusy(true)
          await shareYear()
          setBusy(false)
        }}
      >
        Share my year
      </button>
      <div className="row">
        <button className="secondary" onClick={() => window.scrollTo({ top: 0, behavior: 'smooth' })}>Replay</button>
        {native() && <button className="secondary" onClick={close}>Plan December</button>}
      </div>
    </div>
  )
}

function ChapterView({ chapter }: { chapter: Chapter }) {
  const style = { '--length': chapter.length, '--tone': chapter.color } as React.CSSProperties
  const hasWords = chapter.title || chapter.count
  return (
    <section className={`chapter chapter-${chapter.id}`} style={style} data-chapter={chapter.id}>
      <div className="pin">
        {chapter.id === 'hero' && <Hero />}
        {chapter.id === 'end' && <Ending />}
        {chapter.id === 'september' && <Plusone />}
        {hasWords && (
          <div className="words">
            {chapter.kicker && <small>{chapter.kicker}</small>}
            <h2>
              {chapter.count ? (
                <>
                  {chapter.count.before && <span className="lead">{chapter.count.before}</span>}
                  <em data-count={chapter.count.to} data-format={chapter.count.format}>{formatCount(chapter.count.to, chapter.count.format)}</em>
                  {chapter.count.after}
                </>
              ) : chapter.title}
            </h2>
            {chapter.line && <p>{chapter.line}</p>}
          </div>
        )}
        {chapter.prints.map((print) => <PhotoPrint key={print.place ?? print.photo} print={print} />)}
      </div>
    </section>
  )
}

export function App() {
  const [ready, setReady] = useState(false)
  const [muted, setMuted] = useState(true)
  const track = useRef<HTMLElement>(null)
  const onReady = useCallback(() => setReady(true), [])

  useEffect(() => {
    if (track.current) director.attach(track.current)
    return () => director.detach()
  }, [])

  useEffect(() => {
    window.__yearOutPause = () => {
      audio.stop()
      setMuted(true)
    }
  }, [])

  return (
    <>
      <Stage onReady={onReady} />
      <div className={`loading ${ready ? 'is-done' : ''}`} aria-hidden={ready}>district</div>
      <header className="topbar">
        <div className="months" aria-hidden="true">{MONTHS.map((month) => <span key={month} />)}</div>
        <div className="topbar-row">
          <div className="actions">
            <button
              aria-label={muted ? 'Turn music on' : 'Turn music off'}
              onClick={() => {
                const next = !muted
                setMuted(next)
                if (next) {
                  audio.stop()
                } else {
                  audio.unlock()
                  audio.setMuted(false)
                  audio.play()
                }
              }}
            >
              {muted ? <SoundOff /> : <SoundOn />}
            </button>
            {native() && <button aria-label="Close" onClick={close}>×</button>}
          </div>
        </div>
      </header>
      <main className="track" ref={track}>
        {CHAPTERS.map((chapter) => <ChapterView key={chapter.id} chapter={chapter} />)}
      </main>
    </>
  )
}

function SoundOn() {
  return <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M4 9.5v5h3.6L12 18.6V5.4L7.6 9.5zM15 8.2a5 5 0 0 1 0 7.6l-1-1.2a3.4 3.4 0 0 0 0-5.2zM17.2 5.5a8.5 8.5 0 0 1 0 13l-1-1.2a7 7 0 0 0 0-10.6z" /></svg>
}

function SoundOff() {
  return <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M4 9.5v5h3.6L12 18.6V5.4L7.6 9.5zM15.2 9l1.1-1.1 2 2 2-2 1.1 1.1-2 2 2 2-1.1 1.1-2-2-2 2-1.1-1.1 2-2z" /></svg>
}
