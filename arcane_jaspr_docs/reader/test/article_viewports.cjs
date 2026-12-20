// node article_viewports.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open, select, resize, original, reader, themes, colorScheme} = require('./style_pages.cjs')

function measure(source) {
  const root=document.querySelector(source ? '.kb-style-slot-active' : '[aria-label=Article]')
  const title=root.querySelector('h1')
  const box=title.getBoundingClientRect()
  const range=document.createRange()
  range.selectNodeContents(title)
  const edit=root.querySelector(source ? '.kb-edit-link a' : 'a[aria-label="Edit this page"]')
  const doc=document.documentElement
  return {
    gutter:innerWidth-doc.clientWidth, overflow:doc.scrollWidth-doc.clientWidth,
    x:box.x, y:box.y, width:box.width, height:box.height,
    ink:range.getBoundingClientRect().width,
    after:edit.getBoundingClientRect().top-box.bottom,
  }
}

async function run() {
  const browser=await chromium.launch({ignoreDefaultArgs:['--hide-scrollbars']})
  try {
    const pages=await Promise.all([open(browser,original+'docs/'),open(browser,reader+'#/jaspr/docs')])
    for (const theme of Object.keys(themes)) {
      await Promise.all(pages.map(async (page,i)=>{
        await resize(page,1440,900)
        await select(page,theme,i===0)
      }))
      for (const width of [1920,1730,1440,1281,1201,1120,1025,901,900,721,601,375,320]) {
        const [expected,actual]=await Promise.all(pages.map(async(page,i)=>{
          await resize(page,width,900)
          return page.evaluate(measure,i===0)
        }))
        const name=[theme,width,colorScheme].join(' ')
        assert.ok(expected.gutter>0,name+' requires visible scrollbars')
        assert.equal(actual.gutter,expected.gutter,name+' scrollbar width')
        assert.ok(actual.overflow<=1,name+' horizontal overflow')
        // The old Win95 sidebar leaves only 13px for text at 320px.
        if(theme==='win95' && width<=900) {
          assert.ok(actual.width>=width-actual.gutter-60,name+' narrow Win95 article')
          continue
        }
        // Keep a printed heading within its column if the reference spills
        // out. Its extra line must not change spacing below the title.
        if(['neucomic','neubrutalism'].includes(theme) && expected.ink>expected.width+1) {
          assert.ok(actual.ink<=actual.width+1,name+' printed heading overflow')
          expected.height*=2
        }
        for (const key of ['x','y','width','height','after']) {
          assert.ok(Math.abs(actual[key]-expected[key])<=1,
            name+' '+key+' expected '+expected[key]+' got '+actual[key])
        }
      }
    }
    console.log(colorScheme,'91 article layouts matched with reserved scrollbar gutters')
  } finally {await browser.close()}
}
run().catch(error=>{console.error(error);process.exitCode=1})
