// node sidebar_labels.cjs [reader-root] [--webkit] [--dark]
const assert = require('node:assert/strict')
const {chromium,webkit} = require('playwright')
const {open,resize,select,colorScheme,themes} = require('./style_pages.cjs')
const base = (process.argv.slice(2).find(arg=>!arg.startsWith('--')) ||
  'http://127.0.0.1:19848/reader/').replace(/\/?$/, '/')

// An anchor can span the whole sidebar while its inner flex row collapses
// to a single glyph. Measure the text fragments independently of the target.
function measure(nav,labels) {
  const links = [...nav.querySelectorAll('a')]
  const range = document.createRange()
  return labels.map(label=>{
    const link = links.find(a=>a.getAttribute('aria-label')===label)
    const text = link && [...link.querySelectorAll('span')].find(el=>el.textContent.trim()===label)
    if (!text) throw Error('Missing sidebar label '+label)
    range.selectNodeContents(text)
    const lines = new Set([...range.getClientRects()].map(rect=>Math.round(rect.top))).size
    const ink = range.getBoundingClientRect()
    const box = link.getBoundingClientRect()
    const fits = ink.left>=box.left-1 && ink.right<=box.right+1 &&
      ink.top>=box.top-1 && ink.bottom<=box.bottom+1
    return {label,lines,width:box.width,height:box.height,textWidth:ink.width,fits}
  })
}

async function check(browser,site) {
  const jaspr = site==='jaspr'
  const route = jaspr ? 'docs/components/dropdown-menu' : 'guide/basics/installation'
  const labels = jaspr ? ['Home','Component Catalog','Installation','ArcaneDropdownMenu'] :
    ['Home','Overview','Installation','Configuration']
  const page = await open(browser,base+'#/'+site+'/'+route)
  const button = name=>page.getByRole('button',{name,exact:true})
  const nav = page.getByRole('region',{name:'Documentation navigation'})
  const failures = []
  try {
    for (const id of Object.keys(themes)) {
      if (!jaspr && ['win95','neucomic'].includes(id)) continue
      await resize(page,1380,1529)
      await select(page,id,false)
      if (jaspr && id==='neon') {
        await button('Palette').click()
        const palette = page.getByRole('menu',{name:'Palettes'})
        await palette.getByRole('menuitemradio',{name:'Green',exact:true}).click()
        await palette.waitFor({state:'hidden'})
      }
      for (const width of [1380,375]) {
        if (width===375) {
          await resize(page,width,740)
          await button('Browse docs').click()
          await nav.waitFor()
          await page.evaluate(()=>document.fonts.ready)
        }
        for (const row of await nav.evaluate(measure,labels)) {
          if (row.lines!==1 || row.width<160 || row.height<16 || row.height>52 ||
              row.textWidth<=0 || !row.fits) failures.push({site,id,viewport:width,...row})
        }
        if (width===375) {
          await button('Close navigation').click()
          await nav.waitFor({state:'hidden'})
        }
      }
    }
  } finally {await page.close()}
  return failures
}

;(async()=>{
  const engine = process.argv.includes('--webkit') ? webkit : chromium
  const browser = await engine.launch()
  try {
    const failures = (await Promise.all(['jaspr','lexicon'].map(site=>check(browser,site)))).flat()
    assert.equal(failures.length,0,JSON.stringify(failures))
    console.log(engine.name(),colorScheme,'Sidebar and drawer link labels fit on one line across both readers')
  } finally {await browser.close()}
})().catch(error=>{console.error(error);process.exitCode=1})
