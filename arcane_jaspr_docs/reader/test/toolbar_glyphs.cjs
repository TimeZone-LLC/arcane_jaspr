// node toolbar_glyphs.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open,select,resize,themes,original,reader,colorScheme} = require('./style_pages.cjs')

// The original paints ASCII marks with pseudo-elements and Lucide with
// an icon font. Compare the visible glyph, excluding hidden mode variants.
function measure(bar,{source,id,paused}) {
  const ascii = id === 'ascii'
  function glyph(originalSelector,readerSelector,pseudo) {
    const root = bar.querySelector(source ? originalSelector : readerSelector)
    if (!root) throw Error('Missing control '+(source ? originalSelector : readerSelector))
    if (source && pseudo) {
      const style = getComputedStyle(root,pseudo)
      return [style.content.split('"')[1],style.fontSize,style.color]
    }
    const leaves = [...root.querySelectorAll('*')].filter(el =>
      !el.childElementCount && el.textContent.trim() && el.getBoundingClientRect().width)
    const el = originalSelector === '.kb-style-switcher' ? leaves.at(-1) : leaves[0] || root
    const style = getComputedStyle(el)
    if (id === 'win95') {
      // A 24px font can stretch a 22px control unless centered independently.
      const box = root.getBoundingClientRect()
      const mark = el.getBoundingClientRect()
      const dx = mark.x + mark.width/2 - box.x - box.width/2
      const dy = mark.y + mark.height/2 - box.y - box.height/2
      if (Math.abs(dx) > .5 || Math.abs(dy) > .5) throw Error('Off-center '+originalSelector)
      return [el.textContent.trim(),style.fontSize,style.color,box.width,box.height]
    }
    return [el.textContent.trim(),style.fontSize,style.color]
  }
  const icons = {
    mode:glyph('.kb-theme-toggle','[aria-label$=" mode"]'),
  }
  if (innerWidth <= 900) {
    icons.drawer = glyph('.kb-hamburger','[aria-label="Browse docs"]',ascii && '::before')
  } else {
    const search = 'span:has(> span > input[type=search])'
    if (id === 'win95') {
      // The original uses transparent Lucide text under a pixel-art SVG.
      const el = bar.querySelector(source ? '.kb-search-icon i' : search+' [aria-hidden=true]')
      const style = getComputedStyle(el)
      const svg = style.backgroundImage.match(/^url\("data:image\/svg\+xml,([^"]+)"\)$/)
      if (source && !svg) throw Error('Missing original Win95 search SVG')
      icons.search = [style.width,style.height,svg && decodeURIComponent(svg[1])]
    } else {
      icons.search = glyph('.kb-search-icon',search,ascii && '::before')
    }
    if (ascii) {
      icons.theme = glyph('.kb-style-switcher','[aria-label="Reader theme"]','::before')
      icons.palette = glyph('.kb-style-switcher','[aria-label="Palette"]','::after')
    }
  }
  if (!ascii || innerWidth > 448) {
    icons.github = glyph('.kb-topbar-github','[aria-label="GitHub"]',ascii && '::before')
  }
  if (ascii) {
    icons.motion = glyph('.ascii-motion-toggle','[aria-label$=" motion"]','::before')
    if (paused) icons.spark = glyph('.kb-topbar-brand','[aria-label="ArcaneJaspr"]','::before')
  }
  return icons
}

async function run() {
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  try {
    const [source,page] = await Promise.all([
      open(browser,original+'docs/'),open(browser,reader+'#/jaspr/docs'),
    ])
    const originalBar = source.locator('.kb-style-slot-active .kb-topbar')
    const readerBar = page.locator('.reader-toolbar')
    const failures = []
    for (const id of Object.keys(themes)) {
      const ascii = id === 'ascii'
      await Promise.all([select(source,id,true),select(page,id,false)])
      const compare = async (width,paused=false) => {
        await Promise.all([resize(source,width,920),resize(page,width,920)])
        const expected = await originalBar.evaluate(measure,{source:true,id,paused})
        const actual = await readerBar.evaluate(measure,{source:false,id,paused})
        for (const [key,value] of Object.entries(expected)) {
          if (JSON.stringify(actual[key]) !== JSON.stringify(value)) {
            failures.push({id,width,paused,key,expected:value,actual:actual[key]})
          }
        }
      }
      await compare(375)
      await compare(1440)
      if (ascii) {
        await originalBar.locator('.ascii-motion-toggle').click()
        await readerBar.getByRole('button',{name:'Pause motion'}).click()
        await readerBar.getByRole('button',{name:'Resume motion'}).waitFor()
        await Promise.all([source.mouse.move(0,0),page.mouse.move(0,0)])
        await compare(1440,true)
        await originalBar.locator('.ascii-motion-toggle').click()
        await readerBar.getByRole('button',{name:'Resume motion'}).click()
        await readerBar.getByRole('button',{name:'Pause motion'}).waitFor()
      }
    }
    // The system preference makes the toolbar mark inert on both sites.
    await Promise.all([source.emulateMedia({reducedMotion:'reduce'}),page.emulateMedia({reducedMotion:'reduce'})])
    await source.reload({waitUntil:'networkidle'})
    await Promise.all([select(source,'ascii',true),select(page,'ascii',false)])
    const dot = await originalBar.locator('.ascii-motion-toggle:disabled')
      .evaluate(el=>getComputedStyle(el,'::before').content.split('"')[1])
    assert.equal(dot,'·')
    assert.equal(await readerBar.getByRole('button',{name:/motion/}).count(),0)
    assert.equal(await readerBar.getByText(dot,{exact:true}).count(),1)
    assert.deepEqual(failures,[])
    console.log('Jaspr toolbar glyphs, sizes and colors passed across seven themes ('+colorScheme+').')
  } finally {
    await browser.close()
  }
}
run().catch(error=>{console.error(error);process.exitCode=1})
