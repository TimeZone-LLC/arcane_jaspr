// node sidebar_spacing.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open, select, resize, original, reader, themes, colorScheme} = require('./style_pages.cjs')

async function measure(page, source, lexicon, id) {
  return page.evaluate(({source,lexicon,id}) => {
    const root = document.querySelector(source ? '.kb-style-slot-active .kb-sidebar' :
      '[aria-label="Documentation navigation"]')
    const links = [...root.querySelectorAll(source ? 'a.sidebar-link' : 'a')]
    const groups = [...root.querySelectorAll(source ? 'summary' : 'button')]
    function row(label, heading = false) {
      const link = (heading ? groups : links).find(el => source
        ? el.querySelector(heading ? 'span' : '.sidebar-link-label')?.textContent.trim() === label
        : el.getAttribute('aria-label') === label)
      if (!link) throw Error('Missing sidebar row ' + label)
      const {x,y,width,height} = link.getBoundingClientRect()
      const text = source ? link.querySelector(heading ? 'span' : '.sidebar-link-label') :
        [...link.querySelectorAll('span')].find(el =>
          el.textContent.trim().toLowerCase() === label.toLowerCase())
      if (!text) throw Error('Missing sidebar text ' + label)
      const range = document.createRange()
      range.selectNodeContents(text)
      const {fontSize,fontWeight,lineHeight} = getComputedStyle(text)
      const icon = heading && !['ascii','win95'].includes(id)
        ? link.querySelector(source ? '.sidebar-chevron i' : 'span[data-arcane-icon]') : null
      if (!source && id === 'win95' && heading) {
        // A collapsed group needs a visible vertical stroke in its plus.
        // An absolutely positioned child can otherwise resolve to 0px high.
        const plus = [...link.querySelectorAll('div')].some(el =>
          el.offsetWidth === 1 && el.offsetHeight === 6)
        if (plus !== ['Style Reference','Guides'].includes(label)) {
          throw Error('Incorrect Win95 expander for ' + label)
        }
      }
      // The first line starts next to the icon. Continuations in the
      // original inline Neon label can start underneath it.
      return {label,x,y,width,height,textX:range.getClientRects()[0].x,left:range.getBoundingClientRect().x,
        chevron:icon?.getBoundingClientRect().x ?? null,type:[fontSize,fontWeight,lineHeight]}
    }
    // The shared reader replaces three Jaspr demo links with one Home.
    const shift = source && !lexicon ? row('Styling').y - row('Ascii').y : 0
    const labels = lexicon ? ['Installation','Configuration','Keyboard and Interaction Shortcuts',
      'GitHub Integration','Sitemap Utility','Navigation'] :
      ['Component Catalog','Installation','Overview','Quick Start','Authoring like Flutter','Theming']
    const headings = lexicon ? ['Guide','Basics','Advanced','Features'] :
      ['Documentation','Concepts','Style Reference','Guides']
    const rows = [...labels.map(label => row(label)),...headings.map(label => row(label,true))]
    for (const item of rows) item.y -= shift
    if (!source) {
      const [first,second] = root.querySelectorAll('a,button')
      if (first.getAttribute('aria-label') !== 'Home' || second !== groups[0]) {
        throw Error('Expected just Home before the first sidebar group')
      }
    }
    const pages = [...root.querySelectorAll('span')].find(el =>
      !el.children.length && el.textContent.trim().toLowerCase() === 'pages')
    const active = root.querySelector(source ? 'a.sidebar-link.active' : 'a[aria-current="page"]')
    if (!active) throw Error('Missing current page in sidebar')
    const style = getComputedStyle(source ? active : active.firstElementChild)
    const frame = source ? style.borderWidth : [...active.querySelectorAll('div')]
      .map(el=>getComputedStyle(el).borderWidth).find(width=>parseFloat(width)>0)
    return {rows,color:getComputedStyle(pages).color,outline:[style.outline,style.outlineOffset],frame}
  },{source,lexicon,id})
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
        await Promise.all(pages.map((page,i) => select(page,id,i === 0)))
        for (const width of [1025,1440]) {
          const [expected,actual] = await Promise.all(pages.map(async (page,i) => {
            await resize(page,width,900)
            return measure(page,i === 0,lexicon,id)
          }))
          assert.equal(actual.color,expected.color,site+' '+id+' Pages')
          if (id === 'win95') assert.deepEqual(actual.outline,expected.outline)
          if (['neucomic','neubrutalism'].includes(id)) assert.equal(actual.frame,expected.frame)
          for (const [i,row] of expected.rows.entries()) {
            const got = actual.rows[i]
            assert.deepEqual(got.type,row.type,[site,id,row.label].join(' '))
            // The original raised active row moves its target by two pixels.
            // The reader keeps the target fixed and moves only its contents.
            if (['x','y','width','height'].some(k => Math.abs(row[k]-got[k]) > 2.1) ||
                ['textX','left','chevron'].some(k => Math.abs(row[k]-got[k]) > 1)) {
              failures.push({site,id,width,expected:row,actual:got})
            }
          }
        }
      }
      await Promise.all(pages.map(page => page.close()))
    }
    assert.deepEqual(failures,[])
    console.log('Sidebar type, spacing and selection match across both collections (' + colorScheme + ').')
  } finally {
    await browser.close()
  }
}

main().catch(error => { console.error(error); process.exitCode = 1 })
