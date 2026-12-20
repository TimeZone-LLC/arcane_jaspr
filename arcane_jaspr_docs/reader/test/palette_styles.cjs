// Run against the original Jaspr and Lexicon sites plus the shared reader.
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open,select,original,reader,colorScheme} = require('./style_pages.cjs')

const sites = [
  ['arcane_jaspr/docs/','jaspr/docs',33],
  ['arcane_lexicon/guide/basics/installation/','lexicon/guide/basics/installation',21],
]

async function registry(page) {
  return page.evaluate(() => {
    for (const script of document.scripts) {
      const match = script.textContent.match(/function getStylesheetOptions\(\)\s*{\s*return (\[.*?\]);/s)
      if (match) return JSON.parse(match[1])
    }
    throw Error('Missing stylesheet registry')
  })
}

async function measure(page,reference) {
  return page.evaluate(async reference => {
    await document.fonts.ready
    await new Promise(done=>requestAnimationFrame(()=>requestAnimationFrame(done)))
    const root = document.querySelector(reference ? '.kb-style-slot-active' : '[aria-label=Article]')
    const title = root.querySelector('h1')
    const body = root.querySelector(reference ? '.prose p' : 'p')
    const ctx = document.createElement('canvas').getContext('2d')
    function rgba(value) {
      ctx.clearRect(0,0,1,1)
      ctx.fillStyle = value
      ctx.fillRect(0,0,1,1)
      return [...ctx.getImageData(0,0,1,1).data]
    }
    function fill(el) {
      for (let n=el;n;n=n.parentElement) {
        const color = rgba(getComputedStyle(n).backgroundColor)
        if (color[3]) return color
      }
      return [255,255,255,255]
    }
    function text(el) {
      const s = getComputedStyle(el)
      return [s.fontSize,s.fontWeight,s.lineHeight,parseFloat(s.letterSpacing)||0,...rgba(s.color)]
    }
    const heading = document.querySelector(reference
      ? '.kb-style-slot-active .kb-toc-panel .toc-title'
      : '[aria-label="Page contents"] [aria-label="On this page"]')
    const label = reference ? heading.querySelector('.arcane-text') || heading
      : [...heading.querySelectorAll('span')].find(n=>/^on this page$/i.test(n.textContent))
    const toc = getComputedStyle(label)
    // Compare the real inline code run. Padding characters change selection,
    // wrap positions and the text that gets copied to the clipboard.
    const inline = reference ? root.querySelector('.prose p code')
      : [...root.querySelectorAll('code')].find(n=>['html.dart','arcane_lexicon'].includes(n.textContent.trim()))
    if (!inline) throw Error('Missing inline code in '+location.href)
    const code = getComputedStyle(inline)
    const r = title.getBoundingClientRect()
    if (!reference) {
      for (const name of ['Reader theme','Palette']) {
        const picker = document.querySelector('[aria-label="'+name+'"]')
        if (!picker && name === 'Palette') continue
        const spans = [...picker.querySelectorAll('span')].filter(n=>!n.children.length && n.textContent.trim())
        const label = spans[0]
        const range = document.createRange()
        range.selectNodeContents(label)
        const arrow = spans.at(-1).getBoundingClientRect()
        if (label.scrollWidth > label.clientWidth || range.getBoundingClientRect().right + 2 > arrow.left) {
          throw Error(name+' label clipped or touching its arrow: '+label.textContent+' on '+location.hash)
        }
      }
    }
    const nav = reference ? root.querySelector('.kb-sidebar-panel')
      : document.querySelector('[aria-label="Documentation navigation"]')
    const install = reference
      ? [...nav.querySelectorAll('a.sidebar-link')].find(link=>link.innerText.trim().endsWith('Installation'))
      : nav.querySelector('a[aria-label="Installation"]')
    const glyph = install && [...install.querySelectorAll('span,i,svg')].find(x=>
      (x.classList.contains('sidebar-icon') || getComputedStyle(x).fontFamily.includes('ArcaneLucide')) &&
      x.getBoundingClientRect().width > 0)
    const iconWidth = glyph ? Math.round(glyph.getBoundingClientRect().width) : 0
    const date = [...root.querySelectorAll('div,span')].findLast(el=>
      el.textContent.includes('2025-01-11'))
    const edit = root.querySelector(reference ? '.kb-edit-link a' : 'a[aria-label="Edit this page"]')
    const editLabel = [...edit.querySelectorAll('span')].findLast(el=>el.textContent.trim()==='Edit this page')
    const digits = [getComputedStyle(title).fontVariantNumeric]
    if (date) {
      const run = [...date.childNodes].find(n=>n.textContent.includes('2025-01-11'))
      const range = document.createRange()
      range.selectNodeContents(run)
      digits.push(getComputedStyle(date).fontVariantNumeric,range.getBoundingClientRect().width)
    }
    return {
      digits,
      editInk:rgba(getComputedStyle(editLabel).color),
      title:text(title), body:text(body), fill:fill(title), iconWidth,
      contents:[label.innerText.trim(),toc.fontSize,toc.lineHeight,parseFloat(toc.letterSpacing)||0],
      inline:[inline.textContent,code.fontSize,code.padding,code.borderTopWidth,code.borderRadius],
      rect:[r.x,r.y,r.width,r.height], content:title.innerText.trim(),
      overflow:document.documentElement.scrollWidth-innerWidth,
    }
  },reference)
}

// Compare the platform face that actually painted the text. CSS may list
// unavailable fonts before falling back to the operating system.
async function fonts(session,reference) {
  const {root} = await session.send('DOM.getDocument')
  const prefix = reference ? '.kb-style-slot-active ' : '[aria-label=Article] '
  const selectors = ['h1',reference ? '.prose p' : 'p']
  const result = []
  for (const selector of selectors) {
    const {nodeId} = await session.send('DOM.querySelector',{nodeId:root.nodeId,selector:prefix+selector})
    const {fonts} = await session.send('CSS.getPlatformFontsForNode',{nodeId})
    const font = fonts.sort((a,b)=>b.glyphCount-a.glyphCount)[0]
    result.push(font.postScriptName || font.familyName)
  }
  return result
}

async function compare(browser,route,hash,count) {
  const pages = await Promise.all([
    open(browser,new URL('/'+route,original).href),open(browser,reader+'#/'+hash)
  ])
  const [source,app] = pages
  const sessions = await Promise.all(pages.map(async page=>{
    const session = await page.context().newCDPSession(page)
    await session.send('DOM.enable')
    await session.send('CSS.enable')
    return session
  }))
  const styles = await registry(source)
  assert.equal(styles.flatMap(style=>style.palettes).length,count)
  const failures = []
  for (const {id,palettes} of styles) {
    await select(app,id,false)
    for (const {id:palette,label} of palettes) {
      const key = [hash,id,palette,colorScheme].join('/')
      await source.evaluate(({id,palette})=>localStorage.setItem('arcane-palette-id-'+id,palette),{id,palette})
      await select(source,id,true)
      await source.waitForFunction(palette=>document.getElementById('arcane-root').dataset.arcanePalette===palette,palette)
      if (palettes.length>1) {
        await app.getByRole('button',{name:'Palette',exact:true}).click()
        const menu = app.getByRole('region',{name:'Palettes'})
        await menu.getByRole('button',{name:label,exact:true}).click()
        await menu.waitFor({state:'hidden'})
      }
      const [expected,actual] = await Promise.all(pages.map(async (page,i)=>{
        const result = await measure(page,!i)
        result.fonts = await fonts(sessions[i],!i)
        return result
      }))
      const differences = {}
      for (const field of Object.keys(expected)) {
        const ref = expected[field], measured = actual[field]
        if (field === 'rect' && ref.every((v,i)=>Math.abs(v-measured[i]) <= 1)) continue
        if (JSON.stringify(ref)!==JSON.stringify(measured)) differences[field] = [ref,measured]
      }
      if (Object.keys(differences).length) failures.push({key,differences})
      console.log(key,JSON.stringify(differences))
    }
    if (hash.startsWith('lexicon/')) {
      const headers = await Promise.all(pages.map(async (page,i)=>{
        await page.setViewportSize({width:375,height:900})
        await page.evaluate(async()=>{
          await document.fonts.ready
          await new Promise(done=>requestAnimationFrame(()=>requestAnimationFrame(done)))
        })
        const title = page.locator(i?'[aria-label=Article] h1':'.kb-style-slot-active h1').first()
        const bounds = await title.boundingBox()
        assert.ok(bounds, id+' phone title')
        return bounds
      }))
      for (const key of ['x','y','width','height']) {
        if (Math.abs(headers[0][key]-headers[1][key])>1) {
          failures.push({id,phone:key,headers})
        }
      }
      if (id === 'ascii') {
        const row = app.getByRole('button',{name:'Add Dependencies',exact:true})
        await row.waitFor()
        const toggle = app.getByRole('button',{name:'On this page',exact:true})
        await toggle.click()
        await row.waitFor({state:'hidden'})
        await toggle.click()
        await row.waitFor()
      }
      await Promise.all(pages.map(page=>page.setViewportSize({width:1440,height:920})))
    }
  }
  await Promise.all(pages.map(page=>page.close()))
  assert.deepEqual(failures,[])
}

async function run() {
  const browser = await chromium.launch()
  try {
    for (const args of sites) await compare(browser,...args)
  } finally {
    await browser.close()
  }
}
run().catch(e=>{console.error(e);process.exitCode=1})
