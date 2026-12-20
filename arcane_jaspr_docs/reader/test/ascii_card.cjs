// node ascii_card.cjs [original-root] [reader-root] [--dark] [--webkit]
const assert = require('node:assert/strict')
const {chromium,webkit} = require('playwright')
const {open,original,reader,select,resize,colorScheme} = require('./style_pages.cjs')

function measure(card) {
  const outer = card.getBoundingClientRect()
  const result = {width:outer.width,height:outer.height,padding:parseFloat(getComputedStyle(card).paddingTop)}
  for (const [key,element] of [['heading',card.querySelector('h4')],['body',card.querySelector('p')]]) {
    const text = document.createRange()
    text.selectNodeContents(element)
    const box = text.getBoundingClientRect()
    result[key+'Left'] = box.left-outer.left
    result[key+'Top'] = box.top-outer.top
    result[key+'Height'] = box.height
  }
  return result
}

async function run() {
  const engine = process.argv.includes('--webkit') ? webkit : chromium
  const browser = await engine.launch()
  try {
    const path = 'docs/components/card'
    const pages = await Promise.all([open(browser,original+path+'/'),open(browser,reader+'#/jaspr/'+path)])
    await Promise.all(pages.map((page,i)=>select(page,'ascii',i===0)))
    const cards = [
      pages[0].locator('.kb-style-slot-active .arcane-demo-preview-scope .ascii-card').first(),
      pages[1].locator('[aria-label=Article] .arcane-ui [data-card-style=ascii]').first()
    ]
    // Exercise both sides of the media query and the second mobile line break.
    for (const width of [1440,501,500,375,320,768]) {
      const [expected,actual] = await Promise.all(pages.map(async(page,i)=>{
        await resize(page,width,900)
        return cards[i].evaluate(measure)
      }))
      for (const [key,value] of Object.entries(expected)) {
        assert.ok(Math.abs(value-actual[key])<=1,
          [engine.name(),colorScheme,width,key,'expected',value,'got',actual[key]].join(' '))
      }
    }
    console.log(engine.name(),colorScheme,'ASCII card frame and text matched across the 500px breakpoint')
  } finally {
    await browser.close()
  }
}
run().catch(error=>{console.error(error);process.exitCode=1})
