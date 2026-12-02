import { createRoot } from 'react-dom/client'
import { App } from './App'
import { loadAtlas } from './atlas'
import './styles.css'

const faces = ['72px Anton', '600 16px "Be Vietnam Pro"', '700 16px "Be Vietnam Pro"', '800 16px "Be Vietnam Pro"']

// World signs are painted once, so their fonts have to be ready first.
Promise.all(faces.map((face) => document.fonts.load(face, 'District ₹0'))).then(loadAtlas).finally(() => {
  createRoot(document.getElementById('root')!).render(<App />)
})
