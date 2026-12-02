import react from '@vitejs/plugin-react'
import { defineConfig } from 'vite'

// One self-contained page: the app loads it offline, and the same file can be hosted for a public share link.
export default defineConfig({
  base: './',
  plugins: [react()],
  assetsInclude: ['**/*.bin'],
  server: { fs: { allow: ['..'] }, hmr: false },
  build: {
    target: 'es2022',
    assetsInlineLimit: 100_000_000,
    cssCodeSplit: false,
    chunkSizeWarningLimit: 4000,
  },
})
