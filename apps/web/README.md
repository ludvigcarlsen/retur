# Rutine — web

Marketing landing page for the Rutine app. Vite + React + TypeScript, styled to mirror the app's design system (tokens in `src/index.css` track `lib/theme.dart`).

## Develop

```sh
npm install
npm run dev
```

## Build

```sh
npm run build   # type-checks, then outputs static files to dist/
```

## Deploy

Hosted on Railway as a static site: `npm start` serves `dist/` on `$PORT`.
