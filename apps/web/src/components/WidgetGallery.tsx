import type { ReactElement } from 'react'
import Bus from '../assets/bus.svg?react'
import Tram from '../assets/tram.svg?react'
import Metro from '../assets/metro.svg?react'
import Rail from '../assets/rail.svg?react'
import dotUrl from '../assets/dot.svg'
import pinUrl from '../assets/pin.svg'

type Mode = 'bus' | 'tram' | 'metro' | 'rail'

const MODE_COLOR: Record<Mode, string> = {
  bus: 'rgb(230, 0, 0)',
  tram: 'rgb(11, 145, 239)',
  rail: 'rgb(0, 48, 135)',
  metro: 'rgb(236, 112, 12)',
}

const MODE_ICON: Record<Mode, ReactElement> = {
  bus: <Bus />,
  tram: <Tram />,
  metro: <Metro />,
  rail: <Rail />,
}

interface Leg {
  mode: Mode
  line: string
  dest?: string
}

interface Journey {
  depart: string
  countdown: string
  arrive: string
  from: string
  to: string
  legs: Leg[]
}

const JOURNEYS: Journey[] = [
  {
    depart: '08:12',
    countdown: 'in 4 min',
    arrive: '08:41',
    from: 'Home',
    to: 'Work',
    legs: [
      { mode: 'bus', line: '31', dest: 'Grorud' },
      { mode: 'metro', line: '4', dest: 'Bergkrystallen' },
    ],
  },
  {
    depart: '17:05',
    countdown: 'in 12 min',
    arrive: '17:33',
    from: 'Gym',
    to: 'Home',
    legs: [{ mode: 'tram', line: '17', dest: 'Sinsen' }],
  },
  {
    depart: '10:28',
    countdown: 'in 20 min',
    arrive: '11:03',
    from: 'Home',
    to: 'Mamma',
    legs: [{ mode: 'rail', line: 'R10', dest: 'Lillestrøm' }],
  },
]

function Rail2() {
  return (
    <div className="hw-rail" aria-hidden="true">
      <img className="hw-dot" src={dotUrl} alt="" />
      <img className="hw-pin" src={pinUrl} alt="" />
    </div>
  )
}

function Legs({ legs }: { legs: Leg[] }) {
  return (
    <div className="hw-legs">
      {legs.map((leg, i) => (
        <div className="hw-leg" key={i}>
          <span className="hw-chip" style={{ background: MODE_COLOR[leg.mode] }}>
            <span className="hw-chip-icon">{MODE_ICON[leg.mode]}</span>
            <span className="hw-line">{leg.line}</span>
          </span>
          {leg.dest && <span className="hw-dest">{leg.dest}</span>}
        </div>
      ))}
    </div>
  )
}

function Medium({ data }: { data: Journey }) {
  return (
    <div className="hw hw-md">
      <div className="hw-main">
        <div className="hw-times">
          <div className="hw-depart">
            <span className="hw-time">{data.depart}</span>
            <span className="hw-countdown">{data.countdown}</span>
          </div>
          <span className="hw-arrive">{data.arrive}</span>
        </div>
        <div className="hw-route">
          <Rail2 />
          <div className="hw-names">
            <span>{data.from}</span>
            <span>{data.to}</span>
          </div>
        </div>
      </div>
      <Legs legs={data.legs} />
    </div>
  )
}

function Small() {
  return (
    <div className="hw hw-sm">
      <div className="hw-route hw-route-sm">
        <Rail2 />
        <div className="hw-names hw-names-sm">
          <span>Gym</span>
          <span className="hw-to">Home</span>
        </div>
      </div>
      <div className="hw-center">
        <span className="hw-time">17:05</span>
        <span className="hw-countdown">in 12 min</span>
      </div>
      <Legs legs={[{ mode: 'tram', line: '17', dest: 'Sinsen' }]} />
    </div>
  )
}

function Board() {
  const rows: { legs: Leg[]; time: string; now?: boolean }[] = [
    { legs: [{ mode: 'bus', line: '31', dest: 'Grorud' }], time: 'in 3 min', now: true },
    { legs: [{ mode: 'metro', line: '4', dest: 'Vestli' }], time: '16:48' },
    { legs: [{ mode: 'tram', line: '17', dest: 'Sinsen' }], time: '16:55' },
  ]
  return (
    <div className="hw hw-board">
      <div className="hw-board-head">
        <span className="hw-bn">Work</span>
        <span className="hw-brail" aria-hidden="true">
          <img className="hw-dot" src={dotUrl} alt="" />
          <span className="hw-bline" />
          <img className="hw-pin" src={pinUrl} alt="" />
        </span>
        <span className="hw-bn">Home</span>
      </div>
      <div className="hw-rows">
        {rows.map((r, i) => (
          <div className="hw-row" key={i}>
            <Legs legs={r.legs} />
            <span className={`hw-row-time ${r.now ? 'is-now' : ''}`}>{r.time}</span>
          </div>
        ))}
      </div>
    </div>
  )
}

export default function WidgetShowcase() {
  const items = [<Small />, <Medium data={JOURNEYS[0]} />, <Board />]
  return (
    <div className="showcase-stage">
      {items.map((el, i) => (
        <div className="stage-item" style={{ ['--i' as string]: i }} key={i}>
          {el}
        </div>
      ))}
    </div>
  )
}
