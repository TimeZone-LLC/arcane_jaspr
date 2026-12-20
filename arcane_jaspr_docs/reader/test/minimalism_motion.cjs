// node minimalism_motion.cjs [original-root] [reader-root] [--dark] [--webkit]
const assert = require('node:assert/strict')
const {chromium,webkit} = require('playwright')
const {open,select,resize,original,reader,colorScheme} = require('./style_pages.cjs')

async function inspect(page,source,width) {
  await resize(page,width,900)
  const root = page.locator(source ? '.kb-style-slot-active' : '[aria-label=Article]')
  const orbit = root.locator(source ? '.minimalism-orbit' : '.au-orbit')
  await orbit.scrollIntoViewIfNeeded()
  const track = orbit.locator(source ? '.minimalism-orbit-track' : '.au-track')
  const state = () => track.evaluateAll(nodes=>nodes.map(n=>getComputedStyle(n).animationPlayState))
  const box = await orbit.boundingBox()
  // Lexicon stacks its label above the moving marks. Move the pointer
  // over the composition as a user would, without targeting a specific layer.
  await page.mouse.move(box.x+box.width/4,box.y+box.height/2)
  await resize(page,width,900)
  assert.deepEqual(await state(),Array(4).fill('paused'))
  await page.mouse.move(0,0)
  await resize(page,width,900)
  assert.deepEqual(await state(),Array(4).fill('running'))
  const guides = await orbit.evaluate((el,source)=>{
    const rings = el.querySelectorAll(source ? '.minimalism-orbit-ring' : '.au-ring')
    const marks = el.querySelectorAll(source ? '.minimalism-orbit-mark' : '.au-track[aria-hidden]')
    const origin = el.querySelector(source ? '.minimalism-orbit-origin' : '.au-origin')
    return {
      center:getComputedStyle(origin).opacity,
      rings:Array.from(rings,n=>{
        const cross = getComputedStyle(n,'::before')
        return [getComputedStyle(n).borderTopColor,cross.content,cross.color,cross.fontSize]
      }),
      marks:Array.from(marks,n=>[n.textContent,getComputedStyle(n).fontSize]),
    }
  },source)
  const periods = await track.evaluateAll(nodes=>nodes.map(n=>getComputedStyle(n).animationDuration))
  const decode = root.locator(source ? '.minimalism-text[data-motion=decode]' : '.au-letters[data-motion=decode]').first()
  await decode.scrollIntoViewIfNeeded()
  await resize(page,width,900)
  const letters = await decode.evaluate((el,source)=>{
    const letter = el.querySelector(source ? '.minimalism-text-letter' : '.au-unit>span')
    const style = getComputedStyle(letter)
    // Lexicon's inline text is wrapped by a block in the original.
    const lineBox = getComputedStyle(el).display==='inline' ? el.parentElement : el
    // WebKit rounds inline glyph bounds differently by 1/32px.
    return [style.fontSize,style.lineHeight,style.animationDuration,style.animationTimingFunction,
      letter.getBoundingClientRect().height.toFixed(1),lineBox.getBoundingClientRect().height]
  },source)
  return {guides,periods,letters}
}

async function main() {
  const engine = process.argv.includes('--webkit') ? webkit : chromium
  const browser = await engine.launch()
  try {
    // The Lexicon home embeds the example from the original motion guide.
    for (const [book,url] of [
      ['jaspr',original+'minimalism/'],
      ['lexicon',new URL('/arcane_lexicon/features/ascii-motion/',original).href],
    ]) {
      const pages = await Promise.all([url,reader+'#/'+book].map(async(url,i)=>{
        const page = await open(browser,url,{animate:true})
        await select(page,'minimalism',i===0)
        return page
      }))
      for (const width of [1440,375]) {
        const [before,after] = await Promise.all(pages.map((page,i)=>inspect(page,i===0,width)))
        assert.deepEqual(after,before,book+' '+width+' '+colorScheme)
      }
      await Promise.all(pages.map(page=>page.close()))
      console.log(engine.name(),book,colorScheme,'Minimalism rings, hover pause and decode matched at 1440 and 375px.')
    }
  } finally {
    await browser.close()
  }
}
main().catch(error=>{console.error(error);process.exitCode=1})
