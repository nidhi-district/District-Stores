// Folds the Vite build into one HTML file and copies it into the iOS app's resources.
import { copyFileSync, readFileSync, readdirSync, statSync, writeFileSync } from 'node:fs'
import { dirname, join, resolve } from 'node:path'
import { fileURLToPath } from 'node:url'

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..')
const dist = join(root, 'dist')
const assets = join(dist, 'assets')
const files = readdirSync(assets)
const script = files.find((file) => file.endsWith('.js'))
const style = files.find((file) => file.endsWith('.css'))
if (!script || !style) throw new Error('Expected one JS and one CSS file in dist/assets')

let html = readFileSync(join(dist, 'index.html'), 'utf8')
const js = readFileSync(join(assets, script), 'utf8').replaceAll('</script', '<\\/script')
const css = readFileSync(join(assets, style), 'utf8')

html = html.replace(/<link rel="stylesheet"[^>]*>/, () => `<style>${css}</style>`)
html = html.replace(/<script type="module"[^>]*><\/script>/, '')
html = html.replace('</body>', () => `<script type="module">${js}</script></body>`)

const single = join(dist, 'year-out.html')
writeFileSync(single, html)
const target = resolve(root, '..', 'MyApp', 'YearOutGame.html')
copyFileSync(single, target)
console.log(`YearOutGame.html: ${(statSync(target).size / 1024 / 1024).toFixed(2)} MB`)
