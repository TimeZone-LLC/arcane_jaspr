// node carousel_geometry.cjs [original-root] [reader-root] [--dark] [--webkit]
const assert = require('node:assert/strict')
const {chromium,webkit} = require('playwright')
const {open,select,resize,original,reader,themes,colorScheme} = require('./style_pages.cjs')

function measure(track) {
  const box = track.getBoundingClientRect()
  const cards = Array.from(track.children,card=>{
    const rect = card.getBoundingClientRect()
    const words = document.createRange()
    words.selectNodeContents(card.lastElementChild)
    return {
      text:card.textContent,
      x:rect.x-box.x+track.scrollLeft,width:rect.width,height:rect.height,
      lines:words.getClientRects().length,
    }
  })
  return {width:box.width,height:box.height,scrollWidth:track.scrollWidth,cards}
}

async function main() {
  const engine = process.argv.includes('--webkit') ? webkit : chromium
  const browser = await engine.launch()
  try {
    const route = 'docs/components/carousel'
    const pages = await Promise.all([open(browser,original+route+'/'),open(browser,reader+'#/jaspr/'+route)])
    // WebKit can reserve 8 or 16px for a document scrollbar on one page.
    // Give both articles the full viewport, keeping the card scrollers intact.
    for (const page of pages) {
      await page.addStyleTag({content:'html{overflow:hidden!important}'})
    }
    const source = pages[0].locator('.kb-style-slot-active .arcane-card-carousel-content')
    const preview = pages[1].locator('[aria-label=Article] [data-card-carousel]')
    const errors = []
    for (const theme of Object.keys(themes)) {
      await Promise.all(pages.map(async (page,i)=>{
        await resize(page,1440,900)
        await select(page,theme,i===0)
      }))
      for (const width of [1440,375,320]) {
        const label = [theme,width,colorScheme].join(' ')
        await Promise.all(pages.map(page=>resize(page,width,900)))
        const actual = await preview.evaluate(measure)
        // On small screens the original Win95 sidebar consumes the article.
        // Compare its flex behavior with the same usable viewport as the reader.
        if (theme==='win95' && width<600) {
          await source.evaluate((el,w)=>el.style.width=w+'px',actual.width)
        }
        const expected = await source.evaluate(measure)
        if (theme==='win95' && width<600) await source.evaluate(el=>el.style.removeProperty('width'))
        function compare(a,b,key) {
          if (Math.abs(a-b)>1) errors.push(label+' '+key+' expected '+a+', got '+b)
        }
        for (const key of ['width','height','scrollWidth']) compare(expected[key],actual[key],key)
        assert.equal(actual.cards.length,3,label)
        for (const [i,card] of actual.cards.entries()) {
          const ref = expected.cards[i]
          assert.equal(card.text,ref.text,label)
          assert.equal(card.lines,ref.lines,label+' '+card.text)
          for (const key of ['x','width','height']) compare(ref[key],card[key],card.text+' '+key)
        }
        if (actual.scrollWidth>actual.width+1) {
          const end = await preview.evaluate(el=>{
            el.scrollLeft = el.scrollWidth
            const right = el.lastElementChild.getBoundingClientRect().right
            el.scrollLeft = 0
            return right-el.getBoundingClientRect().right
          })
          assert.ok(Math.abs(end)<=1,label+' last card out of reach')
        }
      }
    }
    assert.deepEqual(errors,[])
    console.log(engine.name(),colorScheme,'Carousel cards, wrapping and scrolling matched at 1440, 375 and 320px.')
  } finally {
    await browser.close()
  }
}
main().catch(error=>{console.error(error);process.exitCode=1})
