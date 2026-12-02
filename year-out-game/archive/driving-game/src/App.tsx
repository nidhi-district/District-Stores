import { useCallback, useEffect, useRef, useState } from 'react'
import { atlas, MEMORIES } from './atlas'
import { audio } from './audio'
import { MONTHS, native, rankFor, rupees, year } from './data'
import { shareRun } from './share'
import { Stage } from './Stage'
import { useGame } from './store'
import type { Game } from './world/Game'

const close = () => native()?.postMessage({ type: 'close' })
const recap = () => native()?.postMessage({ type: 'recap' })

function Controls({ game }: { game: Game | null }) {
  const phase = useGame((state) => state.phase)
  const start = useRef<{ x: number; y: number; used: boolean } | null>(null)

  useEffect(() => {
    const onKey = (event: KeyboardEvent) => {
      if (event.key === 'ArrowLeft') game?.steer(-1)
      if (event.key === 'ArrowRight') game?.steer(1)
      if (event.key === 'ArrowUp' || event.key === ' ') game?.jump()
    }
    window.addEventListener('keydown', onKey)
    return () => window.removeEventListener('keydown', onKey)
  }, [game])

  if (phase !== 'play' && phase !== 'countdown') return null
  return (
    <div
      className="touch"
      data-testid="touch"
      onPointerDown={(event) => {
        start.current = { x: event.clientX, y: event.clientY, used: false }
        event.currentTarget.setPointerCapture(event.pointerId)
      }}
      onPointerMove={(event) => {
        const from = start.current
        if (!from || from.used) return
        const dx = event.clientX - from.x
        const dy = event.clientY - from.y
        if (Math.max(Math.abs(dx), Math.abs(dy)) < 22) return
        from.used = true
        if (Math.abs(dx) > Math.abs(dy)) game?.steer(dx < 0 ? -1 : 1)
        else if (dy < 0) game?.jump()
      }}
      onPointerUp={(event) => {
        const from = start.current
        start.current = null
        if (!from || from.used) return
        const width = event.currentTarget.clientWidth
        if (event.clientX < width * 0.34) game?.steer(-1)
        else if (event.clientX > width * 0.66) game?.steer(1)
        else game?.jump()
      }}
    />
  )
}

function Hud({ game }: { game: Game | null }) {
  const phase = useGame((state) => state.phase)
  const month = useGame((state) => state.month)
  const caught = useGame((state) => state.caught)
  const combo = useGame((state) => state.combo)
  const saved = useGame((state) => state.saved)
  const boosting = useGame((state) => state.boosting)
  const muted = useGame((state) => state.muted)
  const callout = useGame((state) => state.callout)
  const toast = useGame((state) => state.toast)
  const postcard = useGame((state) => state.postcard)
  if (phase !== 'play' && phase !== 'countdown') return null

  return (
    <div className={`hud ${boosting ? 'is-boosting' : ''}`}>
      <div className="months" role="img" aria-label={`${MONTHS[month]}, month ${month + 1} of 12`}>
        {MONTHS.map((name, index) => (
          <span key={name} className={index < month ? 'done' : index === month ? 'now' : ''} />
        ))}
      </div>
      <div className="topbar">
        <div className="score" aria-label={`${caught} of ${year.outings} plans caught`}>
          <TicketIcon />
          <b key={caught} className="pop">{caught}</b>
          <small>/{year.outings}</small>
        </div>
        <div className="month-name">{MONTHS[month]}</div>
        <div className="actions">
          <button
            aria-label={muted ? 'Turn sound on' : 'Turn sound off'}
            onClick={() => {
              const next = !muted
              audio.setMuted(next)
              useGame.setState({ muted: next })
            }}
          >
            {muted ? <SoundOff /> : <SoundOn />}
          </button>
          <button aria-label="Pause" onClick={() => game?.pause()}>
            <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M7 5h3.4v14H7zM13.6 5H17v14h-3.4z" /></svg>
          </button>
        </div>
      </div>
      {saved > 0 && saved < year.saved && <div className="saved-pill">{rupees(saved)} saved</div>}
      {combo >= 3 && <div key={combo} className="combo">×{combo}</div>}
      {callout && (
        <div key={callout.id} className="callout" style={{ '--tone': callout.color } as React.CSSProperties}>
          <small>{callout.kicker}</small>
          <strong>{callout.title}</strong>
          <p>{callout.line}</p>
        </div>
      )}
      {toast && <div key={toast.id} className="toast">{toast.text}</div>}
      {postcard && (
        <figure key={postcard.id} className="postcard" aria-live="polite">
          <img src={atlas.thumb(postcard.memory)} alt="" />
          <figcaption>
            <b>{MEMORIES[postcard.memory].name}</b>
            <span>{postcard.note}</span>
          </figcaption>
        </figure>
      )}
    </div>
  )
}

function Countdown() {
  const phase = useGame((state) => state.phase)
  const count = useGame((state) => state.count)
  if (phase !== 'countdown') return null
  return (
    <div className="countdown" aria-live="assertive">
      <b key={count}>{count}</b>
      <p>Swipe to steer. Swipe up to jump.</p>
    </div>
  )
}

function Intro({ game }: { game: Game | null }) {
  const phase = useGame((state) => state.phase)
  if (phase !== 'intro') return null
  return (
    <section className="screen intro">
      <button className="close" aria-label="Close" onClick={close}>×</button>
      <div className="brand">district</div>
      <div className="intro-copy">
        <small>{year.year}, on the road</small>
        <h1>Your<br />Year<br />Out</h1>
        <p>Your city is a sketch. Catch your <b>{year.outings} plans</b> to colour in everywhere you went.</p>
      </div>
      <div className="intro-bottom">
        <div className="how">
          <span><i>↔</i> Steer</span>
          <span><i>↑</i> Jump</span>
          <span><i>◆</i> Colour your city</span>
        </div>
        <button className="primary" disabled={!game} onClick={() => game?.start()}>Start driving</button>
        {native() && <button className="link" onClick={recap}>Just show me my year</button>}
      </div>
    </section>
  )
}

function Paused({ game }: { game: Game | null }) {
  const phase = useGame((state) => state.phase)
  if (phase !== 'paused') return null
  return (
    <section className="screen paused">
      <h2>Plans on hold</h2>
      <button className="primary" onClick={() => game?.resume()}>Keep driving</button>
      <button className="secondary" onClick={() => game?.finishNow()}>Skip to the end</button>
      <button className="link" onClick={() => { close(); game?.reset(); useGame.setState({ phase: 'intro' }) }}>Leave</button>
    </section>
  )
}

function Result({ game }: { game: Game | null }) {
  const phase = useGame((state) => state.phase)
  const caught = useGame((state) => state.caught)
  const best = useGame((state) => state.bestCombo)
  const hits = useGame((state) => state.hits)
  const places = useGame((state) => state.places)
  const [busy, setBusy] = useState(false)
  if (phase !== 'result') return null
  const rank = rankFor(caught, year.outings)
  return (
    <section className="screen result">
      <button className="close" aria-label="Close" onClick={close}>×</button>
      <div className="ticket">
        <div className="ticket-top">
          <header><span>ADMIT ONE</span><span>{year.year}</span></header>
          <h2>{year.name} caught<br /><em>{caught}</em> of {year.outings} plans</h2>
          <div className="rank">{rank.title}</div>
          <p>{rank.line}</p>
          {places.length > 0 && (
            <div className="places" role="img" aria-label={`You went to ${places.slice(0, 5).map((memory) => MEMORIES[memory].name).join(', ')}`}>
              {places.slice(0, 5).map((memory) => <img key={memory} src={atlas.thumb(memory)} alt="" />)}
            </div>
          )}
        </div>
        <div className="ticket-stats">
          <div><b>{best}</b><span>Best streak</span></div>
          <div><b>{hits}</b><span>Couch hits</span></div>
          <div><b>{rupees(year.saved)}</b><span>Saved</span></div>
        </div>
      </div>
      <div className="result-actions">
        <button
          className="primary"
          disabled={busy}
          onClick={async () => {
            setBusy(true)
            await shareRun(caught, best)
            setBusy(false)
          }}
        >
          Dare a friend to beat it
        </button>
        <div className="row">
          <button className="secondary" onClick={() => game?.start()}>Drive again</button>
          {native() && <button className="secondary" onClick={recap}>Watch my year</button>}
        </div>
      </div>
    </section>
  )
}

function TicketIcon() {
  return (
    <svg viewBox="0 0 24 24" aria-hidden="true">
      <path d="M3 7.5A1.5 1.5 0 0 1 4.5 6h15A1.5 1.5 0 0 1 21 7.5V10a2 2 0 0 0 0 4v2.5a1.5 1.5 0 0 1-1.5 1.5h-15A1.5 1.5 0 0 1 3 16.5V14a2 2 0 0 0 0-4z" />
    </svg>
  )
}

function SoundOn() {
  return <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M4 9.5v5h3.6L12 18.6V5.4L7.6 9.5zM15 8.2a5 5 0 0 1 0 7.6l-1-1.2a3.4 3.4 0 0 0 0-5.2zM17.2 5.5a8.5 8.5 0 0 1 0 13l-1-1.2a7 7 0 0 0 0-10.6z" /></svg>
}

function SoundOff() {
  return <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M4 9.5v5h3.6L12 18.6V5.4L7.6 9.5zM15.2 9l1.1-1.1 2 2 2-2 1.1 1.1-2 2 2 2-1.1 1.1-2-2-2 2-1.1-1.1 2-2z" /></svg>
}

export function App() {
  const [game, setGame] = useState<Game | null>(null)
  const ready = useCallback((value: Game) => setGame(value), [])

  useEffect(() => {
    window.__yearOutPause = () => game?.pause()
    const onHide = () => {
      if (document.hidden) game?.pause()
    }
    document.addEventListener('visibilitychange', onHide)
    return () => document.removeEventListener('visibilitychange', onHide)
  }, [game])

  return (
    <main className="app">
      <Stage onReady={ready} />
      <Controls game={game} />
      <Hud game={game} />
      <Countdown />
      <Intro game={game} />
      <Paused game={game} />
      <Result game={game} />
    </main>
  )
}
