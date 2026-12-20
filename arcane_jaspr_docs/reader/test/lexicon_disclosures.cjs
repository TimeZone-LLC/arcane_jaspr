// node lexicon_disclosures.cjs [original-root] [reader-root] [--dark] [--webkit]
const assert = require('node:assert/strict')
const {chromium,webkit} = require('playwright')
const {open,select,resize,original,reader,colorScheme} = require('./style_pages.cjs')

function indicator(row) {
  const marker = row.querySelector('.kb-accordion-chevron,.kb-expandable-chevron,[data-disclosure-icon]')
  const icon = marker?.firstElementChild ?? marker ?? row.querySelector('[aria-hidden=true]')
  const title = row.querySelector('.kb-accordion-title span,.kb-expandable-title span,[data-disclosure-summary] span')
  const button = row.getBoundingClientRect()
  const box = icon.getBoundingClientRect()
  // The original ASCII palette mixes colors in sRGB. Read its painted channels.
  const ink = document.createElement('canvas').getContext('2d')
  function color(node) {
    ink.fillStyle = getComputedStyle(node).color
    ink.fillRect(0,0,1,1)
    return ink.getImageData(0,0,1,1).data
  }
  const matrix = getComputedStyle(marker ?? icon).transform
  return {
    glyph:icon.textContent,
    open:row.closest('details')?.open ?? row.getAttribute('aria-expanded')==='true',
    rotated:matrix!=='none' && new DOMMatrix(matrix).a<0,
    metrics:[button.width,button.height,box.x+box.width/2,box.y+box.height/2-button.y,
      parseFloat(getComputedStyle(icon).fontSize),...color(icon),...color(title)]
  }
}

async function run() {
  const engine = process.argv.includes('--webkit') ? webkit : chromium
  const browser = await engine.launch({ignoreDefaultArgs:['--hide-scrollbars']})
  try {
    const route = 'features/rich-markdown'
    const pages = await Promise.all([
      open(browser,new URL('/arcane_lexicon/'+route+'/',original).href),
      open(browser,reader+'#/lexicon/'+route)
    ])
    for (const theme of ['ascii','minimalism','shadcn','neon','neubrutalism']) {
      await Promise.all(pages.map(async(p,i)=>{
        await resize(p,1440,900)
        await select(p,theme,i===0)
      }))
      for (const width of [320,390]) {
        await Promise.all(pages.map(p=>resize(p,width,900)))
        for (const title of ['Standalone expandable','Accordion item']) {
          const rows = pages.map((p,i)=>p.locator(i ? '[aria-label=Article] button[aria-expanded]' :
            '.kb-style-slot-active .prose summary').filter({hasText:title}))
          for (const [step,open] of [false,true,false].entries()) {
            // Only the standalone summary takes the ASCII accent on hover.
            const label = [theme,width,title,open?'open hover':'closed'].join(' ')
            if (open) await Promise.all(rows.map(row=>row.hover()))
            const [before,after] = await Promise.all(rows.map(row=>row.evaluate(indicator)))
            assert.equal(before.open,open,label)
            assert.equal(after.open,open,label)
            assert.equal(after.glyph,before.glyph,label)
            assert.equal(after.rotated,before.rotated,label)
            assert.ok(after.metrics.every((x,j)=>Math.abs(x-before.metrics[j])<=1),
              label+' '+JSON.stringify([before.metrics,after.metrics]))
            if (step<2) {
              await Promise.all(rows.map(async(row,i)=>{
                await row.click()
                await pages[i].mouse.move(0,0)
              }))
            }
          }
        }
      }
    }
    console.log(engine.name(),colorScheme,'Lexicon grouped and standalone indicators passed at 320 and 390px')
  } finally {
    await browser.close()
  }
}
run().catch(error=>{console.error(error);process.exitCode=1})
