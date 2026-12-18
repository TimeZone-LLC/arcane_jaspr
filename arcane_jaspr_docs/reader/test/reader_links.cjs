// node reader_links.cjs [reader-root] [--webkit]
const assert = require('node:assert/strict')
const {chromium, webkit} = require('playwright')
const {open, select} = require('./style_pages.cjs')
const base = process.argv.slice(2).find(arg => !arg.startsWith('--')) || 'http://127.0.0.1:19848/reader/'
const engine = process.argv.includes('--webkit') ? webkit : chromium

async function checkSavedIndex(page) {
  const nav = page.getByRole('region', {name:'Documentation navigation'})
  const button = name => nav.getByRole('button', {name, exact:true})
  const link = name => nav.getByRole('link', {name, exact:true})
  const save = button('Save this article')
  const unsave = button('Unsave this article')
  const saved = button('Saved pages')
  const home = link('Arcane Lexicon Home')
  const index = link('Arcane Lexicon')
  const search = page.getByPlaceholder('Search docs...')
  const docs = page.getByRole('navigation', {name:'Footer', exact:true})
    .getByRole('link', {name:'Docs', exact:true})

  // The preceding mobile check ends on a section of the animated Home page.
  await save.click()
  await unsave.waitFor()
  await docs.click()
  await page.waitForURL(base + '#/lexicon/docs')
  await save.click()
  await unsave.waitFor()
  await page.reload({waitUntil:'networkidle'})
  await unsave.waitFor()
  await saved.click()
  assert.equal(await home.getAttribute('href'), '#/lexicon')
  assert.equal(await index.getAttribute('href'), '#/lexicon/docs')
  await home.click()
  await page.waitForURL(base + '#/lexicon')
  await saved.click()
  await index.click()
  await page.waitForURL(base + '#/lexicon/docs')
  await unsave.click()
  await saved.click()
  await home.waitFor()
  assert.equal(await index.count(), 0)
  await home.click()
  await unsave.waitFor()

  // Search targets the Markdown page, even when only Home is saved.
  await search.fill('Arcane Lexicon')
  assert.equal(await index.getAttribute('href'), '#/lexicon/docs')
  await index.click()
  await page.waitForURL(base + '#/lexicon/docs')
  await save.waitFor()
  await link('Home').click()
  await page.waitForURL(base + '#/lexicon')
  await search.fill('Arcane Lexicon')
  await search.press('Enter')
  await page.waitForURL(base + '#/lexicon/docs')
  await save.waitFor()
}

async function check() {
  const browser = await engine.launch()
  try {
    const page = await open(browser, base + '#/jaspr/docs')
    page.setDefaultTimeout(5000)
    const errors = []
    page.on('pageerror', error => errors.push(error.message))
    const link = name => page.getByRole('link', {name, exact:true})
    const article = page.getByRole('region', {name:'Article'})
    const section = name => link('Link to section: ' + name)
    async function resizePhone(width) {
      await page.setViewportSize({width, height:740})
      await page.getByRole('button', {name:'Browse docs',exact:true}).waitFor()
      // The same menu button remains visible at both phone widths. Wait for
      // the responsive article to finish its resize before measuring overflow.
      await page.evaluate(async () => {
        await document.fonts.ready
        await new Promise(done => requestAnimationFrame(() => requestAnimationFrame(done)))
      })
    }
    const atHeading = async (title, path) => {
      await page.waitForURL(base + '#' + path)
      await page.waitForFunction(id => {
        const heading = document.getElementById(id)
        const top = document.querySelector('.reader-toolbar').offsetHeight
        return heading && Math.abs(heading.getBoundingClientRect().top - top) < 2
      }, path)
      assert.equal(await article.getByRole('heading', {name:title, exact:true}).getAttribute('id'), path)
    }
    const focusSkip = async () => {
      const skip = link('Skip to content')
      // WebKit on macOS can exclude links from its default Tab order.
      if (engine === chromium) await page.keyboard.press('Tab')
      else await skip.focus()
      assert.ok(await skip.evaluate(n => document.activeElement === n && n.getBoundingClientRect().top >= 0))
      await page.keyboard.press('Enter')
      assert.ok(await article.evaluate(n => document.activeElement === n))
    }
    await focusSkip()
    await select(page, 'ascii', false)
    const advanced = '/jaspr/docs#advanced-imports'
    await page.keyboard.press('Tab')
    await section('Advanced Imports').focus()
    assert.equal(await section('Advanced Imports').evaluate(n => getComputedStyle(n).opacity), '1')
    await page.keyboard.press('Enter')
    await atHeading('Advanced Imports', advanced)
    await page.getByRole('region', {name:'Page contents'})
      .getByRole('button', {name:'Advanced Imports',exact:true}).getByText('→', {exact:true}).waitFor()
    await page.getByRole('region', {name:'Documentation navigation'})
      .getByRole('link', {name:'Installation',exact:true}).click()
    await page.waitForFunction(() => location.hash.includes('installation') && scrollY === 0)
    await page.goBack()
    await atHeading('Advanced Imports', advanced)
    for (const route of ['/lexicon/docs', '/lexicon']) {
      await page.goto(base + '#' + route)
      const start = section('Quick Start')
      await start.waitFor()
      const hash = route + '#quick-start'
      await page.waitForFunction(hash => document.getElementById(hash) !== null, hash)
      assert.equal(await start.getAttribute('href'), '#' + hash)
      await start.click()
      await atHeading('Quick Start', hash)
      assert.equal(await article.locator('.reader-permalink').count(), 3)
      for (const width of [375, 320]) {
        await resizePhone(width)
        assert.equal(await article.evaluate(n => n.scrollWidth - n.clientWidth), 0, route + ' at ' + width)
      }
      await page.setViewportSize({width:1440,height:920})
      await page.getByRole('button', {name:'Reader theme',exact:true}).waitFor()
    }
    await checkSavedIndex(page)
    await page.goto(base + '#/lexicon/reference/components')
    const path = '/lexicon/reference/components#layout-blocks'
    const layout = section('Layout Blocks')
    await layout.waitFor()
    await select(page, 'minimalism', false)
    assert.equal(await layout.getAttribute('href'), '#' + path)
    await layout.click()
    await atHeading('Layout Blocks', path)
    await page.reload({waitUntil:'networkidle'})
    await atHeading('Layout Blocks', path)
    await resizePhone(375)
    assert.equal(await layout.count(), 1)
    assert.equal(await article.evaluate(n => n.scrollWidth - n.clientWidth), 0)
    assert.deepEqual(errors, [])
    console.log(engine.name(), 'skip link, keyboard and mouse permalinks, history, deep links, mobile layout, bookmarks and search passed')
  } finally {
    await browser.close()
  }
}
check().catch(error=>{console.error(error);process.exitCode=1})
