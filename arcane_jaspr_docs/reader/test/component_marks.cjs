// node component_marks.cjs [original-root] [reader-root] [--dark]
// These details can differ even when component bounds and colors agree.
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open,select,resize,original,reader,colorScheme} = require('./style_pages.cjs')
const {difference} = require('./pixels.cjs')

async function checkEnlargedDigits(page,sample,name) {
  const zoom = await page.addStyleTag({content:'html{font-size:200%!important}'})
  try {
    await resize(page,320,860)
    const slots = await sample.locator('input').evaluateAll(inputs=>{
      const ctx = document.createElement('canvas').getContext('2d')
      return inputs.map(input=>{
        const s = getComputedStyle(input)
        ctx.font = s.fontWeight+' '+s.fontSize+' '+s.fontFamily
        const widest = Math.max(...Array.from('0123456789',d=>ctx.measureText(d).width))
        const box = input.getBoundingClientRect()
        return {top:box.top, size:parseFloat(s.fontSize), fits:input.clientWidth >= widest &&
          box.left >= 0 && box.right <= innerWidth}
      })
    })
    assert.equal(slots.length,6,name)
    assert.ok(slots.every(s=>s.size >= 32 && s.fits),name+' enlarged digits fit')
    assert.ok(slots.at(-1).top > slots[0].top + 32,name+' enlarged digits wrap')
  } finally {
    await zoom.evaluate(el=>el.remove())
  }
}

async function checkControlRows(id,pages,samples,choose) {
  function positions(root,selector) {
    const frame = root.getBoundingClientRect()
    return [...root.querySelectorAll(selector)].map(control=>{
      const b = control.getBoundingClientRect()
      return [b.x-frame.x,b.y-frame.y,b.width,b.height]
    })
  }
  const pagination = id === 'pagination'
  const themes = pagination ? ['ascii','neucomic','neubrutalism'] : ['neucomic','neubrutalism']
  for (const theme of themes) {
    await choose(theme)
    for (const width of [320,375,768,912]) {
      await Promise.all(pages.map(page=>resize(page,width,860)))
      const [expected,actual] = await Promise.all(samples.map(el=>
        el.evaluate(positions,pagination ? 'button' : 'input')))
      const name = [theme,colorScheme,width,id].join(' ')
      assert.equal(expected.length,pagination ? 10 : 6,name)
      assert.equal(actual.length,expected.length,name)
      if (pagination && width <= 375) assert.ok(expected.at(-1)[1] > expected[0][1],name+' wraps')
      if (!pagination) assert.ok(actual.every(box=>box[1]===actual[0][1]),name+' single row')
      actual.forEach((box,i)=>assert.ok(
        box.every((v,j)=>Math.abs(v-expected[i][j]) <= 1),
        name+' control '+i+' '+box+' vs '+expected[i]))
    }
    if (!pagination) await checkEnlargedDigits(pages[1],samples[1],theme+' '+colorScheme)
    await Promise.all(pages.map(page=>resize(page,1440,920)))
  }
}

async function main() {
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  try {
    for (const [id, themes] of [
      ['breadcrumb',['neucomic','neubrutalism']],
      ['empty',['win95']],
      ['select',['win95']],
      ['input-otp',['neucomic','neubrutalism']],
      ['pagination',['neon']],
      ['sidebar',['neon']],
    ]) {
      const path = 'docs/components/'+id
      const [source,app] = await Promise.all([
        open(browser,original+path+'/'), open(browser,reader+'#/jaspr/'+path),
      ])
      const samples = [
        source.locator('.kb-style-slot-active .arcane-demo-preview-scope .arcane-box > *').first(),
        app.locator('[aria-label=Article] .arcane-ui section').first(),
      ]
      const choose = theme => Promise.all([select(source,theme,true),select(app,theme,false)])
      if (id === 'pagination' || id === 'input-otp') await checkControlRows(id,[source,app],samples,choose)
      // Follow the same switch into Win95 as the complete component sweep.
      if (id === 'select') await choose('minimalism')
      for (const theme of themes) {
        await choose(theme)
        const name = [id,theme,colorScheme].join('-')
        if (id === 'select') {
          const values = await Promise.all([
            samples[0].locator('select').inputValue(),
            samples[1].getByRole('combobox').getAttribute('value'),
          ])
          assert.deepEqual(values,['pro','pro'],name)
        }
        const images = await Promise.all(samples.map(async el => {
          await el.evaluate(async () => {
            await document.fonts.ready
            await new Promise(done => requestAnimationFrame(() => requestAnimationFrame(done)))
          })
          return el.screenshot()
        }))
        const diff = await difference(app,images)
        if (id === 'sidebar') {
          // Chromium rounds some border pixels differently on repaint.
          // Compare the layout and paint properties at the Workspace label.
          const headers = await Promise.all(samples.map(sample=>sample.evaluate(root=>{
            const header = [...root.querySelectorAll('div')].find(el=>
              el.textContent === 'Workspace' && getComputedStyle(el).borderWidth === '1px')
            const bounds = header.getBoundingClientRect()
            const parent = root.getBoundingClientRect()
            const style = getComputedStyle(header)
            let panel = header
            while (getComputedStyle(panel).backgroundColor === 'rgba(0, 0, 0, 0)') panel = panel.parentElement
            return [bounds.x-parent.x,bounds.y-parent.y,bounds.width,bounds.height,
              style.border,style.borderRadius,getComputedStyle(panel).backgroundColor]
          })))
          assert.deepEqual(headers[1],headers[0],name)
          console.log(name,'header geometry and colors match, pixel difference',diff)
          continue
        }
        assert.equal(diff, null, name)
        if (id === 'pagination') {
          const current = samples[1].locator('[aria-current=page]')
          const selected = await current.innerText()
          assert.equal(await current.isDisabled(),true,name)
          assert.equal(await current.getAttribute('tabindex'),'-1',name)
          const buttons = samples[1].locator('button[data-page-style]')
          const index = await buttons.evaluateAll(els=>els.findIndex(el=>el.hasAttribute('aria-current')))
          await buttons.nth(index-1).focus()
          await app.keyboard.press('Tab')
          assert.ok(await buttons.nth(index+1).evaluate(el=>el.matches(':focus')),name+' forward tab')
          await app.keyboard.press('Shift+Tab')
          assert.ok(await buttons.nth(index-1).evaluate(el=>el.matches(':focus')),name+' reverse tab')
          await current.focus()
          await app.keyboard.press('Enter')
          await app.keyboard.press('Space')
          assert.equal(await current.innerText(),selected,name+' inert')
          await current.evaluate(el=>el.click())
          assert.equal(await current.innerText(),selected,name)
          await samples[1].getByRole('button',{name:'Next page'}).click()
          assert.notEqual(await current.innerText(),selected,name)
          assert.equal(await current.isDisabled(),true,name)
        }
        console.log(name,'matches pixel for pixel')
      }
      await Promise.all([source.close(),app.close()])
    }
  } finally {
    await browser.close()
  }
}

main().catch(error=>{console.error(error);process.exitCode=1})
