const fs = require('node:fs')
const http = require('node:http')
const path = require('node:path')
const assert = require('node:assert/strict')
const root = path.resolve(__dirname, '../web/build/jaspr')
const html = fs.readFileSync(path.join(root, 'index.html'), 'utf8')
assert.match(html, /<title>Arcane UI showcase<\/title>/)
assert.match(html, /Work queue/)
assert.equal(html.match(/name="project"/g)?.length, 1)
const server = http.createServer((request, response) => {
  const name = request.url.split('?')[0].slice(1) || 'index.html'
  const file = path.resolve(root, name)
  if (!file.startsWith(root+path.sep) || !fs.existsSync(file) || !fs.statSync(file).isFile()) {
    response.writeHead(404).end()
    return
  }
  response.setHeader('Content-Type', file.endsWith('.js') ? 'text/javascript' : file.endsWith('.woff2') ? 'font/woff2' : 'text/html')
  fs.createReadStream(file).pipe(response)
})

async function checkDrawerSize(page) {
  const drawer = page.locator('#work-queue')
  await drawer.waitFor()
  const root = page.locator('html')
  const previous = await root.evaluate(el => el.style.fontSize)
  try {
    for (const size of [16, 24, 32]) {
      await root.evaluate((el, size) => { el.style.fontSize = size + 'px' }, size)
      const width = await drawer.evaluate(el => el.offsetWidth)
      assert.equal(width, Math.min(page.viewportSize().width, 25 * size))
    }
  } finally {
    await root.evaluate((el, value) => { el.style.fontSize = value }, previous)
  }
}

// A browser toggles the live input before sending change. Confirm that
// accepting a request updates the same focused control on the next render.
async function checkGalleryChoices(page) {
  for (const id of ['include-notes', 'notifications']) {
    const control = page.locator('#'+id)
    const initial = await control.isChecked()
    for (const expected of [!initial, initial]) {
      await control.press('Space')
      await page.waitForFunction(({id, expected}) =>
        document.getElementById(id)?.checked === expected, {id, expected})
      assert.ok(await control.evaluate(el => document.activeElement === el))
    }
  }
  const daily = page.getByRole('radio', {name:'Daily digest'})
  const immediate = page.getByRole('radio', {name:'Immediately'})
  await immediate.click()
  assert.ok(await immediate.isChecked())
  assert.ok(!await daily.isChecked())
  await daily.click()
  assert.ok(await daily.isChecked())
  assert.ok(!await immediate.isChecked())
}

module.exports={root,html,server,checkDrawerSize,checkGalleryChoices}
