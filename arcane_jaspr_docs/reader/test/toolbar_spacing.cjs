// node toolbar_spacing.cjs [reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open,select,resize,reader,themes,colorScheme} = require('./style_pages.cjs')

const roots = process.argv.slice(2).filter(arg => !arg.startsWith('--'))
const target = roots.length === 1 ? roots[0].replace(/\/?$/, '/') : reader

async function geometry(logo) {
  return logo.evaluate(link => {
    const bar = link.closest('.reader-toolbar')
    const hit = link.getBoundingClientRect()
    const center = hit.top + hit.height / 2
    const covers = x => link.contains(document.elementFromPoint(x,center))
    const other = [...bar.querySelectorAll('a,button,input,select')]
      .filter(el => el !== link && !link.contains(el))
      .map(el => ({
        ...el.getBoundingClientRect().toJSON(),
        label:el.getAttribute('aria-label'),
        isLink:el.matches('a'),
      }))
      .filter(rect => rect.width && rect.height)
    // Keep both GitHub links on Lexicon, including the one in the nav.
    const controls = other
      .filter(r => r.isLink || ['Reader theme','Palette','Light mode','Dark mode'].includes(r.label))
      .map(({label,top,bottom}) => ({label,top,bottom}))
    const next = Math.min(...other.filter(r => r.left > hit.left).map(r => r.left),innerWidth)
    // NeuBrutalism and NeuComic paint the logo on a bordered box. Hover
    // and keyboard focus must track that box, including in the narrow bar.
    const frame = [...link.querySelectorAll('*')].find(el =>
      parseFloat(getComputedStyle(el).borderLeftWidth) > 0)?.getBoundingClientRect()
    return {
      href:link.getAttribute('href'),
      controls,
      width:hit.width,
      height:hit.height,
      centerDelta:Math.abs(center - (bar.getBoundingClientRect().top + bar.getBoundingClientRect().height / 2)),
      centerHit:covers(hit.left + hit.width / 2),
      extraHit:next - hit.right > 6 && covers((next + hit.right) / 2),
      overlap:other.some(r => r.left < hit.right - .5 && r.right > hit.left + .5 &&
        r.top < hit.bottom && r.bottom > hit.top),
      outside:Math.max(-hit.left,hit.right - innerWidth,-hit.top,hit.bottom - bar.getBoundingClientRect().bottom),
      frameDelta:frame && Math.max(...['top','bottom','left','right'].map(edge =>
        Math.abs(hit[edge] - frame[edge]))),
    }
  })
}

async function checkToolbar(logo,site,theme,width,mode) {
  const box = await geometry(logo)
  const name = [site,theme,width,mode].join(' ') + ' ' + JSON.stringify(box)
  const labels = box.controls.map(r => r.label)
  assert.ok(labels.includes(mode === 'dark' ? 'Light mode' : 'Dark mode'),name)
  if (width >= 1440) {
    const required = ['Docs','Reader theme']
    if (site === 'jaspr') required.push('Ascii','Components','Styling','Palette')
    for (const control of required) assert.ok(labels.includes(control),name + ' missing ' + control)
    assert.equal(labels.filter(label => label === 'GitHub').length,site === 'jaspr' ? 1 : 2,name)
  }
  for (const edge of ['top','bottom']) {
    const values = box.controls.map(r => r[edge])
    assert.ok(Math.max(...values) - Math.min(...values) <= .5,name + ' mismatched toolbar ' + edge)
  }
  assert.equal(box.href,'#/' + site,name)
  assert.ok(box.width > 0 && box.height > 0 && box.centerHit,name)
  // Allow for the bottom border, which can be three pixels thick.
  assert.ok(box.centerDelta <= 2,name + ' off-center logo')
  assert.ok(box.outside <= 1 && !box.overlap && !box.extraHit,name)
  if (['neubrutalism','neucomic'].includes(theme)) {
    assert.ok(box.frameDelta <= 1,name + ' hit area extends beyond the logo frame')
  } else {
    // Allow space for the flag or text-art mark beside the wordmark.
    const max = theme === 'ascii' || theme === 'win95' ? 164 : 110
    assert.ok(box.width <= max,name + ' link covers unused toolbar space')
  }
}

async function check(browser,site) {
  const page = await open(browser,target + '#/' + site)
  const label = site === 'jaspr' ? 'ArcaneJaspr' : 'Example Docs'
  const logo = page.locator('.reader-toolbar a[aria-label="' + label + '"]')
  try {
    for (const theme of ['neubrutalism',...Object.keys(themes).filter(id => id !== 'neubrutalism')]) {
      if (site === 'lexicon' && ['win95','neucomic'].includes(theme)) continue
      await page.setViewportSize({width:1440,height:900})
      await select(page,theme,false)
      for (const width of [1440,1160,901,900,375,320,1920]) {
        await resize(page,width,900)
        await logo.waitFor()
        await checkToolbar(logo,site,theme,width,colorScheme)
      }
    }
  } finally {
    await page.close()
  }
}

async function main() {
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  try {
    for (const site of ['jaspr','lexicon']) await check(browser,site)
    console.log('Toolbar logo bounds and control alignment passed across both collections (' + colorScheme + ').')
  } finally {
    await browser.close()
  }
}

module.exports = {checkToolbar}
if (require.main === module) main().catch(error => { console.error(error); process.exitCode = 1 })
