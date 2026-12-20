// Run against a release site. Intervals between animation callbacks include
// browser scheduling and are distinct from Flutter's build and raster times.
const {choose} = require('./picker.cjs')
const {chromium} = require('playwright')
const {root, server} = require('./site.cjs')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')

async function measure(node, exercise) {
  await node.scrollIntoViewIfNeeded()
  return node.evaluate(async (element, exercise) => {
    const scroll = exercise === 'scroll'
    const signal = exercise === 'signal'
    const next = () => new Promise(resolve => requestAnimationFrame(resolve))
    let changes = 0
    const observer = new MutationObserver(() => changes++)
    observer.observe(element, signal
      ? {attributes:true,attributeFilter:['aria-valuenow']}
      : {subtree:true,characterData:true,childList:true})
    for (let i=0; i<10; i++) await next()
    changes = 0
    const intervals = []
    const start = await next()
    let previous = start
    let maxRows = 0
    let maxCells = 0
    const duration = scroll ? 2000 : 4000
    while (previous-start < duration) {
      const now = await next()
      intervals.push(now-previous)
      previous = now
      if (scroll) {
        element.scrollTop = Math.min(1, (now-start)/duration)*5200
        maxRows = Math.max(maxRows, element.querySelectorAll('[role=listitem]').length)
      } else if (!signal) {
        for (const plane of element.children) {
          maxCells = Math.max(maxCells, plane.textContent.length)
        }
      }
    }
    observer.disconnect()
    intervals.sort((a,b)=>a-b)
    const percentile = p => +intervals[Math.ceil(intervals.length*p)-1].toFixed(2)
    return {
      callbacks:intervals.length, medianMs:percentile(.5), p95Ms:percentile(.95),
      intervalsOver25Ms:intervals.filter(ms=>ms>25).length,
      mutationBatches:changes,
      ...(scroll ? {maxRows} : {}),
      ...(exercise==='scene' ? {maxCells} : {}),
    }
  }, exercise)
}

// Force expensive scene measurements only after the timed exercise. Keep
// pointer handling and the browser's clock untouched during the benchmark.
async function checkSampling(page, field) {
  async function overload() {
    await field.evaluate(el => {
      const read = Object.getOwnPropertyDescriptor(Element.prototype,'clientWidth').get
      Object.defineProperty(el, 'clientWidth', {
        configurable:true,
        get() {
          const until=performance.now()+7
          while (performance.now()<until) {}
          return read.call(this)
        }
      })
    })
    try {
      await page.waitForSelector('pre[data-sampling=compact]',{timeout:4000})
    } finally {
      await field.evaluate(el => { delete el.clientWidth })
    }
  }
  const rows = () => field.evaluate(el => Math.max(...Array.from(
    el.children, plane => plane.textContent.split('\n').length)))
  // Start at full detail even when the timed run hit sustained pressure.
  await page.emulateMedia({reducedMotion:'reduce'})
  await page.waitForSelector('pre[data-scene]:not([data-animating]):not([data-sampling])')
  const full = await rows()
  await page.emulateMedia({reducedMotion:'no-preference'})
  await page.waitForSelector('pre[data-animating]')
  await overload()
  const compact = await rows()
  assert.ok(compact < full, JSON.stringify({full,compact}))
  await page.waitForSelector('pre[data-sampling=compact]',{state:'detached',timeout:16000})
  const recovered = await rows()
  assert.equal(recovered,full)

  // Simulate slow browser work after the adapter has finished writing glyphs.
  // The timer around grid generation cannot observe this delay.
  const deferred = await field.evaluate(async el=>{
    const stall=new MutationObserver(()=>{
      // Stall through two 50 ms samples so the next frame misses its
      // deadline by more than the adapter’s 25 ms tolerance.
      const end=performance.now()+110
      while(performance.now()<end) {}
    })
    stall.observe(el,{subtree:true,childList:true,characterData:true})
    const until=performance.now()+4000
    try {
      while(el.dataset.sampling!=='compact' && performance.now()<until){
        await new Promise(resolve=>requestAnimationFrame(resolve))
      }
      await new Promise(resolve=>requestAnimationFrame(resolve))
      return Math.max(...Array.from(el.children,plane=>plane.textContent.split('\n').length))
    } finally {
      stall.disconnect()
    }
  })
  assert.equal(deferred,compact,'Slow frames after DOM writes should reduce scene detail')

  await page.emulateMedia({reducedMotion:'reduce'})
  await page.waitForSelector('pre[data-sampling=compact]',{state:'detached',timeout:2000})
  assert.equal(await field.evaluate(el=>getComputedStyle(el).willChange),'auto')
  const paused = await rows()
  assert.equal(paused,full)
  return {full,compact,recovered,deferred,paused}
}

async function run() {
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  try {
    const viewport = {width:1280,height:860}
    const page = await browser.newPage({viewport,reducedMotion:'no-preference'})
    const errors = []
    page.on('pageerror', e=>errors.push(e.message))
    const press = name => page.getByRole('button',{name,exact:true}).click()
    await page.goto('http://127.0.0.1:'+server.address().port,{waitUntil:'networkidle'})
    await press('Gallery')
    const list = page.locator('[role=list]').filter({hasText:'Record 1'})
    const scroll = await measure(list,'scroll')
    await page.getByText('Record 101',{exact:true}).waitFor()
    assert.equal(await page.getByText('Record 1',{exact:true}).count(),0)
    assert.ok(scroll.maxRows>0 && scroll.maxRows<=12)
    assert.ok(scroll.mutationBatches>0)
    await press('Ascii')
    const field = page.locator('pre[data-scene]')
    const scene = await measure(field,'scene')
    assert.ok(scene.maxCells>0 && scene.maxCells<=161*56)
    assert.ok(scene.mutationBatches>1)
    assert.equal(await field.evaluate(el=>getComputedStyle(el).willChange),'transform')
    // Compact height leaves enough space to move the whole scene offscreen.
    const signalViewport = {width:375,height:540}
    await page.setViewportSize(signalViewport)
    const meter = page.getByRole('meter',{name:'Wave amplitude'})
    await meter.scrollIntoViewIfNeeded()
    await page.evaluate(()=>window.scrollTo(0,document.documentElement.scrollHeight))
    await page.waitForFunction(()=>document.querySelector('pre[data-scene]').getBoundingClientRect().bottom<=0, null, {timeout:3000})
    await page.waitForTimeout(120)
    assert.equal(await field.evaluate(el=>getComputedStyle(el).willChange),'auto')
    const frozen = await field.textContent()
    const signal = await measure(meter,'signal')
    assert.ok(signal.mutationBatches>1,'The visible chart must update while the field is offscreen')
    assert.equal(await field.textContent(),frozen)
    await field.scrollIntoViewIfNeeded()
    await page.waitForFunction(before=>document.querySelector('pre[data-scene]').textContent!==before,frozen)
    assert.equal(await field.evaluate(el=>getComputedStyle(el).willChange),'transform')
    const sampling = await checkSampling(page, field)
    // A wide or tall scene must cover the viewport even at the grid limit.
    await page.setViewportSize({width:1920,height:1080})
    await page.emulateMedia({reducedMotion:'reduce'})
    await choose(page.getByRole('combobox',{name:'Scene'}), {label:'dust'})
    await choose(page.getByRole('combobox',{name:'Glyphs'}), {label:'binary'})
    await page.addStyleTag({content:'pre[data-scene]{width:1728px!important;height:960px!important}'})
    await field.scrollIntoViewIfNeeded()
    await page.waitForFunction(()=>Array.from(document.querySelectorAll('pre[data-scene] span')).some(span=>span.textContent.split('\n').length>=52),null,{timeout:3000})
    const coverage = await field.evaluate(el=>{
      const bounds=el.getBoundingClientRect()
      const range=document.createRange()
      let right=0, bottom=0, cols=0, rows=0
      for (const layer of el.children) {
        const lines=layer.textContent.split('\n')
        rows=Math.max(rows,lines.length)
        cols=Math.max(cols,...lines.map(row=>row.length))
        range.selectNodeContents(layer)
        for (const rect of range.getClientRects()) {
          right=Math.max(right,rect.right-bounds.left)
          bottom=Math.max(bottom,rect.bottom-bounds.top)
        }
      }
      return {cols,rows,width:bounds.width,height:bounds.height,right,bottom}
    })
    assert.ok(coverage.width===1728 && coverage.height===960,JSON.stringify(coverage))
    assert.ok(coverage.cols<=160 && coverage.rows<=56,JSON.stringify(coverage))
    assert.ok(coverage.right<=coverage.width+2 && coverage.bottom<=coverage.height+2,JSON.stringify(coverage))
    assert.ok(coverage.right>=coverage.width*.95 && coverage.bottom>=coverage.height*.95,JSON.stringify(coverage))
    assert.deepEqual(errors,[])
    const results = {chromium:browser.version(),viewport,scroll,scene,signalViewport,signal,sampling,coverage}
    fs.writeFileSync(path.join(root,'../performance.json'),JSON.stringify(results,null,2)+'\n')
    console.log(results)
  } finally {
    await browser.close()
  }
}

server.listen(0,'127.0.0.1',()=>run().catch(e=>{
  console.error(e)
  process.exitCode=1
}).finally(()=>server.close()))
