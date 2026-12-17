// Compare the actual rows, colors and rendered metrics with the Ascii showcase.
const assert = require('node:assert/strict')
const {chromium,webkit} = require('playwright')
const {original, reader, open, select} = require('./style_pages.cjs')

function measure(heading) {
  const content = heading.firstElementChild
  const style = getComputedStyle(content)
  return {
    font:style.fontFamily.split(',')[0].replaceAll('"',''),
    size:parseFloat(style.fontSize), height:heading.offsetHeight, width:heading.offsetWidth,
    lines:Array.from(content.children,row => [
      getComputedStyle(row).opacity,
      ...Array.from(row.children,letter => [letter.textContent,getComputedStyle(letter).color])
    ])
  }
}

async function run() {
  const engine = process.argv.includes('--webkit') ? webkit : chromium
  const browser = await engine.launch()
  try {
    const [source,app] = await Promise.all([
      open(browser,original+'ascii/'),open(browser,reader+'#/jaspr')
    ])
    await Promise.all([select(source,'ascii',true),select(app,'ascii',false)])
    for (const width of [1440,375,320]) {
      const [expected,actual] = await Promise.all([source,app].map(async page=>{
        await page.setViewportSize({width,height:880})
        const h = page.locator('h1[aria-label="ASCII"]:visible').first()
        await h.waitFor()
        await page.evaluate(async () => {
          await document.fonts.ready
          for (let i=0;i<5;i++) await new Promise(resolve=>requestAnimationFrame(resolve))
        })
        return h.evaluate(measure)
      }))
      // The subtitle reveals itself one glyph at a time. Check the displayed
      // text, since its accessible label is already complete during playback.
      await app.getByText('A universe made of characters.',{exact:true}).first().waitFor()
      console.log(width,expected.width,actual.width,expected.height,actual.height)
      assert.equal(actual.font,expected.font)
      assert.equal(actual.lines.length,8)
      assert.deepEqual(actual.lines,expected.lines)
      assert.ok(Math.abs(actual.height-expected.height)<=1)
      assert.ok(Math.abs(actual.width-expected.width)<=1)
      assert.ok(Math.abs(actual.size-expected.size)<0.1)
    }
  } finally {
    await browser.close()
  }
}
run().catch(error=>{console.error(error);process.exitCode=1})
