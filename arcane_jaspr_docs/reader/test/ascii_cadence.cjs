// node ascii_cadence.cjs [original-root] [reader-root] [--dark] [--webkit]
const assert = require('node:assert/strict')
const {chromium,webkit} = require('playwright')
const {open,select,resize,original,reader,colorScheme} = require('./style_pages.cjs')

// Limit display callbacks to 30 Hz, as on a phone in low power mode.
// Keep the browser's timestamps and the real timer and rendering work.
async function cadence(grid) {
  const request = window.requestAnimationFrame.bind(window)
  const cancel = window.cancelAnimationFrame.bind(window)
  const pending = new Map()
  let frame = 0
  window.requestAnimationFrame = callback=>{
    const id = request(function gate(time) {
      if (time!==frame && time-frame<32) {
        pending.set(id,request(gate))
        return
      }
      pending.delete(id)
      frame = time
      callback(time)
    })
    return id
  }
  window.cancelAnimationFrame = id=>{
    cancel(pending.get(id) ?? id)
    pending.delete(id)
  }
  // Maintain the display clock while the reader sleeps between samples.
  let running = true
  function refresh() {
    if (running) window.requestAnimationFrame(refresh)
  }
  refresh()
  // All 19 layers in the same display frame count as a single update.
  const ticks = new Set()
  const observer = new MutationObserver(()=>ticks.add(frame))
  try {
    await new Promise(done=>setTimeout(done,350))
    observer.observe(grid,{childList:true,subtree:true,characterData:true})
    await new Promise(done=>setTimeout(done,1800))
    const times = [...ticks]
    return times.slice(1).map((t,i)=>t-times[i])
  } finally {
    running = false
    observer.disconnect()
    window.requestAnimationFrame = request
    window.cancelAnimationFrame = cancel
  }
}

async function run() {
  const engine = process.argv.includes('--webkit') ? webkit : chromium
  const browser = await engine.launch()
  try {
    const pages = await Promise.all([original+'ascii/',reader+'#/jaspr',reader+'#/lexicon'].map(async(url,i)=>{
      const page=await open(browser,url,{animate:true})
      await select(page,'ascii',i===0)
      const grid = page.locator(i?'pre[data-scene^=nebula]':'.kb-style-slot-active .ascii-grid').first()
      return {page,grid}
    }))
    for (const [width,height] of [[390,844],[844,390]]) {
      const results = await Promise.all(pages.map(async({page,grid})=>{
        await resize(page,width,height)
        await grid.scrollIntoViewIfNeeded()
        return grid.evaluate(cadence)
      }))
      for (const [i,intervals] of results.entries()) {
        const label = [engine.name(),colorScheme,width,['source','Jaspr','Lexicon'][i]].join(' ')
        const shortest = Math.min(...intervals)
        assert.ok(intervals.length>=8,label+' scene did not advance')
        assert.ok(shortest>=49,label+' ambient frame after '+shortest+'ms')
      }
    }
    console.log(engine.name(),colorScheme,'ASCII ambient pacing passed on portrait and landscape phones')
  } finally {
    await browser.close()
  }
}
run().catch(error=>{console.error(error);process.exitCode=1})
