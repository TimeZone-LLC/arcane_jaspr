// Run after jaspr build. Only serve the static output, on an ephemeral local port.
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const http = require('node:http')
const {chromium, webkit} = require('playwright')
const root = path.resolve(__dirname, '../web/build/jaspr')
const server = http.createServer((req, res) => {
  const name = req.url.split('?')[0].slice(1) || 'index.html'
  const file = path.resolve(root, name)
  if (!file.startsWith(root + path.sep) || !fs.existsSync(file) || !fs.statSync(file).isFile()) {
    return res.writeHead(404).end()
  }
  const types = {'.js':'text/javascript', '.woff2':'font/woff2', '.png':'image/png'}
  res.setHeader('Content-Type', types[path.extname(file)] || 'text/html')
  fs.createReadStream(file).pipe(res)
})

async function run() {
  const useWebKit = process.argv.includes('--webkit')
  const browser = useWebKit ? await webkit.launch() :
    await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  try {
    const page = await browser.newPage({viewport:{width:1280,height:820},colorScheme:'light'})
    const errors = []
    page.on('pageerror', error => errors.push(error.message))
    const role = (role, name) => page.getByRole(role, {name, exact:true})
    const click = (name) => role('button',name).click()
    const title = name => page.locator('h1').filter({hasText:name}).waitFor()
    const base = 'http://127.0.0.1:'+server.address().port+'/'
    await page.goto(base, {waitUntil:'networkidle'})
    await title('Introduction')
    await role('link','Lexicon').click()
    await title('Arcane Lexicon')
    await click('Installation')
    await title('Installation')
    assert.equal(page.url(),base+'#/lexicon/guide/basics/installation')
    await page.goBack()
    await title('Arcane Lexicon')
    const search = page.getByPlaceholder('Search docs')
    await search.fill('button')
    await role('link','Button').click()
    await title('Button')
    const reader = role('combobox','Reader theme')
    const preview = role('combobox','Preview theme')
    const accent = locator => locator.evaluate(el =>
      getComputedStyle(el).getPropertyValue('--accent').trim())
    const choose = async (picker, label) => {
      await picker.selectOption({label})
      await page.evaluate(() => new Promise(resolve =>
        requestAnimationFrame(() => requestAnimationFrame(resolve))))
    }
    const presets = ['ShadCN','Ascii','Minimalism','Neon','Neubrutalism',
      'NeuComic','Win95','Knowledge base']
    assert.equal(await reader.inputValue(), 'Arcane Docs')
    const accents = new Set()
    for (const theme of presets) {
      await choose(reader,theme)
      const color = await accent(reader)
      accents.add(color)
      assert.equal(await accent(role('button','Bookmark page')),color,theme)
    }
    assert.equal(accents.size,presets.length)
    await click('Bookmark page')
    await choose(preview,'Neon')
    assert.notEqual(await accent(reader),await accent(role('button','Remove bookmark')))
    await role('button','Remove bookmark').waitFor()
    await click('Save this article')
    await click('Dark mode')
    await role('button','Light mode').waitFor()
    await page.reload({waitUntil:'networkidle'})
    await title('Button')
    await role('button','Unsave this article').waitFor()
    await role('button','Light mode').waitFor()
    assert.equal(await reader.inputValue(),'Knowledge base')
    await click('Saved pages')
    await role('link','Button').waitFor()
    await click('Unsave this article')
    await page.getByText('Use the bookmark icon to save a page.').waitFor()
    await click('Saved pages')
    for (const width of [1440,1024,768,375,320]) {
      await page.setViewportSize({width,height:780})
      if (width<820) await role('button','Browse docs').waitFor()
      await page.evaluate(()=>new Promise(done=>requestAnimationFrame(()=>requestAnimationFrame(done))))
      const fits=await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+1)
      assert.ok(fits, 'page overflow at '+width)
    }
    await click('Browse docs')
    await choose(reader,'Arcane Docs')
    assert.equal(await reader.inputValue(),'Arcane Docs')
    await search.fill('rich markdown blocks')
    await role('link','Rich Markdown Blocks').click()
    await title('Rich Markdown Blocks')
    await page.getByRole('region',{name:'Article'}).getByRole('link',{name:'Installation',exact:true}).first().click()
    await title('Installation')
    await page.goBack()
    await title('Rich Markdown Blocks')
    assert.deepEqual(errors,[])
    console.log('Reader passed navigation, live themes, saved pages, reload, resizing and Lexicon links.')
  } finally {
    await browser.close()
  }
}

server.listen(0, '127.0.0.1', () => run()
  .catch(error => { console.error(error); process.exitCode=1 })
  .finally(()=>server.close()))
