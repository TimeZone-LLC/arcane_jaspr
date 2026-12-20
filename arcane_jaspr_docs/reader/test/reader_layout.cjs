// Compare the shared renderer with the original Jaspr introduction. Pass the
// two page URLs when running against independent builds on different ports.
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const path = require('node:path')
const fs = require('node:fs')
const [, , reader = 'http://127.0.0.1:19848/reader/',
  original = 'http://127.0.0.1:19848/arcane_jaspr/docs/', captures] = process.argv
const styles = {
  ascii: 'Ascii', minimalism: 'Minimalism', win95: 'Windows 95',
  neon: 'Neon', shadcn: 'Shadcn', neubrutalism: 'NeuBrutalism', neucomic: 'NeuComic'
}
const desktop = {width:1440,height:900}
async function checkPickers(page,id,width) {
  const compact = width <= 600
  const button = name => page.getByRole('button',{name,exact:true})
  if (compact) await button('Browse docs').click()
  const pair = [button('Reader theme'),button('Palette')]
  await Promise.all(pair.map(control=>control.waitFor()))
  // The drawer can replace its first layout after the fonts settle.
  // Resolve the controls again before reading their rectangles.
  await page.evaluate(async ()=>{
    await document.fonts.ready
    await new Promise(done=>requestAnimationFrame(()=>requestAnimationFrame(done)))
  })
  const boxes = await Promise.all(pair.map(async control=>{
    return control.evaluate(node=>{
      const r = node.getBoundingClientRect()
      const spans = [...node.querySelectorAll('span')].filter(n=>!n.children.length && n.textContent.trim())
      const range = document.createRange()
      range.selectNodeContents(spans[0])
      const label = range.getBoundingClientRect()
      const arrow = spans.at(-1).getBoundingClientRect()
      return {left:r.left,right:r.right,top:r.top,bottom:r.bottom,
        start:label.left-r.left,gap:arrow.left-label.right,end:r.right-arrow.right}
    })
  }))
  const [style,palette] = boxes
  const name = id+' '+width+' picker geometry '+JSON.stringify(boxes)
  const inset = id === 'ascii' ? 6 : 3
  for (const box of boxes) {
    assert.ok(box.left>=0 && box.right<=width && box.start>=inset &&
      box.end>=inset && box.gap>=2,name)
  }
  assert.ok(palette.left-style.right >= 3 || palette.top-style.bottom >= 8,name)
  if (compact) await button('Close navigation').click()
}
async function measure(page, reference) {
  return page.evaluate(async reference => {
    const paint = () => new Promise(done => requestAnimationFrame(() => requestAnimationFrame(done)))
    await paint()
    await document.fonts.ready
    await paint()
    const root = reference ? document.querySelector('.kb-style-slot-active') : document
    const rect = node => {
      const {x,y,width,height} = node.getBoundingClientRect()
      return [x,y,width,height]
    }
    const heading = rect(root.querySelector('h1'))
    if (innerWidth <= 900) return {heading}
    const nav = reference
      ? [...root.querySelectorAll('a.sidebar-link')].find(n => n.innerText.trim()==='Overview')
      : root.querySelector('[aria-label="Overview"]')
    const overview = rect(nav)
    if (reference) {
      // The reader replaces three top-level demo links with one Home row.
      // Measure the removed rows in each stylesheet at this viewport.
      const links = [...root.querySelectorAll('a.sidebar-link')]
      const top = title => rect(links.find(n => n.innerText.trim() === title))[1]
      overview[1] -= top('Styling') - top('Ascii')
    } else {
      const entries = [...root.querySelectorAll('[aria-label="Documentation navigation"] a')]
      const first = entries[0]
      if (first?.getAttribute('aria-label') !== 'Home' ||
          entries.some(el => ['Ascii','Minimalism'].includes(el.getAttribute('aria-label')))) {
        throw Error('Expected a single Home page above the documentation')
      }
    }
    return {heading, overview}
  },reference)
}
async function run() {
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  const failures = []
  try {
    const pages = await Promise.all([original,reader].map(async url => {
      const page = await browser.newPage({viewport:desktop, colorScheme:'light',reducedMotion:'reduce'})
      await page.goto(url, {waitUntil:'networkidle'})
      page.setDefaultTimeout(10000)
      return page
    }))
    const [source,app] = pages
    if (captures) fs.mkdirSync(captures,{recursive:true})
    for (const [id,label] of Object.entries(styles)) {
      await Promise.all(pages.map(page=>page.setViewportSize(desktop)))
      await source.locator('.kb-style-slot-active [data-kb-stylesheet-select]').first().selectOption(id)
      await source.waitForFunction(id => {
        const root = document.getElementById('arcane-root')
        const palette = root.dataset.arcanePalette
        if (root.dataset.arcaneTheme !== id ||
            document.querySelector('.kb-style-slot-active')?.dataset.kbStyleSlot !== id) return false
        // The active slot can change before its linked stylesheets load.
        return ['arcane-theme-vars-', 'arcane-component-styles-'].every(prefix => {
          const link = document.getElementById(prefix + id + '-' + palette)
          return link?.media === 'all' && link.sheet &&
            [...link.sheet.cssRules].every(rule => !(rule instanceof CSSImportRule) || rule.styleSheet)
        })
      },id)
      await app.locator('[aria-label="Reader theme"]').click()
      await app.locator('[aria-label="Stylesheets"]').getByRole('button',{name:label,exact:true}).click()
      await Promise.all(pages.map(page=>page.mouse.move(0,0)))
      for (const width of [1440,1160,901,721,601,600,375]) {
        await Promise.all(pages.map(page=>page.setViewportSize({...desktop,width})))
        const [expected,actual] = await Promise.all(pages.map((p,i)=>measure(p,i===0)))
        if (captures) await Promise.all(pages.map((p,i)=>p.screenshot({
          path:path.join(captures,id+'-'+width+'-'+(i?'reader':'original')+'.png')
        })))
        await checkPickers(app,id,width)
        // The legacy Win95 mobile site reserves an offscreen sidebar.
        if (width<=900 && id==='win95') {
          const [left,,column] = actual.heading
          assert.ok(left>=0 && column>=width-60 && left+column<=width+1, 'Win95 needs a readable mobile column')
          continue
        }
        for (const [name,box] of Object.entries(expected)) {
          if (width===901 && id==='neubrutalism' && name==='heading') {
            // The original 384px word overflows this 308px column. Preserve
            // the same font and line height while keeping both lines inside.
            const fits = await app.locator('h1').first().evaluate(h => {
              const range = document.createRange()
              range.selectNodeContents(h)
              const bounds = h.getBoundingClientRect()
              const lines = [...range.getClientRects()]
              return lines.length===2 && lines.every(line =>
                line.left>=bounds.left-1 && line.right<=bounds.right+1)
            })
            assert.ok(fits,'NeuBrutalism heading exceeds the available column')
            box[3] *= 2
          }
          const deltas = box.map((value,i)=>Math.abs(value-actual[name][i]))
          if (deltas.some(d=>d>2)) failures.push([id,width,name,box,actual[name]])
        }
      }
    }
    assert.deepEqual(failures,[])
    console.log('Reader heading and navigation geometry passed for all seven styles.')
  } finally {
    await browser.close()
  }
}
run().catch(error => {console.error(error); process.exitCode=1})
