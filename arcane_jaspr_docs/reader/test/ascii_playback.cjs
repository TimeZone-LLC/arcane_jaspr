// node ascii_playback.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open,select,original,reader,colorScheme} = require('./style_pages.cjs')

async function railTiming(edge) {
  await edge.scrollIntoViewIfNeeded()
  return edge.evaluate(el => {
    const style = getComputedStyle(el,'::after')
    return {
      duration:style.animationDuration,
      easing:style.animationTimingFunction,
      direction:style.animationDirection,
      iterations:style.animationIterationCount,
      state:style.animationPlayState,
    }
  })
}

async function run() {
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  try {
    const [source,page] = await Promise.all([
      open(browser,original+'ascii/',{animate:true}),
      open(browser,reader+'#/jaspr',{animate:true}),
    ])
    const errors = []
    page.on('pageerror',error=>errors.push(error.message))
    await Promise.all([select(source,'ascii',true),select(page,'ascii',false)])
    const article = page.getByRole('region',{name:'Article'})
    const toolbar = name => page.locator('.reader-toolbar').getByRole('button',{name,exact:true})
    const hero = name => article.getByRole('button',{name,exact:true})
    const originalEdge = source.locator('.kb-style-slot-active #component-lab .ascii-preview > .ascii-edges > .ascii-east')
    const frame = article.locator('[data-ascii-dotted]')
    const edgeSelector = '[data-ascii-dotted] > [data-ascii-frame] > [data-edge=right]'
    const edge = article.locator(edgeSelector)
    const expected = await railTiming(originalEdge)
    assert.deepEqual(expected,{
      duration:'16s',easing:'steps(16)',direction:'alternate',iterations:'infinite',state:'running',
    },'original Ascii rail')
    await frame.scrollIntoViewIfNeeded()
    await frame.and(page.locator('[data-motion-visible]')).waitFor()
    assert.deepEqual(await railTiming(edge),expected,'reader Ascii rail')
    const top = await edge.evaluate(el=>getComputedStyle(el,'::after').top)
    await page.waitForFunction(({edgeSelector,top})=>{
      const el = document.querySelector(edgeSelector)
      return el && getComputedStyle(el,'::after').top !== top
    },{edgeSelector,top})

    const scene = article.locator('pre[data-scene^=nebula]')
    const live = scene.and(page.locator('[data-animating]'))
    await scene.scrollIntoViewIfNeeded()
    await live.waitFor()
    await toolbar('Pause motion').click()
    await hero('Play motion').waitFor()
    await live.waitFor({state:'detached'})

    await select(page,'minimalism',false)
    const orbit = article.locator('.au-orbit[data-animate]')
    await orbit.scrollIntoViewIfNeeded()
    const track = orbit.locator('.au-track').first()
    const before = await track.evaluate(el=>getComputedStyle(el).transform)
    await page.waitForFunction(previous=>{
      const el = document.querySelector('.au-orbit .au-track')
      return el && getComputedStyle(el).animationPlayState === 'running' &&
        getComputedStyle(el).transform !== previous
    },before)

    await select(page,'ascii',false)
    await toolbar('Resume motion').waitFor()
    await scene.scrollIntoViewIfNeeded()
    await hero('Play motion').waitFor()
    assert.equal(await live.count(),0,'Ascii should remain paused across stylesheet changes')
    await hero('Play motion').click()
    await toolbar('Pause motion').waitFor()
    await live.waitFor()
    const cells = await scene.textContent()
    await page.waitForFunction(previous=>{
      const el = document.querySelector('pre[data-scene^=nebula][data-animating]')
      return el && el.textContent !== previous
    },cells)
    // The OS owns this setting. Its temporary override must not save
    // a manual pause or leave an active pause control in the toolbar.
    await page.emulateMedia({reducedMotion:'reduce'})
    await hero('Reduced motion').waitFor()
    assert.equal(await toolbar('Pause motion').count(),0)
    assert.equal(await toolbar('Resume motion').count(),0)
    await page.emulateMedia({reducedMotion:'no-preference'})
    await live.waitFor()
    await toolbar('Pause motion').waitFor()

    // Lexicon embeds this showcase without a global ASCII toolbar.
    await page.goto(reader+'#/lexicon',{waitUntil:'networkidle'})
    await select(page,'ascii',false)
    await hero('Pause motion').click()
    await hero('Play motion').waitFor()
    await frame.scrollIntoViewIfNeeded()
    assert.equal((await railTiming(edge)).iterations,'1')
    await hero('Play motion').click()
    await frame.scrollIntoViewIfNeeded()
    await frame.and(page.locator('[data-motion-visible]')).waitFor()
    assert.deepEqual(await railTiming(edge),expected)
    assert.deepEqual(errors,[])
    console.log('Ascii rail, Minimalism orbit and shared playback controls passed ('+colorScheme+').')
  } finally {
    await browser.close()
  }
}

run().catch(error=>{console.error(error);process.exitCode=1})
