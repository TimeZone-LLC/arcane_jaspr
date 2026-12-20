// node select_popup.cjs [original-root] [reader-root] [--dark] [--webkit]
const assert = require('node:assert/strict')
const {chromium,webkit} = require('playwright')
const {open,resize,select,original,reader,themes,colorScheme} = require('./style_pages.cjs')

function measure(panel) {
  const bounds = panel.getBoundingClientRect()
  function face(el) {
    const r = el.getBoundingClientRect()
    const s = getComputedStyle(el)
    return [
      r.x-bounds.x,r.y-bounds.y,r.width,r.height,s.padding,s.margin,
      s.fontSize,s.lineHeight,s.fontWeight,s.border,s.borderRadius,
      s.backgroundColor,s.color,s.boxShadow,
    ]
  }
  return [face(panel),...[...panel.querySelectorAll('[role=option]')].map(face)]
}

async function check(browser,touch) {
  const route = 'docs/components/select'
  const pages = await Promise.all([original+route+'/',reader+'#/jaspr/'+route].map(async url=>{
    if (!touch) return open(browser,url)
    const page = await browser.newPage({viewport:{width:1440,height:920},hasTouch:true,
      isMobile:true,reducedMotion:'reduce',colorScheme})
    await page.goto(url,{waitUntil:'networkidle'})
    return page
  }))
  const errors = []
  const app = pages[1]
  app.on('pageerror',error=>errors.push(error.message))
  try {
    for (const theme of ['neucomic','neubrutalism']) {
      const name = [theme,colorScheme,touch?'touch':'mouse'].join(' ')
      const [source,result] = await Promise.all(pages.map(async (page,i)=>{
        page.setDefaultTimeout(7000)
        await resize(page,1440,920)
        await select(page,theme,!i)
        await resize(page,touch?375:1440,920)
        const demo = page.locator(i ? '[aria-label=Article] .arcane-ui' : '.kb-style-slot-active .arcane-demo-preview-scope').first()
        const trigger = demo.getByRole('combobox').first()
        if (touch) await trigger.tap()
        else await trigger.click()
        const menu = page.getByRole('listbox',{name:'Plan',exact:true})
        await menu.waitFor()
        await resize(page,touch?375:1440,920)
        const option = name=>menu.getByRole('option',{name,exact:true})
        assert.equal(await option('Pro').getAttribute('aria-selected'),'true',name)
        const geometry = await menu.evaluate(measure)
        if(i) {
          const [panel,field] = await Promise.all([menu.boundingBox(),trigger.boundingBox()])
          assert.ok(panel.x>=0 && panel.x+panel.width<=page.viewportSize().width,name+' offscreen')
          assert.ok(Math.abs(panel.y-field.y-field.height-8)<1,name+' gap')
          if(touch) await option('Starter').tap()
          else await option('Starter').click()
          await menu.waitFor({state:'hidden'})
          assert.equal(await trigger.getAttribute('value'),'starter',name)
          await trigger.press('ArrowDown')
          await menu.waitFor()
          for(const [key,expected] of [['End','Enterprise'],['ArrowDown','Starter'],['ArrowUp','Enterprise'],['Home','Starter']]) {
            await page.keyboard.press(key)
            assert.ok(await option(expected).evaluate(el=>el===document.activeElement),name+' '+key)
          }
          await page.keyboard.press('Escape')
          await menu.waitFor({state:'hidden'})
          assert.ok(await trigger.evaluate(el=>el===document.activeElement),name+' Escape focus')
          assert.equal(await trigger.getAttribute('value'),'starter',name+' cancellation')
          await trigger.press('Space')
          await menu.waitFor()
          await page.keyboard.press('p')
          await page.keyboard.press('Enter')
          await menu.waitFor({state:'hidden'})
          assert.equal(await trigger.getAttribute('value'),'pro',name+' keyboard selection')
        } else {
          await page.keyboard.press('Escape')
        }
        return geometry
      }))
      assert.equal(source.length,4)
      assert.deepEqual(result,source,name+' listbox and options')
    }
    assert.deepEqual(errors,[])
  } finally {
    await Promise.all(pages.map(page=>page.close()))
  }
}

async function checkSourcePicker(browser) {
  const page = await open(browser,reader+'#/jaspr/docs/components/button')
  page.setDefaultTimeout(7000)
  const role = (role,name)=>page.getByRole(role,{name,exact:true})
  const source = role('combobox','Code example')
  const menu = role('listbox','Code example')
  const code = role('region','Article').locator('code').first()
  const documentPosition = ()=>page.evaluate(()=>[
    scrollY,document.documentElement.clientWidth,getComputedStyle(document.documentElement).overflowY,
  ])
  try {
    for (const id of Object.keys(themes)) {
      await resize(page,1440,920)
      await select(page,id,false)
      if (await role('button','View code').isVisible()) await role('button','View code').click()
      for (const width of [1440,375]) {
        await resize(page,width,920)
        const options = role('button','Preview options')
        if (await options.isVisible() && !await source.isVisible()) await options.click()
        const name = [id,width,colorScheme,'Code example'].join(' ')
        await source.evaluate(el=>el.scrollIntoView({block:'center'}))
        const before = await documentPosition()
        await source.click()
        await menu.waitFor()
        await resize(page,width,920)
        assert.equal(await menu.getAttribute('data-menu-style'),id,name+' listbox style')
        assert.equal(await source.getAttribute('aria-controls'),await menu.getAttribute('id'),name)
        assert.deepEqual(await documentPosition(),before,name+' changed page scroll')
        const selected = menu.getByRole('option',{selected:true})
        const shared = width===1440
        const next = shared ? 'Arcane UI' : 'Arcane Jaspr'
        assert.equal(await selected.getAttribute('value'),shared?'Arcane Jaspr':'Arcane UI',name)
        assert.ok(await selected.evaluate(el=>el===document.activeElement),name+' selected focus')
        const [panel,field] = await Promise.all([menu.boundingBox(),source.boundingBox()])
        assert.ok(panel.x>=0 && panel.x+panel.width<=width+1 && panel.width>=field.width-1,name)
        if (field.x+panel.width<=width-8) assert.ok(Math.abs(panel.x-field.x)<=1,name+' alignment')
        await menu.getByRole('option',{name:next,exact:true}).click()
        await menu.waitFor({state:'hidden'})
        assert.equal(await source.getAttribute('value'),next,name)
        assert.match(await code.textContent(),shared ? /Widget buttonExample\(/ : /ArcaneBox\(/,name)
      }
    }
  } finally {await page.close()}
}

async function main(){
  const engine = process.argv.includes('--webkit') ? webkit : chromium
  const browser = await engine.launch()
  try{
    await checkSourcePicker(browser)
    await check(browser,false)
    await check(browser,true)
    console.log(engine.name(),colorScheme,'Source picker passed all seven themes and print selectors matched with mouse, keyboard and touch.')
  }finally{await browser.close()}
}
main().catch(error=>{console.error(error);process.exitCode=1})
