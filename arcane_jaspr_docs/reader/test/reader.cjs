// Run after jaspr build. Only serve the static output, on an ephemeral local port.
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const http = require('node:http')
const {chromium, webkit} = require('playwright')
// Pass --screenshots to save desktop theme captures to web/build/reader-themes.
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

// Run inside the page. Composite translucent card fills over the actual
// ancestor surfaces before measuring each rendered label's WCAG contrast.
function inspectTheme(theme) {
  const failures = []
  const style = el => getComputedStyle(el)
  const rgba = value => {
    const [r,g,b,a = 1] = value.match(/[\d.]+/g).map(Number)
    return [r,g,b,a]
  }
  const over = ([r,g,b,a], base) =>
    [r,g,b].map((v,i) => v*a + base[i]*(1-a))
  const fills = new Map()
  function background(el) {
    if (!el) return [255,255,255]
    if (!fills.has(el)) {
      fills.set(el,over(rgba(style(el).backgroundColor),background(el.parentElement)))
    }
    return fills.get(el)
  }
  function light(rgb) {
    const [r,g,b] = rgb.map(channel => channel / 255)
      .map(c => c <= 0.04045 ? c/12.92 : ((c+0.055)/1.055)**2.4)
    return 0.2126*r + 0.7152*g + 0.0722*b
  }
  const hex = rgb => '#' + rgb.map(c => Math.round(c).toString(16).padStart(2,'0')).join('')
  const picker = document.querySelector('[aria-label="Reader theme"]')
  const token = name => style(picker).getPropertyValue(name).trim().slice(0,7).toLowerCase()
  const accent = token('--accent')
  const surface = token('--surface')

  function inspectText(container, name, expectedFill) {
    const nodes = document.createTreeWalker(container,NodeFilter.SHOW_TEXT)
    let labels = 0
    while (nodes.nextNode()) {
      const el = nodes.currentNode.parentElement
      const text = nodes.currentNode.data.trim()
      if (!text || el.closest('[aria-hidden="true"]') || !el.getClientRects().length) continue
      labels++
      const bg = background(el)
      const fg = over(rgba(style(el).color),bg)
      const [lo,hi] = [light(fg),light(bg)].sort((a,b) => a-b)
      const ratio = (hi+0.05)/(lo+0.05)
      const label = name+' "'+text.slice(0,35)+'"'
      if (ratio < 4.5) {
        failures.push(label+' contrast '+ratio.toFixed(2)+' ('+hex(fg)+' on '+hex(bg)+')')
      }
      if (expectedFill && hex(bg) !== expectedFill) {
        failures.push(label+' background '+hex(bg)+' expected '+expectedFill)
      }
    }
    if (!labels) failures.push(name+' has no visible text')
  }

  const sidebar = document.querySelector('[aria-label="Documentation navigation"]')
  const tabs = document.querySelectorAll('a[aria-label="Jaspr"],a[aria-label="Lexicon"]')
  if (tabs.length !== 2 || !sidebar.querySelector('a[aria-label="Introduction"]')) {
    failures.push('Missing desktop header or active sidebar entry')
  }
  for (const item of [...tabs,...sidebar.querySelectorAll('a,button')]) {
    const name = item.getAttribute('aria-label')
    const selected = name === 'Jaspr' || name === 'Introduction'
    if (style(item).boxShadow !== 'none' || style(item).textShadow !== 'none') {
      failures.push(name+' has a shadow')
    }
    inspectText(item,name,selected ? accent : hex(background(item.parentElement)))
  }
  const heading = document.querySelector('h1')
  const panel = theme === 'Win95' ? accent : surface
  inspectText(heading.parentElement,'Hero',panel)
  const code = document.querySelector('code')
  inspectText(code,'Code',surface)
  const copy = document.querySelector('[aria-label="Copy code"]')
  inspectText(copy.parentElement,'Code toolbar',panel)
  return failures
}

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
    await title('Introduction')
    const failures = []
    for (const mode of ['light','dark']) {
      if (mode === 'dark') {
        await click('Dark mode')
        await role('button','Light mode').waitFor()
      }
      await page.mouse.move(0,0)
      for (const theme of presets) {
        await choose(reader,theme)
        const issues = await page.evaluate(inspectTheme,theme)
        failures.push(...issues.map(issue => theme+' '+mode+' '+issue))
        if (process.argv.includes('--screenshots')) {
          const file = theme.toLowerCase().replaceAll(' ','-')+'-'+mode+'.png'
          await page.screenshot({path:path.join(root,'../reader-themes',file)})
        }
      }
    }
    assert.deepEqual(failures,[], 'Desktop theme regressions\n'+failures.join('\n'))
    await click('Light mode')
    await choose(reader,'Arcane Docs')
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
    console.log('Reader passed desktop contrast, navigation, live themes, saved pages, reload, resizing and Lexicon links.')
  } finally {
    await browser.close()
  }
}

server.listen(0, '127.0.0.1', () => run()
  .catch(error => { console.error(error); process.exitCode=1 })
  .finally(()=>server.close()))
