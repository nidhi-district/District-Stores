/** The soundtrack is played live, and gains a layer as the year goes on. */
const ROOTS = [55, 43.65, 65.41, 49]
const CHORDS = [
  [220, 261.63, 329.63],
  [174.61, 220, 261.63],
  [261.63, 329.63, 392],
  [196, 246.94, 293.66],
]

class Soundtrack {
  private context?: AudioContext
  private master?: GainNode
  private music?: GainNode
  private filter?: BiquadFilterNode
  private noise?: AudioBuffer
  private timer?: number
  private nextStep = 0
  private step = 0
  private muted = false
  intensity = 0

  unlock() {
    if (!this.context) {
      const Context = window.AudioContext ?? (window as unknown as { webkitAudioContext: typeof AudioContext }).webkitAudioContext
      const context = new Context()
      this.context = context
      const compressor = context.createDynamicsCompressor()
      compressor.threshold.value = -16
      compressor.ratio.value = 5
      compressor.connect(context.destination)
      this.master = context.createGain()
      this.master.gain.value = this.muted ? 0 : 0.8
      this.master.connect(compressor)
      this.filter = context.createBiquadFilter()
      this.filter.type = 'lowpass'
      this.filter.frequency.value = 14000
      this.filter.connect(this.master)
      this.music = context.createGain()
      this.music.gain.value = 0.46
      this.music.connect(this.filter)
      const length = context.sampleRate
      this.noise = context.createBuffer(1, length, context.sampleRate)
      const data = this.noise.getChannelData(0)
      for (let i = 0; i < length; i++) data[i] = Math.random() * 2 - 1
    }
    void this.context.resume()
  }

  setMuted(muted: boolean) {
    this.muted = muted
    if (this.master && this.context) this.master.gain.setTargetAtTime(muted ? 0 : 0.8, this.context.currentTime, 0.02)
  }

  /** Rain and the cinema pull the music under water for a moment. */
  setMuffled(amount: number) {
    if (this.filter && this.context) this.filter.frequency.setTargetAtTime(14000 - amount * 13000, this.context.currentTime, 0.25)
  }

  play() {
    if (!this.context || this.timer) return
    this.nextStep = this.context.currentTime + 0.06
    this.timer = window.setInterval(() => this.schedule(), 25)
  }

  stop() {
    if (this.timer) window.clearInterval(this.timer)
    this.timer = undefined
  }

  reset() {
    this.step = 0
    this.intensity = 0
  }

  private schedule() {
    if (!this.context) return
    const sixteenth = 60 / (118 + this.intensity * 1.4) / 4
    while (this.nextStep < this.context.currentTime + 0.12) {
      this.playStep(this.step, this.nextStep)
      this.nextStep += sixteenth
      this.step++
    }
  }

  private playStep(step: number, time: number) {
    const beat = step % 16
    const bar = Math.floor(step / 16) % 4
    const level = this.intensity
    if (beat % 4 === 0) this.kick(time)
    if (level >= 1 && beat % 8 === 4) this.snare(time)
    if (level >= 2 && beat % 2 === 1) this.hat(time, beat % 4 === 3 ? 0.12 : 0.06)
    if ([0, 3, 6, 8, 11, 14].includes(beat)) this.bass(time, ROOTS[bar] * (beat === 14 ? 2 : 1))
    if (level >= 3) {
      const chord = CHORDS[bar]
      const note = chord[(step * (level >= 8 ? 5 : 3)) % chord.length] * (beat % 8 > 4 ? 2 : 1)
      if (beat % 2 === 0 || level >= 6) this.pluck(time, note, 0.07)
    }
    if (level >= 6 && beat === 0) CHORDS[bar].forEach((note) => this.pad(time, note))
    if (level >= 10 && [2, 5, 10, 13].includes(beat)) this.pluck(time, CHORDS[bar][2] * 4, 0.05)
  }

  private tone(type: OscillatorType, frequency: number, time: number, duration: number, volume: number, target?: AudioNode) {
    if (!this.context) return null
    const oscillator = this.context.createOscillator()
    const gain = this.context.createGain()
    oscillator.type = type
    oscillator.frequency.setValueAtTime(frequency, time)
    gain.gain.setValueAtTime(volume, time)
    gain.gain.exponentialRampToValueAtTime(0.0001, time + duration)
    oscillator.connect(gain).connect(target ?? this.music!)
    oscillator.start(time)
    oscillator.stop(time + duration + 0.02)
    return oscillator
  }

  private burst(time: number, duration: number, volume: number, type: BiquadFilterType, frequency: number, target?: AudioNode) {
    if (!this.context || !this.noise) return
    const source = this.context.createBufferSource()
    source.buffer = this.noise
    const filter = this.context.createBiquadFilter()
    filter.type = type
    filter.frequency.value = frequency
    const gain = this.context.createGain()
    gain.gain.setValueAtTime(volume, time)
    gain.gain.exponentialRampToValueAtTime(0.0001, time + duration)
    source.connect(filter).connect(gain).connect(target ?? this.music!)
    source.start(time, Math.random() * 0.5, duration + 0.02)
  }

  private kick(time: number) {
    const oscillator = this.tone('sine', 140, time, 0.2, 0.95)
    oscillator?.frequency.exponentialRampToValueAtTime(42, time + 0.09)
  }
  private snare(time: number) {
    this.burst(time, 0.14, 0.34, 'bandpass', 2100)
    this.tone('triangle', 196, time, 0.08, 0.16)
  }
  private hat(time: number, volume: number) {
    this.burst(time, 0.035, volume, 'highpass', 8200)
  }
  private bass(time: number, frequency: number) {
    this.tone('sawtooth', frequency, time, 0.18, 0.2)
    this.tone('sine', frequency, time, 0.2, 0.34)
  }
  private pluck(time: number, frequency: number, volume: number) {
    this.tone('square', frequency, time, 0.13, volume)
  }
  private pad(time: number, frequency: number) {
    this.tone('triangle', frequency, time, 1.6, 0.045)
  }

  pickup(combo: number) {
    if (!this.context) return
    const now = this.context.currentTime
    const scale = [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24]
    const note = 660 * 2 ** (scale[Math.min(combo, scale.length - 1)] / 12)
    this.tone('triangle', note, now, 0.16, 0.2, this.master)
    this.tone('sine', note * 2, now + 0.035, 0.13, 0.09, this.master)
  }

  hit() {
    if (!this.context) return
    const now = this.context.currentTime
    const oscillator = this.tone('sawtooth', 150, now, 0.26, 0.34, this.master)
    oscillator?.frequency.exponentialRampToValueAtTime(38, now + 0.22)
    this.burst(now, 0.2, 0.42, 'lowpass', 1100, this.master)
  }

  horn() {
    if (!this.context) return
    const now = this.context.currentTime
    ;[0, 0.17].forEach((offset) => {
      this.tone('square', 415, now + offset, 0.13, 0.09, this.master)
      this.tone('square', 523, now + offset, 0.13, 0.07, this.master)
    })
  }

  whoosh() {
    if (this.context) this.burst(this.context.currentTime, 0.34, 0.22, 'bandpass', 900, this.master)
  }

  boost() {
    if (!this.context) return
    const now = this.context.currentTime
    const oscillator = this.tone('sawtooth', 180, now, 0.55, 0.15, this.master)
    oscillator?.frequency.exponentialRampToValueAtTime(1400, now + 0.45)
  }

  boom(distance = 0) {
    if (!this.context) return
    const now = this.context.currentTime
    const volume = 0.3 * (1 - distance * 0.7)
    const oscillator = this.tone('sine', 110, now, 0.42, volume, this.master)
    oscillator?.frequency.exponentialRampToValueAtTime(30, now + 0.36)
    this.burst(now + 0.03, 0.5, volume * 0.4, 'highpass', 2600, this.master)
  }

  fanfare() {
    if (!this.context) return
    const now = this.context.currentTime
    ;[440, 554.37, 659.25, 880, 1108.73].forEach((note, index) => {
      this.tone('triangle', note, now + index * 0.1, 0.9, 0.14, this.master)
      this.tone('square', note / 2, now + index * 0.1, 0.4, 0.035, this.master)
    })
  }
}

export const audio = new Soundtrack()
