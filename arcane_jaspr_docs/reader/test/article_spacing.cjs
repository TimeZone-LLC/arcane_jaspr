// Measure section starts after short and long code blocks. Checking only the
// article title misses accumulated drift from borders and collapsing margins.
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open, select, original, reader, themes} = require('./style_pages.cjs')

const articles = [
  ['arcane_jaspr/docs/', 'jaspr/docs', 4],
  ['arcane_lexicon/guide/basics/installation/', 'lexicon/guide/basics/installation', 3],
]

async function sections(page, source, width, count) {
  await page.setViewportSize({width,height:900})
  return page.evaluate(async ({source,count}) => {
    await document.fonts.ready
    await new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve)))
    const root = document.querySelector(source ? '.kb-style-slot-active .prose' : '[aria-label=Article]')
    return [...root.querySelectorAll('h2')].slice(0,count).map(el => el.getBoundingClientRect().top)
  },{source,count})
}

async function check(browser, path, slug, count) {
  const pages = await Promise.all([
    open(browser,new URL('/'+path,original).href),
    open(browser,reader+'#/'+slug),
  ])
  for (const id of Object.keys(themes)) {
    if (slug.startsWith('lexicon/') && ['win95','neucomic'].includes(id)) continue
    await Promise.all(pages.map(async (page,i) => {
      await page.setViewportSize({width:1440,height:900})
      await select(page,id,i===0)
    }))
    // The legacy Windows 95 site leaves its sidebar in the mobile column.
    // reader_layout.cjs checks the usable width of the corrected phone view.
    for (const width of id==='win95' ? [1440] : [1440,375]) {
      const [expected,actual] = await Promise.all(pages.map((page,i) => sections(page,i===0,width,count)))
      assert.equal(expected.length,count)
      assert.equal(actual.length,count)
      for (const [i,top] of expected.entries()) {
        assert.ok(Math.abs(top-actual[i])<=1,
          `${slug} ${id} ${width}px section ${i+1} expected y=${top}, got ${actual[i]}`)
      }
    }
    console.log(slug,id,'section spacing passed')
  }
  await Promise.all(pages.map(page=>page.close()))
}

async function run() {
  const browser = await chromium.launch()
  try {
    for (const article of articles) await check(browser,...article)
  } finally {
    await browser.close()
  }
}

run().catch(error=>{console.error(error);process.exitCode=1})
