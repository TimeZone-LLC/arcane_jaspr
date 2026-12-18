// node component_styles.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const {chromium} = require('playwright')
const {select, open, themes, original, reader, colorScheme} = require('./style_pages.cjs')

async function exercise(id, sample, name) {
  if (id === 'tabs') {
    const tabs = sample.getByRole('tab')
    assert.equal(await tabs.count(),2,name)
    for (const [from,to,key] of [[0,1,'ArrowRight'],[1,0,'ArrowLeft']]) {
      await tabs.nth(from).press(key)
      assert.equal(await tabs.nth(to).getAttribute('aria-selected'),'true',name)
      assert.equal(await sample.getByRole('tabpanel').textContent(),
        to ? 'Billing tab content' : 'Account tab content',name)
    }
  } else if (id === 'menubar' || id === 'navigation-menu') {
    const trigger = sample.locator('button[aria-expanded]').first()
    await trigger.press('Enter')
    assert.equal(await trigger.getAttribute('aria-expanded'),'true',name)
    await sample.page().keyboard.press('Escape')
    await sample.locator('button[aria-expanded=false]').first().waitFor()
    assert.equal(await trigger.getAttribute('aria-expanded'),'false',name)
  } else if (id === 'context-menu') {
    const trigger = sample.getByRole('button',{name:'Right-click me'})
    const width = await trigger.evaluate(el=>el.offsetWidth)
    assert.equal(width,await sample.evaluate(el=>el.offsetWidth),name+' trigger width')
    await trigger.click({button:'right'})
    await sample.locator('button[aria-expanded=true]').first().waitFor()
    await sample.page().keyboard.press('Escape')
    await sample.locator('button[aria-expanded=false]').first().waitFor()
  } else if (id === 'slider') {
    const range = sample.getByRole('slider')
    const value = Number(await range.inputValue())
    await range.press('ArrowRight')
    assert.ok(Number(await range.inputValue()) > value,name)
    await range.press('ArrowLeft')
  } else if (id === 'progress') {
    const bars = sample.getByRole('progressbar')
    assert.equal(await bars.count(),2,name)
    const before = await bars.first().getAttribute('aria-valuenow')
    await sample.getByRole('button').first().click()
    const after = await bars.first().getAttribute('aria-valuenow')
    assert.notEqual(after,before,name)
    assert.equal(await bars.last().getAttribute('aria-valuenow'),after,name)
  } else if (id === 'resizable') {
    const handle = sample.getByRole('separator')
    const before = Number(await handle.getAttribute('aria-valuenow'))
    await handle.press('ArrowRight')
    assert.equal(Number(await handle.getAttribute('aria-valuenow')),before + 5,name)
    await handle.press('ArrowLeft')
    assert.equal(Number(await handle.getAttribute('aria-valuenow')),before,name)
  } else if (id === 'skeleton') {
    const loading = sample.locator('[data-skeleton]')
    assert.equal(await loading.count(),6,name)
    if (name.startsWith('skeleton-ascii-')) {
      assert.match(await loading.first().textContent(),/^░░▒▒▓▓▒▒/,name)
    }
  } else if (id === 'chart') {
    const text = await sample.textContent()
    for (const label of ['Revenue','Jan','Feb','Mar','Apr','12','18','16','24'])
      assert.ok(text.includes(label),name+' '+label)
  } else if (id === 'pagination') {
    const current = sample.locator('[aria-current=page]')
    const initial = await current.getAttribute('aria-label')
    assert.equal(await sample.locator('[data-page-style]').count(),10,name)
    for (const action of ['Next page','Previous page']) {
      await sample.getByRole('button',{name:action,exact:true}).click()
      assert.equal(await current.getAttribute('aria-label') === initial, action === 'Previous page',name)
    }
  } else if (id === 'accordion' || id === 'collapsible') {
    const trigger = sample.locator('button[aria-expanded]').first()
    const initial = await trigger.getAttribute('aria-expanded')
    await trigger.click()
    assert.notEqual(await trigger.getAttribute('aria-expanded'),initial,name)
    await trigger.press('Enter')
    assert.equal(await trigger.getAttribute('aria-expanded'),initial,name)
  } else if (id === 'input-group') {
    const field = sample.locator('input')
    const button = sample.getByRole('button',{name:'Go',exact:true})
    assert.ok(await button.isDisabled(),name)
    await field.fill('button')
    assert.ok(await button.isEnabled(),name)
    await field.fill('')
  } else if (id === 'input-otp') {
    assert.equal(await sample.locator('input').count(),6,name)
  } else if (id === 'breadcrumb') {
    assert.equal(await sample.getByRole('link').count(),2,name)
    assert.equal(await sample.locator('[aria-current=page]').textContent(),'Button',name)
  }
}

async function run() {
  const folder = process.env.ARCANE_COMPONENT_CAPTURES
  if (folder) fs.mkdirSync(folder,{recursive:true})
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  const failures = []
  try {
    const examples = [
      'pagination','breadcrumb','alert','accordion','collapsible','badge','kbd','input-group','input-otp',
      'tabs','menubar','navigation-menu','slider','progress','chart','button-group','sidebar',
      'alert-dialog','context-menu','dropdown-menu','direction','item','separator','sonner',
      'spinner','skeleton','card','carousel','empty','combobox','date-picker','field','checkbox','radio-group',
      'aspect-ratio','avatar','button','calendar','command','data-table','dialog','drawer','hover-card',
      'input','popover','resizable','scroll-area','select','sheet','switch','table','textarea',
      'toggle-group','toggle','tooltip','typography'
    ]
    for (const id of examples) {
      const route = 'docs/components/'+id
      const [source,app] = await Promise.all([
        open(browser,original+route+'/'),open(browser,reader+'#/jaspr/'+route)
      ])
      const reference = source.locator('.kb-style-slot-active .arcane-demo-preview-scope .arcane-box > *').first()
      const sample = app.locator('[aria-label=Article] .arcane-ui section').first()
      for (const theme of Object.keys(themes)) {
        await Promise.all([select(source,theme,true),select(app,theme,false)])
        await Promise.all([source,app].map(page=>page.evaluate(async()=>{
          await document.fonts.ready
          await new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(resolve)))
        })))
        const name = [id,theme,colorScheme].join('-')
        const pair = [reference,sample]
        if (id === 'typography') {
          const [sourceType,readerType] = await Promise.all(pair.map(el=>el.evaluate(n=>
            Array.from(n.querySelectorAll('h3,p'),x=>{
              const s=getComputedStyle(x)
              return [x.textContent,s.fontFamily.split(',')[0].replaceAll('"',''),s.fontSize,s.fontWeight,s.lineHeight,s.letterSpacing]
            }))))
          assert.deepEqual(readerType,sourceType,name+' type')
        }
        const [expected,actual] = await Promise.all(pair.map(el=>el.evaluate(n=>[n.offsetWidth,n.offsetHeight])))
        console.log(name,expected,actual)
        if (expected.some((value,i)=>Math.abs(value-actual[i])>1)) failures.push(name+' '+expected+' vs '+actual)
        if (folder) await Promise.all(pair.map((el,i)=>el.screenshot({
          path:path.join(folder,name+(i?'-reader':'-original')+'.png')
        })))
        await exercise(id,sample,name)
      }
      await Promise.all([source.close(),app.close()])
    }
    assert.equal(failures.length,0,failures.join('\n'))
  } finally {
    await browser.close()
  }
}
run().catch(error=>{console.error(error);process.exitCode=1})
