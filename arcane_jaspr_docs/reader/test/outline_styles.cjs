// node outline_styles.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open,select,resize,original,reader,colorScheme} = require('./style_pages.cjs')

function measure(source) {
  const root = document.querySelector(source ? '.kb-style-slot-active .kb-toc-panel' : '.reader-outline')
  const rows = [...root.querySelectorAll(source ? '.toc-content a' : 'button:not([aria-label="On this page"])')]
  return rows.map(el=>{
    const range = document.createRange()
    // Select only the heading, excluding the number and active marker.
    range.selectNodeContents(source ? el : el.querySelectorAll('span')[1])
    const {x,y,width,height} = range.getBoundingClientRect()
    return [el.getAttribute('aria-label') || el.innerText.trim(),x,y,width,height]
  })
}

async function main() {
  const browser = await chromium.launch({ignoreDefaultArgs:['--hide-scrollbars']})
  try {
    for (const slug of ['jaspr/docs','lexicon/guide/basics/installation']) {
      const pages = await Promise.all([
        open(browser,new URL('/arcane_'+slug+'/',original).href),open(browser,reader+'#/'+slug),
      ])
      await Promise.all(pages.map((page,i)=>select(page,'ascii',!i)))
      for (const width of [1440,1160]) {
        const [expected,actual] = await Promise.all(pages.map(async(page,i)=>{
          await resize(page,width,900)
          return page.evaluate(measure,!i)
        }))
        assert.ok(expected.length>0)
        assert.equal(actual.length,expected.length)
        for (const [i,row] of expected.entries()) {
          assert.equal(actual[i][0],row[0])
          assert.ok(row.slice(1).every((v,j)=>Math.abs(v-actual[i][j+1])<=1),
            slug+' '+width+' '+row+' vs '+actual[i])
        }
      }
      if (slug==='jaspr/docs') {
        const [source,app] = await Promise.all(pages.map(async(page,i)=>{
          await resize(page,1440,900)
          await select(page,'win95',!i)
          return page.evaluate(source=>{
            const panel = document.querySelector(source ? '.kb-style-slot-active .kb-toc-panel' :
              '.reader-outline .reader-classic-panel')
            const frame = panel.closest(source ? '.kb-content-area' : 'div:has(>.reader-outline)')
            return [panel,frame].map(el=>getComputedStyle(el).boxShadow)
          },!i)
        }))
        assert.ok(source.every(s=>s.includes('inset')))
        assert.deepEqual(app,source)
      }
      await Promise.all(pages.map(p=>p.close()))
    }
    console.log(colorScheme,'ASCII outline labels and Windows 95 raised panels matched')
  } finally {await browser.close()}
}
main().catch(error=>{console.error(error);process.exitCode=1})
