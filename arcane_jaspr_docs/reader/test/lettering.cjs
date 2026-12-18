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

// The display face omits punctuation. Check the fallback and the line
// breaks separately from the animated lettering at the top of Home.
async function measureTitle(el) {
  await document.fonts.ready
  const style = getComputedStyle(el)
  return {
    text:el.innerText,
    families:style.fontFamily.replaceAll('"','').split(',').slice(0,2).map(s=>s.trim()),
    size:parseFloat(style.fontSize),
    spacing:parseFloat(style.letterSpacing),
    width:el.offsetWidth,
    height:el.offsetHeight,
  }
}

async function run() {
  const engine = process.argv.includes('--webkit') ? webkit : chromium
  const browser = await engine.launch()
  try {
    const [source,app,home] = await Promise.all([
      open(browser,original+'ascii/'),open(browser,reader+'#/jaspr'),open(browser,original)
    ])
    await Promise.all([select(source,'ascii',true),select(app,'ascii',false),select(home,'ascii',true)])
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
      await home.setViewportSize({width,height:880})
      const [originalTitle,readerTitle] = await Promise.all([
        home.locator('.kb-style-slot-active .kb-landing-hero h1').first().evaluate(measureTitle),
        app.getByRole('region',{name:'Article'}).getByText('ARCANE JASPR DOCUMENTATION.',{exact:true}).evaluate(measureTitle)
      ])
      assert.equal(readerTitle.text,originalTitle.text)
      assert.deepEqual(readerTitle.families,originalTitle.families)
      for (const key of ['size','spacing','width','height']) {
        const tolerance = key === 'width' || key === 'height' ? 1 : .01
        assert.ok(Math.abs(readerTitle[key]-originalTitle[key]) <= tolerance,
          width+'px title '+key+' '+readerTitle[key]+' vs '+originalTitle[key])
      }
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
