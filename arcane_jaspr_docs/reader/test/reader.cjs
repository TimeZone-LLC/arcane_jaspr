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
  const types = {'.js':'text/javascript','.css':'text/css','.ttf':'font/ttf', '.woff2':'font/woff2', '.png':'image/png'}
  res.setHeader('Content-Type', types[path.extname(file)] || 'text/html')
  fs.createReadStream(file).pipe(res)
})

// Hash navigation can replace the preview after it first becomes visible.
// Resolve the locator again after fonts and the layout observer have settled.
async function measureRect(locator) {
  await locator.waitFor({state:'visible'})
  await locator.page().evaluate(async () => {
    await document.fonts.ready
    await new Promise(done=>requestAnimationFrame(()=>requestAnimationFrame(done)))
  })
  return locator.evaluate(element => {
    const {x,y,width,height} = element.getBoundingClientRect()
    return {x,y,width,height}
  })
}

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
  function inspectText(container, name, expectedFill) {
    const nodes = document.createTreeWalker(container,NodeFilter.SHOW_TEXT)
    let labels = 0
    while (nodes.nextNode()) {
      const el = nodes.currentNode.parentElement
      const text = nodes.currentNode.data.trim()
      // The link supplies its accessible name. Its visible text still
      // needs a contrast and layout check even when hidden from speech.
      if (!text || !el.getClientRects().length) continue
      if (el.closest('[aria-hidden="true"]') && text !== container.getAttribute('aria-label')) continue
      if (container.closest('[aria-label="Documentation navigation"]')) {
        const range = document.createRange()
        range.selectNodeContents(nodes.currentNode)
        if (range.getClientRects().length > 1) failures.push(name+' wraps in the desktop sidebar')
      }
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
  const heading = document.querySelector('h1')
  const box = heading.getBoundingClientRect()
  const article = document.querySelector('[aria-label="Article"]')
  const bounds = article.getBoundingClientRect()
  if (box.right > bounds.right + 1 || box.left < bounds.left) failures.push('heading outside article')
  // At 1280px the printed themes hide their outline. Center the 760px
  // article within the space remaining to the right of the sidebar.
  const printed = theme === 'NeuComic' || theme === 'NeuBrutalism'
  const left = printed ? bounds.left + (bounds.width - 760) / 2 :
    theme === 'Windows 95' ? 267 : theme === 'Ascii' ? 308 : 331
  if (printed && document.querySelector('.reader-outline')) failures.push('empty outline column')
  if (Math.abs(box.left-left) > 4) failures.push('expected heading at '+left+', found '+box.left)
  for (const label of ['Overview','Installation','Quick Start']) {
    inspectText(sidebar.querySelector('a[aria-label="'+label+'"]'),label)
  }
  inspectText(heading,'Title')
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
    const reader = role('button','Reader theme')
    const preview = role('combobox','Preview theme')
    const {themes,chooseOption} = require('./style_pages.cjs')
    const {checkToolbar} = require('./toolbar_spacing.cjs')
    const logo = page.locator('.reader-toolbar a[aria-label="ArcaneJaspr"]')
    const choose = async theme => {
      await reader.click()
      const menu = role('menu','Stylesheets')
      await menu.getByRole('menuitemradio',{name:theme,exact:true}).click()
      await menu.waitFor({state:'hidden'})
      assert.ok((await reader.innerText()).includes(theme))
      await page.mouse.move(0,0)
      await page.evaluate(()=>document.fonts.ready)
      await page.waitForTimeout(180)
    }
    assert.match(await reader.innerText(), /Ascii/)
    await title('Introduction')
    await page.setViewportSize({width:375,height:800})
    await role('button','Browse docs').waitFor()
    await page.evaluate(()=>document.fonts.ready)
    const code = page.locator('code').filter({hasText:'package:arcane_jaspr/arcane_jaspr.dart'}).first()
    await code.waitFor()
    const importLine = await code.evaluate(node => {
      const line = node.parentElement
      let pane = line
      while (pane && getComputedStyle(pane).overflowX !== 'auto') pane = pane.parentElement
      return {
        height:line.getBoundingClientRect().height,
        lineHeight:parseFloat(getComputedStyle(line).lineHeight),
        scrollable:pane && pane.scrollWidth > pane.clientWidth,
        fits:document.documentElement.scrollWidth <= innerWidth + 1
      }
    })
    assert.ok(importLine.height <= importLine.lineHeight + 1 && importLine.scrollable && importLine.fits,
      'The import should scroll on one line within the phone viewport')
    await page.setViewportSize({width:1280,height:820})
    await reader.waitFor()
    const failures = []
    for (const mode of ['light','dark']) {
      if (mode === 'dark') await click('Dark mode')
      for (const [id,theme] of Object.entries(themes)) {
        await choose(theme)
        await checkToolbar(logo,'jaspr',id,1280,mode)
        const issues = await page.evaluate(inspectTheme,theme)
        failures.push(...issues.map(issue => theme+' '+mode+' '+issue))
        if (process.argv.includes('--screenshots')) {
          const file = theme.toLowerCase().replaceAll(' ','-')+'-'+mode+'.png'
          await page.screenshot({path:path.join(root,'../reader-themes',file)})
        }
      }
    }
    assert.deepEqual(failures,[])
    await click('Light mode')
    await choose('Ascii')
    await click('Palette')
    const palettes = role('menu','Palettes').getByRole('menuitemradio')
    assert.equal(await palettes.count(),6)
    await palettes.last().click()
    await role('button','Arcane Lexicon').click()
    const article = role('region','Article')
    await article.getByText('Arcane Lexicon',{exact:true}).first().waitFor()
    await click('Basics')
    const nav = role('region','Documentation navigation')
    await nav.getByRole('link',{name:'Installation',exact:true}).click()
    await title('Installation')
    assert.equal(page.url(),base+'#/lexicon/guide/basics/installation')
    await page.goBack()
    await article.getByText('Arcane Lexicon',{exact:true}).first().waitFor()
    const search = page.getByPlaceholder('Search docs...')
    await search.fill('button')
    await nav.getByRole('link',{name:'Button',exact:true}).click()
    await title('Button')
    const action = role('button','Clicked 0')
    await action.hover()
    const ornament = () => action.evaluate(el => getComputedStyle(el,'::after').content)
    assert.match(await ornament(), /»/)
    await page.mouse.down()
    await page.waitForTimeout(750)
    assert.match(await ornament(), /✓/)
    assert.equal(await page.locator('[role=tooltip]:visible').count(),0)
    await page.mouse.up()
    await role('button','Clicked 1').waitFor()
    await click('Secondary')
    await article.getByText('Secondary selected.',{exact:true}).waitFor()
    await click('Outline')
    await article.getByText('Outline selected.',{exact:true}).waitFor()
    await click('View code')
    await chooseOption(preview,'Neon')
    await role('button','Clicked 1').waitFor()
    await nav.getByRole('button',{name:'Save this article'}).click()
    await click('Dark mode')
    await role('button','Light mode').waitFor()
    await page.reload({waitUntil:'networkidle'})
    await title('Button')
    await nav.getByRole('button',{name:'Unsave this article'}).waitFor()
    await role('button','Light mode').waitFor()
    await click('Saved pages')
    await nav.getByRole('link',{name:'Button',exact:true}).waitFor()
    await nav.getByRole('button',{name:'Unsave this article'}).click()
    await nav.getByText('No pages found').waitFor()
    await click('All pages')
    for (const width of [1440,1024,768,375,320]) {
      await page.setViewportSize({width,height:780})
      if (width<992) await role('button','Browse docs').waitFor()
      await page.evaluate(()=>new Promise(done=>requestAnimationFrame(()=>requestAnimationFrame(done))))
      assert.ok(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+1), 'page overflow at '+width)
    }
    await click('Browse docs')
    await choose('Ascii')
    // The compact drawer uses the same single Home entry as the desktop rail.
    const home = nav.getByRole('link',{name:'Home',exact:true})
    await home.click()
    assert.equal(page.url(),base+'#/jaspr')
    await click('Browse docs')
    await search.fill('minimalism')
    await nav.getByRole('link',{name:'Minimalism',exact:true}).click()
    await role('button','Use paper').waitFor()
    await click('Use paper')
    await role('button','Use ink').waitFor()
    await click('Light mode')
    await role('button','Use ink').waitFor()
    await click('Dark mode')
    await role('button','Use paper').waitFor()
    await click('Browse docs')
    await search.fill('rich markdown blocks')
    await nav.getByRole('link',{name:'Rich Markdown Blocks'}).click()
    await title('Rich Markdown Blocks')
    await article.getByRole('link',{name:'Installation',exact:true}).first().click()
    await title('Installation')
    await page.goBack()
    await title('Rich Markdown Blocks')
    // A centered query container can shrink to zero even without page overflow.
    for (const width of [320,1440]) {
      await page.setViewportSize({width,height:820})
      await role('button',width < 992 ? 'Browse docs' : 'Reader theme').waitFor()
      for (const id of ['data-table','aspect-ratio','skeleton','slider','tabs']) {
        await page.goto(base+'#/jaspr/docs/components/'+id)
        const sample = article.locator('.arcane-ui section').first()
        const box = await measureRect(sample)
        const minimum = width === 320 ? 200 : id === 'data-table' ? 290 : 900
        assert.ok(box.width >= minimum && box.x >= 0 && box.x+box.width <= width+1,
          id+' preview at '+width+' '+JSON.stringify(box))
        if (id === 'data-table') {
          const rows = sample.locator('tbody tr')
          assert.equal(await rows.count(),3)
          const value = rows.last().getByText('Viewer',{exact:true})
          await value.scrollIntoViewIfNeeded()
          // Bounding boxes alone cannot detect a decorative layer over the table.
          await value.click({trial:true})
        }
      }
    }
    await page.goto(base+'#/jaspr/docs/components/avatar')
    const avatars = article.locator('.arcane-ui section').first()
    await avatars.getByText('AB',{exact:true}).waitFor()
    const group = await measureRect(avatars)
    assert.ok(Math.abs(group.width-120) <= 1 && Math.abs(group.height-40) <= 1,
      'Ascii initials need three separate 40px faces '+JSON.stringify(group))
    await page.goto(base+'#/jaspr/docs/components/toggle')
    const toggle = article.locator('button[data-toggle=ascii]')
    const face = await measureRect(toggle)
    assert.ok(Math.abs(face.width-39) <= 1 && Math.abs(face.height-26) <= 1,
      'Ascii toggle should fit the Bold label '+JSON.stringify(face))
    assert.equal(await toggle.getAttribute('aria-pressed'),'true')
    await toggle.click()
    assert.equal(await toggle.getAttribute('aria-pressed'),'false')
    await toggle.press('Space')
    assert.equal(await toggle.getAttribute('aria-pressed'),'true')
    await page.goto(base+'#/jaspr/docs/components/toggle-group')
    const items = article.locator('button[data-grouped]')
    await items.last().click()
    assert.deepEqual(await items.evaluateAll(nodes => nodes.map(n=>n.getAttribute('aria-pressed'))),
      ['false','false','true'])
    await page.goto(base+'#/jaspr/docs/components/field')
    const email = page.locator('#demo-field-email')
    await email.waitFor()
    for (const width of [320,1280]) {
      await page.setViewportSize({width,height:820})
      await role('button',width < 992 ? 'Browse docs' : 'Reader theme').waitFor()
      const rect = await measureRect(email)
      assert.ok(rect.width > 90 && rect.x >= 0 && rect.x + rect.width <= width + 1, 'email field at '+width)
    }
    await email.fill('invalid')
    await article.getByText('Enter an address with an @.',{exact:true}).waitFor()
    await email.fill('reader@example.org')
    await article.getByText('Enter an address with an @.',{exact:true}).waitFor({state:'hidden'})
    // At a 1280px viewport the two sidebars leave 587px for the article.
    // Exercise the two-column layout above its 608px container breakpoint.
    await page.setViewportSize({width:1440,height:920})
    await page.goto(base+'#/lexicon/features/ascii-motion')
    await title('Minimalism Motion')
    await choose('Minimalism')
    const replay = article.getByRole('button',{name:'Replay entrance',exact:true})
    await replay.click()
    const orbit = article.locator('.au-orbit')
    const specimen = article.getByText('Space for the words.',{exact:true})
    const bounds = await measureRect(orbit)
    assert.ok(bounds.width >= 250 && Math.abs(bounds.height - bounds.width) <= 1,
      'The centered Minimalism orbit should fill its square')
    const heading = await measureRect(specimen)
    assert.ok(heading.x + heading.width <= bounds.x, 'Wide Lexicon specimens use two columns')
    await orbit.scrollIntoViewIfNeeded()
    await page.mouse.move(0,0)
    const track = orbit.locator('.au-track').first()
    await page.waitForFunction(() => document.querySelector('.au-track')?.getAnimations()[0]?.currentTime > 0)
    const animation = await track.evaluateHandle(n => n.getAnimations()[0])
    await article.getByRole('button',{name:'Pause motion',exact:true}).click()
    assert.ok(await replay.isDisabled())
    const resume = article.getByRole('button',{name:'Resume motion',exact:true})
    assert.equal(await resume.getAttribute('aria-pressed'),'true')
    const frozen = await animation.evaluate(async a => {
      await a.ready
      return a.currentTime
    })
    assert.ok(frozen > 0, 'Pause retains the current orbit position')
    assert.ok(await track.evaluate(async (n,a) => {
      await new Promise(done => requestAnimationFrame(() => requestAnimationFrame(done)))
      return n.getAnimations()[0] === a && a.playState === 'paused'
    },animation))
    assert.equal(await animation.evaluate(a => a.currentTime), frozen)
    await resume.click()
    assert.ok(await replay.isEnabled())
    await orbit.scrollIntoViewIfNeeded()
    await page.waitForFunction(({a,frozen}) => a.currentTime > frozen, {a:animation,frozen})
    await animation.dispose()
    await page.setViewportSize({width:320,height:820})
    await role('button','Browse docs').waitFor()
    const phone = await measureRect(orbit)
    const compact = await measureRect(specimen)
    assert.ok(compact.y + compact.height <= phone.y, 'Phone Lexicon specimens stack')
    assert.ok(phone.width >= 250 && phone.x >= 0 && phone.x + phone.width <= 321)
    assert.deepEqual(errors,[])
    if (!useWebKit) await require('./ascii_rules.cjs').checkRules(browser,base)
    console.log('Reader passed desktop contrast, navigation, live themes, saved pages, reload, resizing and Lexicon links.')
  } finally {
    await browser.close()
  }
}

server.listen(0, '127.0.0.1', () => run()
  .catch(error => { console.error(error); process.exitCode=1 })
  .finally(()=>server.close()))
