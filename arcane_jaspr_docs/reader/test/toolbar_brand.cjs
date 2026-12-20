// node toolbar_brand.cjs [original-root] [reader-root] [--dark] [--webkit]
const assert = require('node:assert/strict')
const {chromium,webkit} = require('playwright')
const {open,select,resize,original,reader,themes,colorScheme} = require('./style_pages.cjs')

function measure(source) {
  const bar = document.querySelector(source ? '.kb-style-slot-active .kb-topbar' : '.reader-toolbar')
  const brand = bar.querySelector(source ? '.kb-topbar-brand' :
    'a[aria-label="ArcaneJaspr"],a[aria-label="Example Docs"]')
  const type = node => {
    const {fontSize,lineHeight,fontWeight} = getComputedStyle(node)
    return [fontSize,lineHeight,fontWeight]
  }
  const labels = [...brand.querySelectorAll('*')].filter(el =>
    !el.childElementCount && el.textContent.trim() && el.getBoundingClientRect().width)
  const mark = labels.find(el => /^[AD]$/.test(el.textContent.trim()))
  const name = labels.find(el => /ArcaneJaspr|Example Docs/.test(el.textContent))
  const box = brand.getBoundingClientRect()
  const widths = [
    ['.kb-hamburger','[aria-label="Browse docs"]'],
    ['.kb-theme-toggle','[aria-label$=" mode"]'],
    ['.kb-topbar-github','[aria-label="GitHub"]'],
  ].map(pair=>bar.querySelector(pair[source ? 0 : 1]).getBoundingClientRect().width)
  return {
    compact:matchMedia('(max-width: 720px)').matches,
    width:box.width,widths,home:brand.getAttribute('href'),
    hit:brand.contains(document.elementFromPoint(box.x+box.width/2,box.y+box.height/2)),
    label:name && type(name),symbol:mark && type(mark),
    family:mark && getComputedStyle(mark).fontFamily.split(',')[0].replaceAll('"',''),
    flag:!source && [...brand.querySelectorAll('div')].some(el =>
      getComputedStyle(el).backgroundColor==='rgb(255, 0, 0)' && el.offsetWidth>0),
  }
}

function searchMetrics(field) {
  const type = getComputedStyle(field)
  const ink = getComputedStyle(field,'::placeholder').color
  const ctx = new OffscreenCanvas(1,1).getContext('2d')
  ctx.fillStyle = ink
  ctx.fillRect(0,0,1,1)
  return {
    family:type.fontFamily.split(',')[0], size:type.fontSize, weight:type.fontWeight,
    lineHeight:type.lineHeight, placeholder:[...ctx.getImageData(0,0,1,1).data],
  }
}

async function checkWin95Search(input, original, location) {
  const label = 'Win95 '+location+' search '+colorScheme
  assert.deepEqual(await input.evaluate(searchMetrics),await original.evaluate(searchMetrics),label)
  const [expected,actual] = await Promise.all([original,input].map(async field=>{
    await field.fill('Typography')
    return field.evaluate(el=>{
      const editor = el.getBoundingClientRect()
      // The original input includes the magnifier. The reader paints
      // both in a single row, so find the actual visible focus outline.
      for (let node = el; node; node = node.parentElement) {
        const style = getComputedStyle(node)
        if (style.outlineStyle==='none') continue
        return {
          dots:style.outline,
          height:node.getBoundingClientRect().height + 2*parseFloat(style.outlineOffset),
          leading:editor.left-node.getBoundingClientRect().left,
          focused:document.activeElement===el && el.value==='Typography',
        }
      }
      return null
    })
  }))
  assert.ok(expected && actual && actual.focused,label+' missing focus')
  assert.equal(actual.dots,expected.dots,label+' focus dots')
  assert.ok(actual.leading>=16 && Math.abs(actual.height-expected.height)<=1,
    label+' outline must surround the icon and clear the text')
  await Promise.all([input,original].map(async field=>{
    await field.fill('')
    await field.blur()
  }))
}

// After a custom scrollbar is removed, WebKit can reserve a gutter on
// just one page. Compare the same CSS media width on both sides of 720px.
async function resizeToolbar(page,width) {
  await resize(page,width,900)
  if (width!==721 || !process.argv.includes('--webkit')) return
  const gutter = await page.evaluate(()=>{
    const client = document.documentElement.clientWidth
    return matchMedia('(width: '+client+'px)').matches ? innerWidth-client : 0
  })
  if (gutter>0) await resize(page,width+gutter,900)
  assert.ok(await page.evaluate(w=>matchMedia('(width: '+w+'px)').matches,width),
    'Expected a 721px CSS media viewport')
}

async function check(browser,site) {
  const route = site==='jaspr' ? 'docs' : 'guide/basics/installation'
  const pages = await Promise.all([
    open(browser,original.replace(/arcane_jaspr\/$/,'arcane_'+site+'/')+route+'/'),
    open(browser,reader+'#/'+site+'/'+route),
  ])
  try {
    for (const theme of Object.keys(themes)) {
      if (site==='lexicon' && ['win95','neucomic'].includes(theme)) continue
      await Promise.all(pages.map(async (page,i)=>{
        await resize(page,1440,920)
        await select(page,theme,i===0)
      }))
      const [source,page] = pages
      const input = page.locator('.reader-toolbar input')
      const originalSearch = source.locator('.kb-style-slot-active .kb-topbar input')
      assert.deepEqual(await input.evaluate(searchMetrics), await originalSearch.evaluate(searchMetrics),
        site+' '+theme+' search typography')
      if (theme==='win95') {
        const logo = await page.locator('.reader-toolbar a[aria-label="ArcaneJaspr"]').boundingBox()
        const brand = await source.locator('.kb-style-slot-active .kb-topbar-brand').boundingBox()
        assert.ok(Math.abs(logo.x-brand.x)<=1,'Win95 logo moved away from the left edge')
        const center = box=>box.y+box.height/2
        assert.ok(Math.abs(center(await input.boundingBox())-center(await originalSearch.boundingBox()))<=1,
          'Win95 search field is off-center')
        await checkWin95Search(input,originalSearch,'toolbar')
      }
      if (theme==='ascii') continue
      for (const width of [320,375,600,601,720,721,900]) {
        const name = [site,theme,width,colorScheme].join(' ')
        const [expected,actual] = await Promise.all(pages.map(async (page,i)=>{
          await resizeToolbar(page,width)
          return page.evaluate(measure,i===0)
        }))
        assert.equal(actual.home,'#/'+site,name)
        assert.ok(actual.hit,name+' Home target')
        if (theme==='win95') {
          assert.ok(actual.flag,name+' missing flag')
          assert.deepEqual(actual.widths,expected.widths,name+' controls')
        }
        if (expected.symbol) {
          assert.deepEqual(actual.symbol,expected.symbol,name+' emblem')
          assert.equal(actual.family,expected.family,name+' emblem face')
        }
        // WebKit can retain a scrollbar when switching out of Win95.
        // Use the original CSS breakpoint, which can differ from innerWidth.
        const emblemOnly = site==='jaspr' && expected.compact && (theme==='win95' || expected.symbol)
        if (emblemOnly) {
          assert.equal(actual.width,expected.width,name+' compact logo')
          assert.equal(actual.label,undefined,name+' compact label')
        } else if (!expected.symbol || !expected.compact) {
          // Keep a visible Home link where the original clips the wordmark
          // but supplies no emblem. Its type still comes from the same theme.
          assert.deepEqual(actual.label,expected.label,name+' wordmark')
        }
      }
      if (theme==='win95') {
        await Promise.all(pages.map(p=>resize(p,320,710)))
        await source.getByRole('button',{name:'Toggle sidebar',exact:true}).click()
        await page.getByRole('button',{name:'Browse docs',exact:true}).click()
        await checkWin95Search(page.locator('.reader-layers #docs-search'),
          source.locator('.kb-style-slot-active .kb-sidebar input'),'drawer')
        await page.getByRole('button',{name:'Close navigation'}).click()
        await source.keyboard.press('Escape')
      }
    }
  } finally {await Promise.all(pages.map(page=>page.close()))}
}

async function run() {
  const browser = process.argv.includes('--webkit')
    ? await webkit.launch()
    : await chromium.launch({ignoreDefaultArgs:['--hide-scrollbars']})
  try {
    for (const site of ['jaspr','lexicon']) await check(browser,site)
    console.log('Mobile Home targets, brand type and Win95 controls passed',colorScheme)
  } finally {await browser.close()}
}
run().catch(error=>{console.error(error);process.exitCode=1})
