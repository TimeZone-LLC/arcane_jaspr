// node ascii_frames.cjs [original-root] [reader-root] [--dark] [--webkit]
const assert = require('node:assert/strict')
const {chromium,webkit} = require('playwright')
const {select,registry,chooseOption,pickerLabels,resize,original,reader,colorScheme} = require('./style_pages.cjs')
const engine = process.argv.includes('--webkit') ? webkit : chromium

function measure(grid) {
  const box = grid.getBoundingClientRect()
  const ctx = document.createElement('canvas').getContext('2d',{willReadFrequently:true})
  const planes = Array.from(grid.children,el=>{
    const style = getComputedStyle(el)
    ctx.fillStyle = style.color
    ctx.fillRect(0,0,1,1)
    const rgba = [...ctx.getImageData(0,0,1,1).data]
    return {
      text:el.textContent.trimEnd(),rgba,opacity:style.opacity,
      font:style.fontFamily.split(',')[0],size:style.fontSize,
      height:style.lineHeight,spacing:style.letterSpacing,align:style.textAlign,
    }
  })
  return {box:[box.x,box.y,box.width,box.height],planes}
}

async function run() {
  const browser = await engine.launch()
  const errors = []
  try {
    const sites = await Promise.all([original+'ascii/', reader+'#/jaspr'].map(async(url,i)=>{
      const page = await browser.newPage({viewport:{width:1440,height:920},reducedMotion:'reduce',colorScheme})
      page.on('pageerror',error=>errors.push(error.message))
      page.setDefaultTimeout(8000)
      await page.goto(url,{waitUntil:'networkidle'})
      await select(page,'ascii',!i)
      const scope = page.locator(i?'[aria-label=Article]':'.kb-style-slot-active')
      const grid = scope.locator(i?'pre[data-scene]':'.ascii-grid').first()
      const picker = i ? scope.getByRole('combobox',{name:'Background',exact:true})
        : scope.locator('select:visible').filter({hasText:'01 Nebula'}).first()
      const labels = i ? await pickerLabels(picker) : await picker.locator('option').allTextContents()
      const choose = index => i ? chooseOption(picker,labels[index]) : picker.selectOption({index})
      return {page,grid,choose,labels}
    }))
    const [source,app] = sites
    assert.equal(source.labels.length,15)
    assert.deepEqual(app.labels,source.labels)
    const failures = []
    for (const [width,height] of [[1440,920],[375,812],[568,320]]) {
      // Keep the field visible on short screens. The reader pauses work on
      // clipped fields even when a different illustration has been selected.
      await Promise.all(sites.map(async ({page})=>{
        await page.evaluate(()=>scrollTo(0,0))
        await resize(page,width,height)
      }))
      for (const [index,label] of source.labels.entries()) {
        const [expected,actual] = await Promise.all(sites.map(async({page,grid,choose})=>{
          await choose(index)
          await page.evaluate(()=>scrollTo(0,0))
          await resize(page,width,height)
          return grid.evaluate(measure)
        }))
        const name = [width,label].join(' ')
        if (expected.box.some((n,i)=>Math.abs(n-actual.box[i])>1)) {
          failures.push(name+' scene bounds '+expected.box+' vs '+actual.box)
        }
        assert.equal(actual.planes.length,19)
        const diffs = new Set()
        expected.planes.forEach((plane,i)=>{
          for (const [key,value] of Object.entries(plane)) {
            const got = actual.planes[i][key]
            if (key==='rgba' ? value.some((n,j)=>Math.abs(n-got[j])>1) : value!==got) diffs.add(key)
          }
        })
        if (diffs.size) failures.push(name+' '+[...diffs].join(', '))
      }
    }
    // Switching to a background while paused must start at frame zero even
    // after a different background has been playing.
    await resize(app.page,1440,920)
    await app.page.emulateMedia({reducedMotion:'no-preference'})
    const moving = app.page.locator('pre[data-scene][data-animating]').first()
    await moving.waitFor()
    const initial = await moving.textContent()
    await app.page.waitForFunction(before=>document.querySelector('pre[data-scene]').textContent!==before,initial)
    await app.page.emulateMedia({reducedMotion:'reduce'})
    await moving.waitFor({state:'hidden'})
    const reset = await Promise.all(sites.map(async({page,choose,grid})=>{
      await resize(page,1440,920)
      await choose(0)
      await resize(page,1440,920)
      return grid.evaluate(measure)
    }))
    if (reset[0].planes.some((plane,i)=>plane.text!==reset[1].planes[i].text)) failures.push('Playback leaked into next scene')
    const {palettes} = (await registry(source.page)).find(style=>style.id==='ascii')
    assert.equal(palettes.length,6)
    for (const {id,label} of palettes) {
      await source.page.evaluate(id=>localStorage.setItem('arcane-palette-id-ascii',id),id)
      await select(source.page,'ascii',true)
      await source.page.waitForFunction(id=>document.getElementById('arcane-root').dataset.arcanePalette===id,id)
      await app.page.getByRole('button',{name:'Palette',exact:true}).click()
      const menu = app.page.getByRole('menu',{name:'Palettes'})
      await menu.getByRole('menuitemradio',{name:label,exact:true}).click()
      await menu.waitFor({state:'hidden'})
      const [before,after] = await Promise.all(sites.map(async({page,grid})=>{
        await resize(page,1440,920)
        return grid.evaluate(measure)
      }))
      before.planes.forEach(({rgba,opacity},i)=>{
        const plane = after.planes[i]
        if (opacity!==plane.opacity || rgba.some((channel,j)=>Math.abs(channel-plane.rgba[j])>1)) {
          failures.push(label+' layer '+i+' '+rgba+' vs '+plane.rgba)
        }
      })
    }
    assert.deepEqual(errors,[])
    assert.equal(failures.length,0,failures.join('\n'))
    console.log(engine.name(),colorScheme,'15 ASCII scenes matched at three sizes, with six palette checks and reset after playback.')
  } finally {
    await browser.close()
  }
}
run().catch(error=>{console.error(error);process.exitCode=1})
