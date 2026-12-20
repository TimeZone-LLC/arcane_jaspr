// node floating_panels.cjs [original-root] [reader-root] [--dark] [--webkit]
const assert = require('node:assert/strict')
const {chromium, webkit} = require('playwright')
const {open, select, resize, original, reader, themes, colorScheme} = require('./style_pages.cjs')

function measure(label) {
  const panel = label.closest('[role=dialog],[role=tooltip]')
  const box = panel.getBoundingClientRect()
  const style = getComputedStyle(panel)
  const text = getComputedStyle(label)
  const before = getComputedStyle(panel,'::before')
  const after = getComputedStyle(panel,'::after')
  const arrow = panel.querySelector('[data-floating-arrow],[class$="-floating-arrow"]')
  const mark = arrow?.getBoundingClientRect()
  // WebKit keeps adjacent CSS strings separate when one comes from var().
  const rule = pseudo => pseudo.content.replace(/"\s*"/g,'')
  // Resolve color-mix and semitransparent colors to the actual sRGB bytes.
  const ctx = document.createElement('canvas').getContext('2d',{willReadFrequently:true})
  const bytes = value => {
    ctx.clearRect(0,0,1,1)
    ctx.fillStyle = value
    ctx.fillRect(0,0,1,1)
    return [...ctx.getImageData(0,0,1,1).data]
  }
  return {
    width:box.width,height:box.height,inside:box.left>=0 && box.right<=innerWidth+1 &&
      box.top>=0 && box.bottom<=innerHeight+1 && panel.scrollWidth<=panel.clientWidth+1,
    padding:style.padding,radius:style.borderRadius,
    stroke:style.borderTopWidth,edge:parseFloat(style.borderTopWidth) ? bytes(style.borderTopColor) : null,
    fill:bytes(style.backgroundColor),shadow:style.boxShadow,
    typography:[text.fontSize,text.fontWeight,text.lineHeight,...bytes(text.color)],
    frame:before.content.includes('╭') ? [rule(before).slice(0,8),rule(after).slice(0,4),...bytes(before.color)] : null,
    // Neon emits an empty, zero-height block for its arrow.
    arrow:mark?.height ? [arrow.offsetWidth,mark.y<box.y ? 'top' : 'bottom'] : null,
  }
}

async function inspect(page, source, hover, width) {
  await resize(page,width,920)
  const demo = page.locator(source ? '.kb-style-slot-active .arcane-demo-preview-scope' :
    '[aria-label=Article] .arcane-ui').first()
  const trigger = demo.getByText(hover ? /hover card/i : /open popover/i).first()
  if (hover) await trigger.hover()
  else await trigger.click()
  const label = page.getByText(hover ? /^A lightweight profile or preview\.$/i : /^Popover content$/i)
    .filter({visible:true}).first()
  await label.waitFor()
  await resize(page,width,920)
  const result = await label.evaluate(measure)
  await page.mouse.move(0,0)
  await page.keyboard.press('Escape')
  if (source) await page.mouse.click(0,0)
  await label.waitFor({state:'hidden'})
  return result
}

async function main() {
  const engine = process.argv.includes('--webkit') ? webkit : chromium
  const browser = await engine.launch()
  const failures = []
  try {
    for (const route of ['popover','hover-card']) {
      const path = 'docs/components/'+route
      const pages = await Promise.all([open(browser,original+path+'/'),open(browser,reader+'#/jaspr/'+path)])
      for (const theme of Object.keys(themes)) {
        await Promise.all(pages.map(async (page,i)=>{
          await resize(page,1440,920)
          await select(page,theme,i===0)
        }))
        for (const width of [1440,375]) {
          const [expected,actual] = await Promise.all(pages.map((page,i)=>
            inspect(page,i===0,route==='hover-card',width)))
          const label = [route,theme,width,colorScheme].join(' ')
          assert.ok(actual.inside,label+' clipped')
          for (const [key,value] of Object.entries(expected)) {
            // The source rounds intrinsic widths to the next CSS pixel.
            if (['width','height'].includes(key) && Math.abs(value-actual[key])<=1) continue
            if (JSON.stringify(value)!==JSON.stringify(actual[key])) {
              failures.push(label+' '+key+' expected '+value+', got '+actual[key])
            }
          }
        }
      }
      await Promise.all(pages.map(page=>page.close()))
    }
    assert.equal(failures.length,0,failures.join('\n'))
    console.log(engine.name(),colorScheme,'Popover and Hover Card panels matched seven themes at 1440 and 375px.')
  } finally {
    await browser.close()
  }
}
main().catch(error=>{ console.error(error); process.exitCode=1 })
