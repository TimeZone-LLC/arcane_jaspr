// node home_geometry.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open,select,original,reader,colorScheme} = require('./style_pages.cjs')

const widths = [320,375,520,521,568,720,721,768,844,900,901,960,1024,1025,1160,1440,1920,2560]
const heights = new Map([[568,320],[844,390],[960,540],[1024,768],[1920,1080],[2560,1440]])

async function measure(page,theme,source,width) {
  await page.setViewportSize({width,height:heights.get(width) ?? 900})
  return page.evaluate(async ({theme,source})=>{
    const frame = () => new Promise(done=>requestAnimationFrame(done))
    await frame()
    await document.fonts.ready
    await frame()
    await frame()
    const root = document.querySelector(source
      ? '.kb-style-slot-active '+(theme === 'ascii' ? '.ascii-showcase' : '.minimalism-workbench')
      : '[aria-label=Article]')
    const rect = node => {
      if (!node || !node.getClientRects().length) throw Error('Missing home element at '+location.href)
      const {x,y,width,height} = node.getBoundingClientRect()
      return {x,y,width,height}
    }
    const action = name=>rect([...root.querySelectorAll('a,button')].find(el=>el.textContent.trim()===name))
    if (theme === 'ascii') return {
      field:rect(root.querySelector('pre')),
      background:rect(root.querySelector(source ? 'select' : '[role=combobox]')),
      previous:action('←'),
      next:action('→'),
      alphabet:rect(root.querySelector(source ? '#alphabet h2 > span.arcane-text:last-of-type' : 'h2')),
      banner:rect(root.querySelector('input')),
      family:rect(source ? [...root.querySelectorAll('select')].find(el=>el.textContent.includes('Density'))
        : [...root.querySelectorAll('[role=combobox]')].find(el=>el.labels[0]?.textContent==='Character family')),
      components:action('Components'),
      source:action('Source ↗'),
    }
    const {x,y,height} = rect(root.querySelector('h1'))
    return {
      title:{x,y,height},
      orbit:rect(root.querySelector(source ? '.minimalism-showcase-orbit' : '.au-orbit')),
      explore:action('Explore components'),
      motion:rect(root.querySelector('h2')),
      specimen:rect(root.querySelector('input')),
      duration:rect(root.querySelector(source ? 'select' : '[role=combobox]')),
      pause:action('Pause specimens'),
      replay:action('Replay motion'),
    }
  },{theme,source})
}

// Desktop ASCII Home has a drawer. Documentation pages use the persistent rail.
async function desktopDrawer(page) {
  const nav = page.getByRole('region',{name:'Documentation navigation'})
  const browse = page.getByRole('button',{name:'Browse docs',exact:true})
  const link = name=>nav.getByRole('link',{name,exact:true})
  const article = page.getByRole('region',{name:'Article'})
  const field = article.locator('pre[data-scene]').first()
  await browse.waitFor()
  await field.waitFor()
  assert.equal(await nav.isVisible(),false)
  await browse.click()
  await link('Home').waitFor()
  await page.getByPlaceholder('Search docs...').fill('button')
  await link('Home').waitFor({state:'hidden'})
  await link('Button').click()
  await page.waitForURL(reader+'#/jaspr/docs/components/button')
  await article.getByRole('heading',{name:/^Button$/i}).first().waitFor()
  await link('Home').click()
  await page.waitForURL(reader+'#/jaspr')
  await field.waitFor()
  await browse.waitFor()
  assert.equal(await nav.isVisible(),false)
  await browse.click()
  await nav.waitFor()
  assert.equal(await page.getByPlaceholder('Search docs...').inputValue(),'')
  await page.getByRole('button',{name:'Close navigation',exact:true}).click()
  await nav.waitFor({state:'hidden'})
}

async function checkBrush(page) {
  const article = page.getByRole('region',{name:'Article'})
  const scene = article.locator('pre[data-scene^=nebula]').first()
  const button = name=>article.getByRole('button',{name,exact:true})
  const start = Date.now()
  await page.clock.install({time:start})
  await page.reload({waitUntil:'networkidle'})
  await article.locator('pre[data-scene^=nebula][data-animating]').first().waitFor()
  await page.mouse.move(0,0)
  const {x,y,width,height} = await scene.boundingBox()
  const brush = ()=>page.mouse.move(x+width*.2,y+height*.25)
  const frame = async ()=>{
    await page.clock.runFor(16)
    return scene.textContent()
  }
  // Catch the first frame of a 50ms ambient sample. The following two
  // frames should differ only by the pointer's effect on the glyphs.
  await page.clock.pauseAt(start+60000)
  const initial = await frame()
  let art = initial
  for (let i=0;i<5 && art===initial;i++) art = await frame()
  assert.ok(art!==initial,'expected an animated background')
  await brush()
  const brushed = await frame()
  assert.ok(brushed !== art,'moving over the overlay should displace glyphs')
  await page.mouse.move(0,0)
  // The original dissipates the brush over 270ms while ambient motion
  // continues. The first unhovered frame must still contain displaced cells.
  assert.ok(await frame() !== art,'leaving the field cleared the brush abruptly')
  await page.clock.runFor(288)
  const before = await frame()
  let restored = before
  for (let i=0;i<5 && restored===before;i++) restored = await frame()
  assert.ok(restored!==before,'background did not advance after pointer exit')
  // Redraw this same sample with the entire pointer radius off the grid.
  // Any residual brush displacement would make the two frames differ.
  await scene.evaluate(el=>el.parentElement.dispatchEvent(
    new PointerEvent('pointermove',{clientX:-3000,clientY:-3000,pointerType:'mouse'})))
  assert.ok(await frame() === restored,'leaving the field should restore glyphs')
  await page.clock.resume()
  await button('Pause motion').click()
  await button('Play motion').waitFor()
  await article.locator('pre[data-scene^=nebula][data-animating]').waitFor({state:'hidden'})
  const still = await scene.textContent()
  await brush()
  await page.waitForTimeout(100)
  assert.ok(await scene.textContent() === still,'paused glyphs moved under the pointer')
  await page.mouse.move(0,0)
  await button('Play motion').click()
}

async function stoppedScene(pages) {
  // Start both scenes with the preference already present at mount.
  await Promise.all(pages.map(async page=>{
    await page.emulateMedia({reducedMotion:'reduce'})
    await page.reload({waitUntil:'networkidle'})
  }))
  for (const width of [320,375,1440]) {
    const [originalGrid,readerGrid] = await Promise.all(pages.map(async (page,i)=>{
      await page.setViewportSize({width,height:900})
      const field = page.locator(i === 0
        ? '.kb-style-slot-active .ascii-showcase pre'
        : '[aria-label=Article] pre[data-scene]').first()
      await field.waitFor()
      return field.evaluate(async el=>{
        await document.fonts.ready
        // Allow the resize observer to repaint the static frame.
        const frame = () => new Promise(done=>requestAnimationFrame(done))
        await frame()
        await frame()
        await frame()
        const text = el.textContent
        await new Promise(done=>setTimeout(done,150))
        if (!text.trim() || text !== el.textContent || el.hasAttribute('data-animating')) {
          throw Error('Expected static ASCII artwork at '+location.href+' width '+innerWidth)
        }
        // The outer pre and its individual glyph layers have different line heights.
        const style = getComputedStyle(el.querySelector('span'))
        return {fontSize:style.fontSize,lineHeight:style.lineHeight}
      })
    }))
    assert.deepEqual(readerGrid,originalGrid,'reduced motion ASCII grid at '+width)
    if (width===1440) {
      const page = pages[1]
      const article = page.getByRole('region',{name:'Article'})
      const field = article.locator('pre[data-scene]').first()
      const before = await field.textContent()
      await page.mouse.move(360,330)
      await page.waitForTimeout(100)
      assert.ok(await field.textContent()===before,'reduced motion glyphs moved under the pointer')
      await article.getByRole('button',{name:'Next background'}).click()
      await article.locator('pre[data-scene^=aurora]').first().waitFor()
      const switched = await field.evaluate(async el=>{
        await new Promise(done=>requestAnimationFrame(()=>requestAnimationFrame(done)))
        const style = getComputedStyle(el.querySelector('span'))
        return {fontSize:style.fontSize,lineHeight:style.lineHeight}
      })
      assert.deepEqual(switched,originalGrid,'swapping a paused scene must preserve the grid')
      assert.ok(await field.textContent()!==before,'changing a paused scene should redraw it')
    }
  }
}

async function main() {
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  const differences = []
  try {
    for (const theme of ['ascii','minimalism']) {
      const pages = await Promise.all([open(browser,original+theme+'/'),open(browser,reader+'#/jaspr')])
      await Promise.all(pages.map((page,i)=>select(page,theme,i===0)))
      for (const width of widths) {
        const [expected,actual] = await Promise.all(pages.map((page,i)=>measure(page,theme,i===0,width)))
        if (theme === 'ascii') {
          const nav = pages[1].getByRole('region',{name:'Documentation navigation'})
          const rail = width > 900 && width <= 1024
          assert.equal(await nav.isVisible(),rail,'ASCII Home rail at '+width)
          if (rail) assert.ok(await nav.getByRole('link',{name:'Home',exact:true}).isVisible())
        }
        for (const [name,box] of Object.entries(expected)) {
          assert.ok(box.height>0,theme+' '+width+' '+name+' reference height')
          for (const [key,value] of Object.entries(box)) {
            const measured = actual[name][key]
            // Grid and flex layout can round fractional CSS pixels differently.
            if (!(Math.abs(value-measured)<=0.1)) {
              differences.push({theme,width,name,key,expected:value,actual:measured})
            }
          }
        }
      }
      if (theme === 'ascii') {
        await pages[1].setViewportSize({width:1440,height:900})
        await desktopDrawer(pages[1])
        await checkBrush(pages[1])
        await stoppedScene(pages)
      }
      await Promise.all(pages.map(page=>page.close()))
    }
  } finally {
    await browser.close()
  }
  assert.deepEqual(differences,[])
  console.log('ASCII geometry, drawer and stopped grid, Minimalism title, orbit and study controls passed',colorScheme,widths)
}

main().catch(error=>{console.error(error);process.exitCode=1})
