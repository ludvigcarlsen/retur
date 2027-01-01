import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'
import svgr from 'vite-plugin-svgr'

export default defineConfig({
  plugins: [
    react(),
    svgr({
      svgrOptions: {
        svgProps: { fill: 'currentColor' },
        replaceAttrValues: {
          white: 'currentColor',
          '#E1E2EC': 'currentColor',
          '#e1e2ec': 'currentColor',
          '#000': 'currentColor',
          '#000000': 'currentColor',
        },
      },
    }),
  ],
})
