// node date_popup.cjs [original-root] [reader-root] [--dark] [--webkit]
const assert = require('node:assert/strict')
const {chromium,webkit} = require('playwright')
const {open,resize,select,themes,original,reader,colorScheme} = require('./style_pages.cjs')

function measure(popup) {
  // Convert CSS color-mix values and hex colors to the same sRGB bytes.
  const canvas = document.createElement('canvas').getContext('2d')
  function color(value) {
    canvas.clearRect(0,0,1,1)
    canvas.fillStyle=value
    canvas.fillRect(0,0,1,1)
    return [...canvas.getImageData(0,0,1,1).data]
  }
  const box = popup.getBoundingClientRect()
  const days = [...popup.querySelectorAll('[data-calendar][aria-pressed],.arcane-calendar-day')]
  const face = getComputedStyle(popup)
  return {
    width:box.width,height:box.height,shadow:face.boxShadow,fill:face.backgroundColor,
    radius:face.borderRadius,padding:face.padding,
    days:days.map(day=>{
      const rect = day.getBoundingClientRect()
      const s = getComputedStyle(day)
      return {
        x:rect.left-box.left,y:rect.top-box.top,width:rect.width,height:rect.height,
        style:[s.fontSize,s.fontWeight,color(s.color),color(s.backgroundColor),s.borderRadius],
      }
    }),
  }
}

function compare(result,source,theme,name) {
  const near = (a,b,key)=>assert.ok(Math.abs(a-b)<=1,name+' '+key+' '+a+' vs '+b)
  for(const key of ['width','height']) near(result[key],source[key],key)
  for(const key of ['padding','radius','shadow']) assert.equal(result[key],source[key],name+' '+key)
  // A solid Neon surface keeps text below the popup from showing through.
  if(theme!=='neon') assert.equal(result.fill,source.fill,name+' fill')
  assert.equal(source.days.length,42,name)
  assert.equal(result.days.length,42,name)
  for(const [index,day] of result.days.entries()) {
    const expected=source.days[index]
    for(const key of ['x','y','width','height']) near(day[key],expected[key],'day '+index+' '+key)
    assert.deepEqual(day.style,expected.style,name+' day '+index)
  }
}

async function press(page,trigger) {
  const face=()=>trigger.evaluate(el=>{
    const style=getComputedStyle(el)
    return [
      style.backgroundColor,style.color,style.boxShadow,style.opacity,
      style.filter,style.translate,style.transform,style.outlineStyle,
    ]
  })
  await trigger.hover()
  const hover=await face()
  await page.mouse.down()
  const held=await face()
  await page.mouse.up()
  return {hover,held}
}

async function check(browser,width) {
  const route = 'docs/components/date-picker'
  const pages = await Promise.all([original+route+'/',reader+'#/jaspr/'+route].map(async url=>{
    if(width>375) return open(browser,url)
    const page = await browser.newPage({viewport:{width:1440,height:920},hasTouch:true,
      isMobile:true,colorScheme,reducedMotion:'reduce'})
    await page.goto(url,{waitUntil:'networkidle'})
    return page
  }))
  const errors=[]
  pages[1].on('pageerror',error=>errors.push(error.message))
  const click=el=>width===375 ? el.tap() : el.click()
  try {
    for(const theme of Object.keys(themes)) {
      const name = [theme,width,colorScheme].join(' ')
      const [source,result]=await Promise.all(pages.map(async(page,i)=>{
        page.setDefaultTimeout(6000)
        await resize(page,1440,920)
        await select(page,theme,!i)
        await resize(page,width,920)
        const demo=page.locator(i?'[aria-label=Article] .arcane-ui':'.kb-style-slot-active .arcane-demo-preview-scope').first()
        const trigger=demo.locator(i?'[data-date-trigger]':'[data-arcane-calendar-trigger]').first()
        const popup=demo.locator(i?'[data-date-popup]':'[data-arcane-calendar-anchor]').first()
        await trigger.evaluate(button=>button.scrollIntoView({block:'center'}))
        const feedback=width===375 ? await trigger.tap() : await press(page,trigger)
        await popup.waitFor()
        await resize(page,width,920)
        const geometry = await popup.evaluate(measure)
        if(i) {
          const [box,field]=await Promise.all([popup.boundingBox(),trigger.boundingBox()])
          const gap = theme==='win95'?2:theme.startsWith('neu')?16:8
          assert.ok(box.x>=0 && box.x+box.width<=width,name+' off screen')
          assert.ok(Math.abs(box.y-field.y-field.height-gap)<=1 ||
            Math.abs(field.y-box.y-box.height-gap)<=1,name+' vertical gap')
          assert.equal(await trigger.getAttribute('aria-controls'),await popup.getAttribute('id'),name)
          assert.equal(await popup.locator('[aria-pressed=true]').getAttribute('aria-label'),'Apr 24, 2026',name)
          await click(popup.getByRole('button',{name:'Next month'}))
          await popup.getByText('May 2026',{exact:true}).waitFor()
        }
        await page.keyboard.press('Escape')
        await popup.waitFor({state:'hidden'})
        if(i) {
          assert.ok(await trigger.evaluate(button=>button===document.activeElement),name+' Escape focus')
          await trigger.press('Space')
          await popup.waitFor()
          await click(popup.getByRole('button',{name:'Apr 25, 2026',exact:true}))
          await popup.waitFor({state:'hidden'})
          assert.match(await trigger.textContent(),/Apr 25, 2026/,name)
          assert.ok(await trigger.evaluate(button=>button===document.activeElement),name+' selection focus')
          if(width===375) {
            await resize(page,667,320)
            await trigger.evaluate(button=>button.scrollIntoView({block:'center'}))
          }
          await click(trigger)
          await popup.waitFor()
          if(width===375) {
            await resize(page,667,320)
            const box=await popup.boundingBox()
            assert.ok(box.y>=0 && box.y+box.height<=320,name+' landscape placement')
            assert.ok(await popup.evaluate(el=>el.scrollHeight>el.clientHeight),name+' scrollable')
          }
          await click(popup.getByRole('button',{name:'Apr 24, 2026',exact:true}))
          await popup.waitFor({state:'hidden'})
          await click(trigger)
          await popup.waitFor()
          await page.mouse.click(5,5)
          await popup.waitFor({state:'hidden'})
          assert.equal(await trigger.getAttribute('aria-expanded'),'false',name)
        }
        return {geometry,feedback}
      }))
      compare(result.geometry,source.geometry,theme,name)
      assert.deepEqual(result.feedback,source.feedback,name+' pointer feedback')
    }
    assert.deepEqual(errors,[])
  } finally {
    await Promise.all(pages.map(page=>page.close()))
  }
}

async function main(){
  const engine=process.argv.includes('--webkit')?webkit:chromium
  const browser=await engine.launch()
  try {
    await Promise.all([1440,375].map(width=>check(browser,width)))
    console.log(engine.name(),colorScheme,'Date picker geometry, styling and interactions passed all seven themes.')
  } finally {await browser.close()}
}
main().catch(error=>{console.error(error);process.exitCode=1})
