// node lexicon_blocks.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open, select, original, reader, colorScheme} = require('./style_pages.cjs')

const styles = ['ascii', 'minimalism', 'shadcn', 'neon', 'neubrutalism']
const article = page => page.locator('[aria-label=Article]')
const readerUrl = route => reader + '#/lexicon/' + route

// Compare the computed ink and weight of the actual text. The original
// nests highlight.js spans, while the shared reader uses adjacent code runs.
function codeBlocks(source) {
  const blocks = source
    ? [...document.querySelectorAll('.kb-style-slot-active .prose pre code')]
    : [...new Set([...document.querySelectorAll('[aria-label=Article] code')]
        .filter(code => getComputedStyle(code).whiteSpace === 'pre-wrap')
        .map(code => code.parentElement))]
  return blocks.map(block => {
    const walker = document.createTreeWalker(block, NodeFilter.SHOW_TEXT)
    const paint = []
    while (walker.nextNode()) {
      const node = walker.currentNode
      const style = getComputedStyle(node.parentElement)
      const value = style.color + ' ' + style.fontWeight
      for (const char of node.data) {
        if (char.trim()) paint.push(value)
      }
    }
    return {text:block.textContent.trimEnd(), paint}
  })
}

async function compareCode(browser, route) {
  const pages = await Promise.all([
    open(browser, new URL('/arcane_lexicon/' + route + '/', original).href),
    open(browser, readerUrl(route))
  ])
  for (const theme of styles) {
    await Promise.all(pages.map((p, i) => select(p, theme, i === 0)))
    await pages[0].locator('.kb-style-slot-active .prose pre code.hljs').first().waitFor()
    const [expected, actual] = await Promise.all(pages.map((p, i) => p.evaluate(codeBlocks, i === 0)))
    const name = [route, theme, colorScheme].join('/')
    assert.ok(expected.length > 0, name)
    assert.equal(actual.length, expected.length, name + ' code blocks')
    for (const [i, block] of actual.entries()) {
      assert.equal(block.text, expected[i].text, name + ' source ' + i)
      const offset = block.paint.findIndex((ink, j) => ink !== expected[i].paint[j])
      assert.equal(offset, -1, name + ' block ' + i + ' ink at ' + offset +
        ' expected ' + expected[i].paint[offset] + ', got ' + block.paint[offset])
    }
  }
  await Promise.all(pages.map(p => p.close()))
}

async function checkRichBlocks(browser) {
  const page = await open(browser, readerUrl('features/rich-markdown'))
  page.setDefaultTimeout(5000)
  const root = article(page)
  const button = name => root.getByRole('button', {name, exact:true})
  const link = name => root.getByRole('link', {name, exact:true})
    .and(root.locator('a:not(nav a)'))
  const text = value => root.getByText(value, {exact:true})
  const first = root.getByRole('tab', {name:'First', exact:true})
  const second = root.getByRole('tab', {name:'Second', exact:true})
  const folder = button('content')
  const file = text('guide/basics/installation.md')
  const errors = []
  page.on('pageerror', e => errors.push(e.message))
  for (const theme of styles) {
    await page.setViewportSize({width:1440, height:820})
    await select(page, theme, false)
    await text('Define content structure').waitFor()
    for (const [name, href] of [
      ['Installation', '#/lexicon/guide/basics/installation'],
      ['Internal Link', '#/lexicon/reference/components'],
      ['Read the Guide', '#/lexicon/guide/basics/configuration'],
      ['GitHub', 'https://github.com/ArcaneArts/arcane_lexicon'],
    ]) assert.equal(await link(name).getAttribute('href'), href, theme + ' ' + name)
    assert.equal(await link('Static Tile').count(), 0)
    await text('Static Tile').waitFor()
    await text('QUERY').waitFor()
    assert.equal(await text('REQUIRED').count(), 2)
    await root.getByRole('img', {name:'server', exact:true}).waitFor()
    const colors = await root.evaluate(el => [...el.querySelectorAll('div')]
      .filter(n => n.style.width === '64px' && n.style.height === '61px')
      .map(n => getComputedStyle(n).backgroundColor))
    assert.deepEqual(colors, ['rgb(59, 130, 246)', 'rgb(34, 197, 94)',
      'rgb(245, 158, 11)', 'rgb(239, 68, 68)'], theme + ' swatches')
    const panel = button('Accordion item')
    assert.equal(await panel.getAttribute('aria-expanded'), 'false')
    await panel.click()
    await text('Grouped collapsible content.').waitFor()
    assert.equal(await button('Starts open').getAttribute('aria-expanded'), 'true')
    await panel.click()
    await text('Grouped collapsible content.').waitFor({state:'hidden'})
    await first.press('ArrowRight')
    await text('Second tab content').waitFor()
    assert.equal(await second.getAttribute('aria-selected'), 'true')
    await first.click()
    await text('First tab content').waitFor()
    await page.setViewportSize({width:320, height:800})
    await page.getByRole('button', {name:'Browse docs',exact:true}).waitFor()
    await file.waitFor()
    await folder.click()
    await file.waitFor({state:'hidden'})
    await folder.click()
    await file.waitFor()
    const overflow = await root.evaluate(n => Math.max(
      document.documentElement.scrollWidth - innerWidth, n.scrollWidth - n.clientWidth))
    assert.ok(overflow <= 1, theme + ' phone overflow ' + overflow)
  }
  await link('Internal Link').click()
  await page.waitForURL(readerUrl('reference/components'))
  await link('Authoring Guide').waitFor()
  assert.equal(await link('Authoring Guide').getAttribute('href'), '#/lexicon/guide/basics/configuration')
  assert.deepEqual(await root.locator('kbd').allTextContents(), ['⌘', 'K'])
  await text('/api/docs/search-index.json').waitFor()
  await page.goto(readerUrl('features/callouts'))
  await text('Java 21 Required').waitFor()
  await text('Tag Important').waitFor()
  await text('Important style variant.').waitFor()
  assert.deepEqual(errors, [])
  await page.close()
}

async function run() {
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  try {
    await checkRichBlocks(browser)
    await compareCode(browser, 'guide/basics/installation')
    await compareCode(browser, 'features/code-blocks')
    console.log('Lexicon ' + colorScheme + ' blocks and code passed across five styles')
  } finally {
    await browser.close()
  }
}
run().catch(error => { console.error(error); process.exitCode = 1 })
