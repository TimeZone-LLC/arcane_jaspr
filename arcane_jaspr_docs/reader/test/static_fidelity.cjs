// npm install && node static_fidelity.cjs http://127.0.0.1:19857 /path/to/sites
// The reference server hosts /arcane_jaspr/ and /arcane_lexicon/. The sites
// directory contains both preview checkouts after building their static sites.
const assert = require('node:assert/strict')
const fs = require('node:fs')
const http = require('node:http')
const os = require('node:os')
const path = require('node:path')
const { chromium } = require('playwright')

const reference = new URL(process.argv[2] || 'http://127.0.0.1:19857').origin
const sites = path.resolve(process.argv[3] || path.join(__dirname, '../../../..'))
const targets = {
  arcane_jaspr: 'arcane_jaspr_docs/arcane_jaspr_docs_web/build/jaspr',
  arcane_lexicon: 'example/build/jaspr'
}
const mime = {
  '.js': 'text/javascript', '.css': 'text/css', '.html': 'text/html',
  '.json': 'application/json', '.svg': 'image/svg+xml', '.png': 'image/png',
  '.woff2': 'font/woff2', '.woff': 'font/woff', '.ttf': 'font/ttf',
  '.otf': 'font/otf', '.webp': 'image/webp'
}

function serve(dir) {
  return http.createServer((request, response) => {
    const url = new URL(request.url, 'http://localhost')
    let file = path.resolve(dir, '.' + decodeURIComponent(url.pathname))
    if (!file.startsWith(dir + path.sep)) return response.writeHead(404).end()
    if (fs.statSync(file, {throwIfNoEntry:false})?.isDirectory()) file = path.join(file,'index.html')
    if (!fs.statSync(file, {throwIfNoEntry:false})?.isFile()) return response.writeHead(404).end()
    response.setHeader('Content-Type', mime[path.extname(file)] || 'application/octet-stream')
    fs.createReadStream(file).pipe(response)
  })
}

async function load(browser, origin, route, viewport) {
  const page = await browser.newPage({viewport, colorScheme:'light', reducedMotion:'reduce'})
  await page.route('**/*', r => r.request().url().startsWith(origin + '/') ? r.continue() : r.abort())
  const response = await page.goto(origin + route)
  assert.ok(response.ok(), 'Cannot load ' + response.url())
  await page.addStyleTag({content:
    '*, *::before, *::after { animation: none !important; transition: none !important; caret-color: transparent !important; }'})
  return page
}

function registry(page) {
  return page.evaluate(() => {
    for (const script of document.scripts) {
      const match = script.textContent.match(/function getStylesheetOptions\(\)\s*{\s*return (\[.*?\]);/s)
      if (match) return JSON.parse(match[1]).flatMap(style =>
        style.palettes.map(p => ({id:style.id, palette:p.id})))
    }
    throw Error('Missing stylesheet registry')
  })
}

async function capture(page, variant) {
  if (variant) {
    await page.evaluate(({id,palette,mode}) => {
      const select = document.querySelector('.kb-style-slot-active [data-kb-stylesheet-select]')
      localStorage.setItem('arcane-palette-id-' + id, palette)
      select.value = id
      select.dispatchEvent(new Event('change', {bubbles:true}))
      if (!document.documentElement.classList.contains(mode)) {
        document.querySelector('.kb-style-slot-active [data-kb-theme-toggle]').click()
      }
    }, variant)
    await page.waitForFunction(({id,palette,mode}) => {
      const root = document.getElementById('arcane-root')
      return root.dataset.arcaneTheme === id && root.dataset.arcanePalette === palette &&
        root.classList.contains(mode) && ['arcane-theme-vars-','arcane-component-styles-'].every(prefix => {
          const sheet = document.getElementById(prefix + id + '-' + palette)
          return sheet && sheet.media === 'all' && sheet.sheet &&
            [...sheet.sheet.cssRules].every(rule => !(rule instanceof CSSImportRule) || rule.styleSheet)
        })
    }, variant, {timeout:10000})
  }
  await page.evaluate(async () => {
    const paint = () => new Promise(done => requestAnimationFrame(() => requestAnimationFrame(done)))
    await paint()
    await document.fonts.ready
    window.scrollTo(0,0)
    // Force a complete repaint after swapping palettes. Reusing the old
    // raster tiles can change a few edge pixels even on two identical pages.
    const html = document.documentElement
    const before = html.style.visibility
    html.style.visibility = 'hidden'
    await paint()
    html.style.visibility = before
    await paint()
    const prose = document.querySelector('.kb-style-slot-active .prose')
    if (!prose?.checkVisibility() || !prose.innerText.trim()) throw Error('Missing article')
  })
  return page.screenshot({animations:'disabled'})
}

// Byte equality is the fast path. Different PNG encodings can contain the
// same pixels, so compare decoded RGBA bytes before reporting a regression.
async function difference(canvasPage, [master,preview]) {
  if (master.equals(preview)) return null
  return canvasPage.evaluate(async data => {
    async function decode(png) {
      const image = await createImageBitmap(await (await fetch('data:image/png;base64,' + png)).blob())
      const canvas = new OffscreenCanvas(image.width,image.height)
      const ctx = canvas.getContext('2d')
      ctx.drawImage(image,0,0)
      return ctx.getImageData(0,0,image.width,image.height)
    }
    const [a,b] = await Promise.all(data.map(decode))
    if (a.width !== b.width || a.height !== b.height) throw Error('Image sizes differ')
    let pixels = 0, left = a.width, right = 0, top = a.height, bottom = 0
    const first = new Uint32Array(a.data.buffer), second = new Uint32Array(b.data.buffer)
    for (let i = 0; i < first.length; i++) {
      if (first[i] === second[i]) continue
      pixels++
      const x = i % a.width, y = Math.floor(i/a.width)
      left = Math.min(left,x)
      right = Math.max(right,x)
      top = Math.min(top,y)
      bottom = Math.max(bottom,y)
    }
    return pixels ? {pixels,left,top,right,bottom} : null
  },[master.toString('base64'),preview.toString('base64')])
}

async function main() {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(),'arcane-static-'))
  const server = serve(dir)
  let browser
  try {
    for (const [site, target] of Object.entries(targets)) {
      const root = path.resolve(sites,site,target)
      fs.accessSync(path.join(root,'index.html'))
      fs.symlinkSync(root,path.join(dir,site),'dir')
    }
    await new Promise((resolve,reject) => server.once('error',reject).listen(0,'127.0.0.1',resolve))
    const preview = 'http://127.0.0.1:' + server.address().port
    console.log('Comparing',reference,'with',preview)
    browser = await chromium.launch()
    const canvas = await browser.newPage()
    let total = 0, failures = 0
    for (const [route,count] of [
      ['/arcane_jaspr/docs/',33],
      ['/arcane_lexicon/guide/basics/installation/',21],
      ['/arcane_lexicon/',0],
      ['/arcane_jaspr/docs/components/button/',0]
    ]) {
      for (const viewport of [{width:1440,height:1000},{width:375,height:812}]) {
        const pages = await Promise.all([reference,preview].map(origin => load(browser,origin,route,viewport)))
        const [expected,actual] = await Promise.all(pages.map(registry))
        assert.deepEqual(actual,expected,route+' stylesheet options')
        if (count) assert.equal(expected.length,count,route+' palette count')
        const variants = count ? expected.flatMap(item =>
          ['light','dark'].map(mode => ({...item,mode}))) : [null]
        let changed = 0
        for (const variant of variants) {
          const label = [route,viewport.width,...Object.values(variant || {default:'default'})].join(' ')
          try {
            const images = await Promise.all(pages.map(page => capture(page,variant)))
            const diff = await difference(canvas,images)
            if (diff) {
              changed++
              console.error(label,diff)
            }
          } catch (error) {
            throw new Error(label,{cause:error})
          }
        }
        await Promise.all(pages.map(page => page.close()))
        total += variants.length
        failures += changed
        console.log(route,viewport.width,variants.length-changed + '/' + variants.length,'pixel-identical')
      }
    }
    console.log(total,'viewport comparisons,',failures,'mismatches')
    process.exitCode = failures ? 1 : 0
  } finally {
    if (browser) await browser.close()
    server.close()
    fs.rmSync(dir,{recursive:true,force:true})
  }
}

main().catch(error => { console.error(error); process.exitCode = 1 })
