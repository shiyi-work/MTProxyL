import React from 'react'
import ReactDOM from 'react-dom/client'
import { BrowserRouter } from 'react-router-dom'
import App from './App'
import './index.css'
import { installDomTranslator, locale } from './lib/i18n'

document.documentElement.lang = locale
const removeDomTranslator = installDomTranslator()

const basename = (window as any).__BASE_PATH__ || '/'

ReactDOM.createRoot(document.getElementById('root')!).render(
  <React.StrictMode>
    <BrowserRouter basename={basename}>
      <App />
    </BrowserRouter>
  </React.StrictMode>,
)

// 观察器在单页应用整个生命周期内运行，用于处理路由切换后的新页面。
void removeDomTranslator
