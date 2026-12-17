// node component_styles.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const {chromium} = require('playwright')
const {select, open, themes, original, reader, colorScheme} = require('./style_pages.cjs')

async function exercise(id, sample, name) {
  if (id === 'pagination') {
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
    for (const id of ['pagination','breadcrumb','alert','accordion','collapsible','badge','kbd','input-group','input-otp']) {
      const route = 'docs/components/'+id
      const [source,app] = await Promise.all([
        open(browser,original+route+'/'),open(browser,reader+'#/jaspr/'+route)
      ])
      const reference = source.locator('.kb-style-slot-active .arcane-demo-preview-scope .arcane-box > *').first()
      const sample = app.locator('[aria-label=Article] .arcane-ui section').first()
      for (const theme of Object.keys(themes)) {
        await Promise.all([select(source,theme,true),select(app,theme,false)])
        const name = [id,theme,colorScheme].join('-')
        const pair = [reference,sample]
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
