import { CONTACT_EMAIL } from '../Layout'

export default function Privacy() {
  return (
    <section className="prose container">
      <h1>Privacy policy</h1>
      <p className="lead">
        Rutine is built to work without an account and without a server that
        stores your data.
      </p>

      <h2>Location</h2>
      <p>
        The app and its home-screen widget use your device location to find
        nearby stops and to choose the journey that fits where you are. Location
        is processed on your device and is sent only to the transit data provider
        as part of a departure or journey lookup. Rutine does not keep your
        location or share it with anyone else.
      </p>

      <h2>What stays on your device</h2>
      <p>
        Your saved places and journeys are stored locally on your device.
        Removing the app removes them. Rutine has no login and no account.
      </p>

      <h2>Transit data</h2>
      <p>
        Departure and journey information comes from Entur, Norway's national
        transit data service. The requests needed to show departures are sent to
        Entur. See{' '}
        <a
          href="https://om.entur.no/personvern"
          target="_blank"
          rel="noopener noreferrer"
        >
          Entur's privacy policy
        </a>{' '}
        for how they handle those requests.
      </p>

      <h2>No tracking</h2>
      <p>
        Rutine contains no advertising and no third-party analytics or tracking.
        Nothing you do in the app is sent to us or to a marketing service.
      </p>

      <h2>Changes</h2>
      <p>
        If this policy changes, the updated version will be posted on this page.
      </p>

      <h2>Contact</h2>
      <p>
        Questions about privacy? Reach out at{' '}
        <a href={`mailto:${CONTACT_EMAIL}`}>{CONTACT_EMAIL}</a>.
      </p>
    </section>
  )
}
