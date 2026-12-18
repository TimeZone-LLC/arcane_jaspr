// node grid_styles.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const {chromium} = require('playwright')
const {original, reader, colorScheme, themes, open, select, resize} = require('./style_pages.cjs')

function inspect(root) {
  const rect = node => [node.offsetWidth,node.offsetHeight]
  const table = root.querySelector('table')
  if (!table) return {size:rect(root)}
  const cells = Array.from(table.querySelectorAll('th,td'))
  return {
    size:rect(root),
    cells:cells.map(node => {
      const css = getComputedStyle(node)
      return {
        size:rect(node), label:node.innerText.trim(),
        font:css.fontFamily.split(',')[0].replaceAll('"',''), color:css.color,
        weight:css.fontWeight, fontSize:css.fontSize, padding:css.padding
      }
    })
  }
}

async function run() {
  const folder = process.env.ARCANE_GRID_CAPTURES
  if (folder) fs.mkdirSync(folder,{recursive:true})
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  const failures = []
  try {
    for (const id of ['table','data-table','avatar','calendar']) {
      const route = 'docs/components/'+id
      const [source,app] = await Promise.all([
        open(browser, original+route+'/'), open(browser, reader+'#/jaspr/'+route)
      ])
      const reference = source.locator('.kb-style-slot-active .arcane-demo-preview-scope .arcane-box > *').first()
      const sample = app.locator('[aria-label="Article"] .arcane-ui section').first()
      for (const theme of Object.keys(themes)) {
        await Promise.all([select(source,theme,true),select(app,theme,false)])
        const name = [id,theme,colorScheme].join('-')
        const [a,b] = await Promise.all([reference.evaluate(inspect),sample.evaluate(inspect)])
        console.log(name,a.size,b.size)
        if (folder) await Promise.all([reference,sample].map((node,index) =>
          node.screenshot({path:path.join(folder,name+(index?'-reader':'-original')+'.png')})))
        function compare(where,expected,actual) {
          for (const [key,value] of Object.entries(expected)) {
            const found = actual?.[key]
            const same = Array.isArray(value)
              ? value.every((v,i)=>Math.abs(v-found?.[i])<=1)
              : value===found
            if (!same) failures.push(name+' '+where+' '+key+' '+value+' vs '+found)
          }
        }
        compare('example',{size:a.size},b)
        if (a.cells) {
          assert.equal(b.cells?.length,a.cells.length,name)
          a.cells.forEach((cell,i)=>compare('cell '+i,cell,b.cells[i]))
        }
        if (id==='calendar') {
          const days = sample.locator('button[data-calendar][aria-pressed]')
          assert.equal(await days.count(),42,name)
          const selected = sample.locator('button[data-calendar][aria-pressed=true]')
          const start = await selected.getAttribute('aria-label')
          await days.nth(12).click()
          assert.notEqual(await selected.getAttribute('aria-label'),start,name)
          await sample.getByRole('button',{name:'Next month',exact:true}).click()
          await sample.getByText('May 2026',{exact:true}).waitFor()
          await sample.getByRole('button',{name:'Previous month',exact:true}).click()
          await sample.getByText('April 2026',{exact:true}).waitFor()
          await sample.getByRole('button',{name:start,exact:true}).click()
          for (const width of [375,320]) {
            await resize(app,width,790)
            await app.getByRole('button',{name:'Browse docs'}).waitFor()
            // Wait for the layout observer to fit all seven columns.
            await app.waitForFunction(() => {
              const grid = document.querySelector('[aria-label="Article"] .arcane-ui section')
              if (!grid || grid.scrollWidth > grid.clientWidth + 1) return false
              const bounds = grid.getBoundingClientRect()
              const dates = grid.querySelectorAll('button[data-calendar][aria-pressed]')
              return dates.length === 42 && [...dates].every(day => {
                const cell = day.getBoundingClientRect()
                return cell.left >= bounds.left - 1 && cell.right <= bounds.right + 1
              })
            })
            assert.equal(await selected.getAttribute('aria-label'),start,name+' at '+width)
            const minHeight = theme === 'ascii' ? 44 : theme === 'win95' ? 27.2 : 36
            const height = (await days.first().boundingBox()).height
            assert.ok(height >= minHeight - .1,name+' at '+width+' has '+height+'px days')
            if (theme === 'ascii') {
              const rails = await sample.getByText(/^┄+/).evaluateAll(nodes =>
                nodes.map(n => getComputedStyle(n).overflowX === 'hidden' &&
                  n.clientWidth > 0 && n.scrollWidth > n.clientWidth))
              assert.deepEqual(rails,[true,true],name+' clipped separators at '+width)
              if (width === 320) {
                const marker = await selected.evaluate(n =>
                  [n.children.length,getComputedStyle(n).textDecorationLine])
                assert.deepEqual(marker,[0,'underline'],name+' compact selection')
              } else {
                const [digits,left,right] = await selected.evaluate(n =>
                  [n,...n.children].map(el=>getComputedStyle(el).color))
                assert.ok(left && left===right && left!==digits,name+' selection brackets')
              }
            }
          }
          await resize(app,1440,920)
          compare('after resizing',{size:a.size},await sample.evaluate(inspect))
        }
      }
      await Promise.all([source.close(),app.close()])
    }
    assert.equal(failures.length,0,failures.join('\n'))
  } finally {
    await browser.close()
  }
}
run().catch(error=>{console.error(error);process.exitCode=1})
