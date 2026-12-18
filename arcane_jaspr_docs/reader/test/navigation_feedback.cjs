// node navigation_feedback.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {themes, select, open, original, reader, colorScheme} = require('./style_pages.cjs')

function target(page, source, contents) {
  const name = contents ? 'Advanced Imports' : 'Installation'
  if (source) return page.locator('.kb-style-slot-active')
    .locator(contents ? '.toc-content a' : '.sidebar-link').filter({hasText:name}).first()
  const region = contents ? 'Page contents' : 'Documentation navigation'
  return page.locator('[aria-label="'+region+'"]').getByRole(contents ? 'button' : 'link', {name,exact:true})
}

async function face(link, source) {
  return link.evaluate(async (el, source) => {
    await new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve)))
    const spans = [...el.querySelectorAll('span')].filter(s => !s.childElementCount && s.textContent.trim())
    const text = getComputedStyle(spans.at(-1) || el)
    const rect = el.getBoundingClientRect()
    const style = getComputedStyle(el)
    // The original sidebar can scroll horizontally by two pixels when an
    // active row overflows. Measure its transform independently of scrolling.
    const matrix = new DOMMatrix(style.transform === 'none' ? undefined : style.transform)
    const offset = parseFloat(getComputedStyle(el.firstElementChild || el).translate) || 0
    const fills = [el,...el.querySelectorAll('div')].map(n => getComputedStyle(n).backgroundColor)
    // Normalize CSS color-mix and rgba to the same 8-bit representation.
    const ctx = document.createElement('canvas').getContext('2d')
    ctx.fillStyle = fills.find(c => c !== 'rgba(0, 0, 0, 0)') || 'transparent'
    ctx.fillRect(0,0,1,1)
    return {
      x:rect.x, y:rect.y, width:rect.width, height:rect.height,
      left:source ? matrix.e : offset, top:source ? matrix.f : offset,
      ink:text.color, weight:text.fontWeight, fill:[...ctx.getImageData(0,0,1,1).data],
      marker:source ? getComputedStyle(el,'::before').content : spans[0]?.textContent,
      shadow:style.boxShadow, opacity:style.opacity, filter:style.filter
    }
  }, source)
}

async function measure(page, source, contents) {
  const link = target(page, source, contents)
  await page.mouse.move(0,0)
  await link.scrollIntoViewIfNeeded()
  const current = await link.getAttribute('aria-current')
  const rest = await face(link,source)
  await link.hover()
  const hover = await face(link,source)
  await page.mouse.down()
  const held = await face(link,source)
  await page.mouse.move(0,0)
  await page.mouse.up()
  if (!source) {
    assert.deepEqual(await face(link,false), rest, 'Stale highlight after pointer exit')
    assert.equal(await link.getAttribute('aria-current'),current,'Press lost the current page')
  }
  return {rest,hover,held}
}

async function check(browser, site) {
  const lex = site === 'lexicon'
  const urls = [
    lex ? original.replace('arcane_jaspr/', 'arcane_lexicon/guide/basics/installation/') : original+'docs/',
    reader+'#/'+site+(lex ? '/guide/basics/installation' : '/docs')
  ]
  const pages = await Promise.all(urls.map(url => open(browser,url)))
  for (const id in themes) {
    if (lex && ['win95','neucomic'].includes(id)) continue
    await Promise.all(pages.map((page,i) => select(page,id,!i)))
    for (const contents of lex ? [false] : [false,true]) {
      const [expected, actual] = await Promise.all(pages.map((page,i) => measure(page,!i,contents)))
      for (const state of ['hover','held']) {
        const label = [site,id,contents ? 'contents' : 'sidebar',state].join(' ')
        const ref = expected[state], got = actual[state]
        for (const key of ['x','y','width','height']) assert.equal(got[key],actual.rest[key],label+' target '+key)
        for (const key of ['left','top']) {
          assert.equal(got[key],ref[key],label+' offset '+key)
        }
        for (const key of ['ink','weight','opacity','filter']) assert.equal(got[key],ref[key],label+' '+key)
        if (ref.fill[3]) assert.ok(ref.fill.every((v,i) => Math.abs(v-got.fill[i]) <= 1),
          label+' fill '+got.fill+' vs '+ref.fill)
        assert.equal(got.shadow,'none',label+' card shadow')
        if (id === 'ascii' && !contents) {
          assert.ok(ref.marker.includes('└▶'))
          assert.equal(got.marker,'└▶',label)
        }
      }
    }
  }
  const page = pages[1]
  const link = lex ? page.locator('.reader-sidebar').getByRole('link',{name:'Configuration',exact:true})
    : target(page,false,false)
  await link.scrollIntoViewIfNeeded()
  const rest = await face(link,false)
  const touch = {pointerType:'touch',pointerId:9,isPrimary:true}
  await link.dispatchEvent('pointerdown',touch)
  assert.notDeepEqual(await face(link,false),rest)
  await link.dispatchEvent('pointercancel',touch)
  assert.deepEqual(await face(link,false),rest,'Touch cancellation')
  if (!lex) {
    await link.focus()
    await page.keyboard.press('Tab')
    await page.keyboard.press('Shift+Tab')
    assert.ok(await link.evaluate(el => el.matches(':focus-visible')))
    await page.keyboard.press('Enter')
    await page.waitForURL('**/#/jaspr/docs/installation')
  }
  await Promise.all(pages.map(p => p.close()))
}

async function main() {
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  try {
    for (const site of ['jaspr','lexicon']) await check(browser,site)
    console.log('Navigation feedback passed for all 12 stylesheets in '+colorScheme+' mode')
  } finally { await browser.close() }
}
main().catch(error => { console.error(error); process.exitCode = 1 })
