// Exercise the web document and the independently scrolling navigation panes.
const assert = require('node:assert/strict')
const {chromium, webkit} = require('playwright')
const {themes} = require('./style_pages.cjs')
const engine = process.argv.includes('--webkit') ? webkit : chromium
const base = process.argv.slice(2).find(arg=>!arg.startsWith('--')) || 'http://127.0.0.1:19848/reader/'

async function check() {
  const browser = await engine.launch()
  try {
    const page = await browser.newPage({viewport:{width:1440,height:740},reducedMotion:'reduce'})
    page.setDefaultTimeout(10000)
    const button = name => page.getByRole('button',{name,exact:true})
    const article = page.getByRole('region',{name:'Article'})
    const nav = page.getByRole('region',{name:'Documentation navigation'})
    const contents = page.getByRole('region',{name:'Page contents'})
    const position = () => page.evaluate(()=>scrollY)
    const settle = () => page.evaluate(async()=>{
      await document.fonts.ready
      await new Promise(done=>requestAnimationFrame(()=>requestAnimationFrame(done)))
    })
    await page.goto(base+'#/jaspr/docs',{waitUntil:'networkidle'})
    for (const [id,label] of Object.entries(themes)) {
      await button('Reader theme').click()
      await page.getByRole('menu',{name:'Stylesheets'}).getByRole('menuitemradio',{name:label,exact:true}).click()
      await settle()
      await article.evaluate(el=>el.focus({preventScroll:true}))
      await page.keyboard.press('PageDown')
      await page.waitForFunction(()=>scrollY>100)
      // Keyboard scrolling can keep moving the viewport after PageDown.
      await page.evaluate(()=>new Promise(resolve=>{
        let y = scrollY, frames = 0
        function checkPosition() {
          frames = scrollY === y ? frames+1 : 0
          y = scrollY
          if (frames >= 4) resolve()
          else requestAnimationFrame(checkPosition)
        }
        requestAnimationFrame(checkPosition)
      }))
      const bar = await page.locator('.reader-toolbar').boundingBox()
      const sidebar = await nav.boundingBox()
      const index = await contents.boundingBox()
      const pin = id === 'win95' ? 3 : bar.height
      assert.ok(id === 'win95' ? bar.y < 0 : Math.abs(bar.y)<1,label+' toolbar')
      for (const box of [sidebar,index]) {
        assert.ok(box.y >= pin-1 && box.y <= pin+3,label+' pinned navigation '+box.y)
      }
      await contents.getByRole('button',{name:'Advanced Imports',exact:true}).click()
      await settle()
      const title = await article.getByText('Advanced Imports',{exact:true}).first().boundingBox()
      assert.ok(Math.abs(title.y-pin)<=1,label+' anchor '+title.y)
      assert.equal(await article.evaluate(el=>el.scrollTop),0,label+' nested scrolling')
      if (id === 'ascii') {
        // Scrolling manually should move the active indicator too.
        const active = title => contents.getByRole('button',{name:title,exact:true})
          .getByText('→',{exact:true})
        await active('Advanced Imports').waitFor()
        await page.evaluate(()=>window.scrollTo(0,0))
        await active('Primary Import').waitFor()
        await article.getByRole('heading',{name:'Same UI in Plain Jaspr',exact:true})
          .evaluate(node=>node.scrollIntoView({block:'start'}))
        await active('Same UI in Plain Jaspr').waitFor()
      }
      await nav.getByRole('link',{name:'Installation',exact:true}).click()
      await page.waitForFunction(()=>location.hash.includes('installation') && scrollY===0)
      await nav.getByRole('link',{name:'Overview',exact:true}).click()
      await page.waitForFunction(()=>location.hash==='#/jaspr/docs')
      await page.setViewportSize({width:375,height:740})
      await button('Browse docs').waitFor()
      await settle()
      if (id !== 'win95') await page.evaluate(()=>window.scrollTo(0,300))
      await settle()
      const reading = await position()
      await button('Browse docs').click()
      await nav.waitFor()
      const drawer = await nav.boundingBox()
      assert.ok(drawer.y>=0 && drawer.y+drawer.height<=741,label+' mobile drawer')
      await button('Close navigation').click()
      await nav.waitFor({state:'hidden'})
      assert.equal(await position(),reading,label+' reading position')
      await page.evaluate(()=>window.scrollTo(0,0))
      await page.setViewportSize({width:1440,height:740})
      await nav.waitFor()
      console.log(label,'document scrolling, anchors, route reset and mobile drawer passed')
    }
  } finally {
    await browser.close()
  }
}

check().catch(error=>{console.error(error);process.exitCode=1})
