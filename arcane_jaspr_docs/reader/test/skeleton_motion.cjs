// Compare loading placeholders at the same instants in the source and reader.
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {difference} = require('./pixels.cjs')
const {original,reader,select,colorScheme} = require('./style_pages.cjs')

async function sample(el,halfPeriod) {
  const animations = el.getAnimations({subtree:true}).filter(a=>
    a.effect.getKeyframes().some(frame=>frame.opacity!==undefined))
  const motion = animations[0]
  if (!motion) return []
  const pseudo = motion.effect.pseudoElement
  const opacity = () => Number(getComputedStyle(motion.effect.target,pseudo).opacity)
  motion.pause()
  await motion.ready
  return [0,.33,.68,1,1.34,1.7,2].map(fraction=>{
    motion.currentTime = halfPeriod*fraction
    return +opacity().toFixed(3)
  })
}

async function run() {
  const browser = await chromium.launch()
  try {
    const pages = await Promise.all([
      original+'docs/components/skeleton/',reader+'#/jaspr/docs/components/skeleton'
    ].map(async url=>{
      const page = await browser.newPage({viewport:{width:1440,height:920},colorScheme,reducedMotion:'no-preference'})
      await page.goto(url,{waitUntil:'networkidle'})
      return page
    }))
    const elements = [
      pages[0].locator('.kb-style-slot-active .arcane-demo-preview-scope .arcane-box > *').first(),
      pages[1].locator('[aria-label=Article] .arcane-ui section').first()
    ]
    for (const [id,ms] of Object.entries({ascii:950,minimalism:900,neubrutalism:700})) {
      const [source,actual] = await Promise.all(pages.map(async(page,i)=>{
        await select(page,id,!i)
        await elements[i].scrollIntoViewIfNeeded()
        return elements[i].evaluate(sample,ms)
      }))
      console.log(id,source,actual)
      assert.equal(source.length,7,id+' source must animate')
      assert.deepEqual(actual,source,id+' opacity over a full cycle')
    }
    await pages[1].emulateMedia({reducedMotion:'reduce'})
    await pages[1].waitForFunction(()=>!document.querySelector('[data-skeleton].arcane-pulse'))
    assert.deepEqual(await elements[1].evaluate(sample,700),[])
    // The static Win95 checkerboard must start on the same color in both
    // hosts. An inverted pattern has the same dimensions and mean color.
    const images = await Promise.all(pages.map(async(page,i)=>{
      await select(page,'win95',!i)
      await elements[i].scrollIntoViewIfNeeded()
      assert.deepEqual(await elements[i].evaluate(sample,700),[])
      return elements[i].screenshot()
    }))
    assert.equal(await difference(pages[0],images),null,'Win95 skeleton dither')
  } finally {
    await browser.close()
  }
}
run().catch(error=>{console.error(error);process.exitCode=1})
