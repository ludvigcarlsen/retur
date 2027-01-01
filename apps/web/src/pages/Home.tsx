import WidgetShowcase from '../components/WidgetGallery'
import { APP_STORE_URL, PLAY_STORE_URL } from '../Layout'

function AppleMark() {
  return (
    <svg className="btn-mark" viewBox="4.4 3 15.2 18" fill="currentColor" aria-hidden="true">
      <path d="M17.05 20.28c-.98.95-2.05.8-3.08.35-1.09-.46-2.09-.48-3.24 0-1.44.62-2.2.44-3.06-.35C2.79 15.25 3.51 7.59 9.05 7.31c1.35.07 2.29.74 3.08.8 1.18-.24 2.31-.93 3.57-.84 1.51.12 2.65.72 3.4 1.8-3.12 1.87-2.38 5.98.48 7.13-.57 1.5-1.31 2.99-2.53 4.08M12.03 7.25c-.15-2.23 1.66-4.07 3.74-4.25.29 2.58-2.34 4.5-3.74 4.25" />
    </svg>
  )
}

function PlayMark() {
  return (
    <svg className="btn-mark" viewBox="1.2 0 21.5 24" fill="currentColor" aria-hidden="true">
      <path d="M22.018 13.298l-3.919 2.218-3.515-3.493 3.543-3.521 3.891 2.202a1.49 1.49 0 0 1 0 2.594zM1.337.924a1.486 1.486 0 0 0-.112.568v21.017c0 .217.045.419.124.6l11.155-11.087zm12.207 10.065l3.258-3.238L3.45.195a1.466 1.466 0 0 0-.946-.114zm0 2.067l-11 10.933c.298.036.612-.016.9-.18l13.362-7.562z" />
    </svg>
  )
}

export default function Home() {
  return (
    <section className="hero container">
      <div className="hero-copy">
        <h1>See your everyday journeys on your Home&nbsp;Screen</h1>
        <p className="lead">
          Rutine puts live transit departures directly on your home-screen
          widget.
        </p>
        <div className="btn-row">
          <a className="btn btn-primary" href={APP_STORE_URL}>
            <AppleMark />
            App Store
          </a>
          {PLAY_STORE_URL && (
            <a className="btn btn-ghost" href={PLAY_STORE_URL}>
              <PlayMark />
              Google Play
            </a>
          )}
        </div>
      </div>
      <div className="hero-art">
        <div className="hero-glow" aria-hidden="true" />
        <WidgetShowcase />
      </div>
    </section>
  )
}
