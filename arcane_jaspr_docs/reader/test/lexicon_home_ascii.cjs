// node lexicon_home_ascii.cjs [original-root] [reader-root] [--dark] [--webkit]
const assert = require('node:assert/strict')
const {chromium,webkit} = require('playwright')
const {open,select,resize,original,reader,colorScheme} = require('./style_pages.cjs')

// Lexicon embeds the Jaspr ASCII showcase in its narrower article column.
function sample(source) {
  const root = document.querySelector(source ? '.kb-style-slot-active .ascii-showcase' : '[aria-label=Article]')
  const grid = root.querySelector(source ? '.ascii-grid' : 'pre[data-scene]')
  const numbers = [...root.querySelectorAll('h2')].slice(0,5).map(heading=>{
    const cell = source ? heading.firstElementChild : heading.parentElement.previousElementSibling
    const {color,fontWeight,fontSize,lineHeight} = getComputedStyle(cell)
    // The column flexes by fractions of a pixel. Measure the actual glyphs.
    const text = document.createRange()
    text.selectNodeContents(cell)
    const width = text.getBoundingClientRect().width
    const height = cell.getBoundingClientRect().height
    return [cell.textContent,color,fontWeight,fontSize,lineHeight,width,height]
  })
  return {numbers,colors:[...grid.children].map(el=>getComputedStyle(el).color)}
}

async function run() {
  const engine = process.argv.includes('--webkit') ? webkit : chromium
  const browser = await engine.launch({ignoreDefaultArgs:['--hide-scrollbars']})
  try {
    const pages = await Promise.all([original+'ascii/',reader+'#/lexicon'].map(async(url,i)=>{
      const page = await open(browser,url,{animate:true})
      await select(page,'ascii',i===0)
      return page
    }))
    const app = pages[1]
    const scene = app.locator('[aria-label=Article] pre[data-scene^=nebula]').first()
    for (const width of [320,390,1440]) {
      const [expected,actual] = await Promise.all(pages.map(async(page,i)=>{
        await resize(page,width,900)
        return page.evaluate(sample,i===0)
      }))
      assert.equal(expected.colors.length,19)
      assert.deepEqual(actual.colors,expected.colors,width+' scene palette')
      assert.equal(expected.numbers.length,5)
      assert.deepEqual(actual.numbers,expected.numbers,width+' section numbers')
      await scene.scrollIntoViewIfNeeded()
      await app.waitForFunction(previous=>{
        const el = document.querySelector('[aria-label=Article] pre[data-scene^=nebula][data-animating]')
        return el && el.textContent!==previous
      },await scene.textContent(),{timeout:5000})
    }
    console.log(engine.name(),colorScheme,'Lexicon ASCII section labels, palette and playback passed')
  } finally {
    await browser.close()
  }
}
run().catch(error=>{console.error(error);process.exitCode=1})
