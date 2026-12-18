// node sidebar_spacing.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open, select, resize, original, reader, themes, colorScheme} = require('./style_pages.cjs')

async function measure(page, source, lexicon) {
  return page.evaluate(({source,lexicon}) => {
    const root = document.querySelector(source ? '.kb-style-slot-active' :
      '[aria-label="Documentation navigation"]')
    const links = [...root.querySelectorAll(source ? 'a.sidebar-link' : 'a')]
    function row(label) {
      const link = links.find(el => source ? el.innerText.trim().endsWith(label) :
        el.getAttribute('aria-label') === label)
      if (!link) throw Error('Missing sidebar row ' + label)
      const {x,y,width,height} = link.getBoundingClientRect()
      return {x,y,width,height}
    }
    // The shared reader replaces three Jaspr demo links with one Home.
    const shift = source && !lexicon ? row('Styling').y - row('Ascii').y : 0
    const labels = lexicon ? ['Installation','Configuration','Keyboard and Interaction Shortcuts',
      'GitHub Integration','Sitemap Utility','Navigation'] :
      ['Component Catalog','Installation','Quick Start','Authoring like Flutter','Theming']
    const rows = labels.map(label => {
      const {x,y,width,height} = row(label)
      return {label,x,y:y-shift,width,height}
    })
    const pages = [...root.querySelectorAll('span')].find(el =>
      !el.children.length && el.textContent.trim().toLowerCase() === 'pages')
    const active = root.querySelector(source ? 'a.sidebar-link.active' : 'a[aria-current="page"]')
    if (!active) throw Error('Missing current page in sidebar')
    const style = getComputedStyle(active)
    return {rows,color:getComputedStyle(pages).color,outline:[style.outline,style.outlineOffset]}
  },{source,lexicon})
}

async function main() {
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  const failures = []
  try {
    for (const lexicon of [false,true]) {
      const site = lexicon ? 'lexicon' : 'jaspr'
      const path = lexicon ? 'guide/basics/installation' : 'docs'
      const pages = await Promise.all([
        open(browser,original.replace(/arcane_jaspr\/$/,'arcane_' + site + '/') + path + '/'),
        open(browser,reader + '#/' + site + '/' + path)
      ])
      for (const id of Object.keys(themes)) {
        if (lexicon && ['neucomic','win95'].includes(id)) continue
        const [expected,actual] = await Promise.all(pages.map(async (page,i) => {
          await select(page,id,i === 0)
          await resize(page,1440,900)
          return measure(page,i === 0,lexicon)
        }))
        if (expected.color !== actual.color) {
          failures.push({site,id,expected:expected.color,actual:actual.color})
        }
        if (id === 'win95') assert.deepEqual(actual.outline,expected.outline)
        // The original raised active row moves two pixels when selected.
        for (const [i,row] of expected.rows.entries()) {
          if (['x','y','width','height'].some(k => Math.abs(row[k]-actual.rows[i][k]) > 2.1)) {
            failures.push({site,id,expected:row,actual:actual.rows[i]})
          }
        }
      }
      await Promise.all(pages.map(page => page.close()))
    }
    assert.deepEqual(failures,[])
    console.log('Sidebar rows and Pages colors match across both collections (' + colorScheme + ').')
  } finally {
    await browser.close()
  }
}

main().catch(error => { console.error(error); process.exitCode = 1 })
