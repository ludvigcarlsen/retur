import { Link, Outlet } from 'react-router-dom'
import Mark from './assets/rutine_mark.svg?react'
import Bus from './assets/bus.svg?react'
import Tram from './assets/tram.svg?react'
import Metro from './assets/metro.svg?react'
import Rail from './assets/rail.svg?react'

export const CONTACT_EMAIL = 'hello@getrutine.app'
export const APP_STORE_URL = 'https://apps.apple.com/no/app/id6470313375'
export const PLAY_STORE_URL: string | null = null

function Brand({ className }: { className?: string }) {
  return (
    <Link to="/" className={`brand ${className ?? ''}`} aria-label="Rutine home">
      <Mark className="brand-mark" />
      <span className="brand-name">Rutine</span>
    </Link>
  )
}

export default function Layout() {
  return (
    <>
      <header className="site-header">
        <div className="container header-inner">
          <Brand />
          <nav className="header-nav">
            <a className="btn btn-primary btn-sm" href={APP_STORE_URL}>
              Get the app
            </a>
          </nav>
        </div>
      </header>

      <main>
        <Outlet />
      </main>

      <footer className="site-footer">
        <div className="container footer-inner">
          <div className="footer-brand">
            <Brand />
            <p>Live public transport on your home screen.</p>
          </div>
          <nav className="footer-links">
            <Link to="/privacy">Privacy policy</Link>
            <a href={`mailto:${CONTACT_EMAIL}`}>Contact</a>
          </nav>
        </div>
        <div className="container footer-fine">
          <span>© {new Date().getFullYear()} Rutine</span>
          <span className="footer-transit">
            <span className="footer-transit-glyphs" aria-hidden="true">
              <Bus />
              <Tram />
              <Metro />
              <Rail />
            </span>
            Real-time transit data provided by Entur.
          </span>
        </div>
      </footer>
    </>
  )
}
