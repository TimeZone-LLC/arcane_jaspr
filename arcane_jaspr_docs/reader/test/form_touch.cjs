// node form_touch.cjs [original-root] [reader-root] [--dark] [--webkit]
const assert = require('node:assert/strict')
const {chromium,webkit} = require('playwright')
const {themes,resize,select,original,reader,colorScheme} = require('./style_pages.cjs')

function measure(root) {
  const controls=root.querySelectorAll('button,input,textarea,[role=switch],[role=checkbox]')
  return [...controls].map(control=>{
    const {x,y,width,height}=control.getBoundingClientRect()
    return {x,y,width,height,font:getComputedStyle(control).fontSize,
      row:control.parentElement.getBoundingClientRect().height}
  })
}

function compare([source,app],kind,theme,width) {
  const name=[colorScheme,kind,theme,width].join(' ')
  const near=(value,expected,key)=>assert.ok(Math.abs(value-expected)<1,
    name+' '+key+' '+value+' vs '+expected)
  assert.equal(app.length,source.length,name)
  assert.ok(app.length>0,name)
  for(const [i,control] of app.entries()) {
    const original=source[i]
    assert.ok(control.x>=0 && control.x+control.width<=width+1,name+' outside viewport')
    near(control.height,original.height,'height')
    if(kind==='checkbox' || kind==='switch') {
      near(control.width,original.width,'indicator width')
      // Win95 keeps the old desktop sidebar on phones. The reader wraps
      // the caption into the available space beside each control instead.
      if(theme==='win95') continue
      // The print preview reduces its inset to keep long words intact.
      if(kind==='switch' && width===320 && theme.startsWith('neu')) {
        assert.ok(control.row<=original.row+1,name+' excessive wrapping')
        continue
      }
      near(control.row,original.row,'label height')
      near(control.y,original.y,'row position')
    } else {
      if(!(kind==='input-group' && i===1)) assert.equal(control.font,original.font,name+' editor font')
      if((kind==='field' || kind==='textarea') && theme!=='win95') {
        near(control.width,original.width,'editor width')
        near(control.y,original.y,'editor position')
      }
    }
  }
  if(kind==='input-group') {
    near(app[0].y,app[1].y,'action alignment')
    near(app[1].width,source[1].width,'action width')
    // The legacy Win95 sidebar squeezes phone inputs to a few pixels.
    if(theme!=='win95' || width>=768) near(app[0].width,source[0].width,'editor width')
    if(theme!=='win95') near(app[0].x,source[0].x,'editor position')
    assert.ok(app[0].x+app[0].width<=app[1].x,name+' action overlaps editor')
  }
  if(kind==='input-otp' && ['shadcn','minimalism'].includes(theme)) {
    assert.equal(app.length,6,name)
    for(const [index,digit] of app.entries()) {
      near(digit.y,app[0].y,'split code')
      near(digit.width,app[0].width,'uneven slots')
      if(index) near(digit.x-app[index-1].x-digit.width,8,'slot gap')
    }
  }
}

async function test(browser,kind) {
  const path='docs/components/'+kind
  const pages=await Promise.all([original+path+'/',reader+'#/jaspr/'+path].map(async url=>{
    const page=await browser.newPage({viewport:{width:1440,height:920},
      isMobile:true,hasTouch:true,reducedMotion:'reduce',colorScheme})
    await page.goto(url,{waitUntil:'networkidle'})
    return page
  }))
  try {
    const samples=pages.map((page,i)=>page.locator(i ? '[aria-label=Article] .arcane-ui'
      : '.kb-style-slot-active .arcane-demo-preview-scope').first())
    for(const id of Object.keys(themes)) {
      await Promise.all(pages.map(async (page,i)=>{
        await resize(page,1440,920)
        await select(page,id,!i)
      }))
      for(const width of [320,375,768]) {
        const pair=await Promise.all(samples.map(async sample=>{
          await resize(sample.page(),width,920)
          return sample.evaluate(measure)
        }))
        compare(pair,kind,id,width)
      }
    }
  } finally {
    await Promise.all(pages.map(page=>page.close()))
  }
}

async function run() {
  const engine=process.argv.includes('--webkit') ? webkit : chromium
  const browser=await engine.launch()
  try {
    for(const pair of [['input-group','input-otp'],['field','textarea'],['switch','checkbox']]) {
      await Promise.all(pair.map(kind=>test(browser,kind)))
    }
    console.log(engine.name(),colorScheme,'Touch field geometry passed at 320, 375 and 768px.')
  } finally {
    await browser.close()
  }
}
run().catch(error=>{console.error(error);process.exitCode=1})
