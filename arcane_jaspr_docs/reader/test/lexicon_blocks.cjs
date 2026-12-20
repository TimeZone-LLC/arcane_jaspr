// node lexicon_blocks.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open, select, resize, original, reader, colorScheme} = require('./style_pages.cjs')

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

// Use local distances so changes to earlier headings or prose cannot hide a
// regression in a live component. Skip the fenced source on the reference page.
function blockGeometry({source, reference}) {
  const root = document.querySelector(source ? '.kb-style-slot-active .prose' : '[aria-label=Article]')
  const text = label => [...root.querySelectorAll('*')].findLast(el =>
    !el.closest('pre,code,.reader-listing-frame') && el.textContent.trim() === label)
  const box = el => el.getBoundingClientRect()
  const start = text(reference ? 'Install dependency' : 'Define content structure')
  const last = text(reference ? 'Verify output' : 'Build and verify')
  const row = text(reference ? 'Can it start open?' : 'Starts open')
    .closest(source ? '.kb-accordion-summary' : 'button')
  // The second original wrapper includes a top divider in NeuBrutalism.
  const listings = [...root.querySelectorAll(source ? '.kb-code-group pre' : '.reader-listing-frame')]
    .filter(el => [...el.querySelectorAll('code')].map(code => code.textContent).join('').startsWith('jaspr '))
  const measures = {
    steps: box(last).top - box(start).top,
    summary: box(row).height,
    listings: box(listings[1]).top - box(listings[0]).top,
  }
  if (reference) {
    const key = root.querySelector('kbd')
    const path = [...root.querySelectorAll('code')].find(el =>
      !el.closest('pre,.reader-listing-frame') && el.textContent.endsWith('content/reference/components.md'))
    for (const [name,element] of Object.entries({key,path})) {
      measures[name+' width'] = box(element).width
      measures[name+' height'] = box(element).height
    }
    const headings = [...root.querySelectorAll('h2,h3,h4')]
    const top = label => box(headings.find(el => el.textContent.trim() === label)).top
    measures.columns = top('Steps + Step') - top('Columns + Column')
    measures.panel = top('Frame') - top('Panel')
    measures.frame = top('Update') - top('Frame')
    measures.badges = top('Banner') - top('Badge')
    measures.keys = top('FilePath') - top('Kbd')
    measures.file = top('Endpoint') - top('FilePath')
    const resources = source
      ? root.querySelectorAll('.kb-resource-content')
      : ['Authoring Guide', 'Sitemap Utility'].map(label => text(label).closest('a'))
    for (const [i, row] of resources.entries()) measures['resource '+i] = box(row).height
  }
  return measures
}

async function compareGeometry(browser, route) {
  const pages = await Promise.all([
    open(browser, new URL('/arcane_lexicon/' + route + '/', original).href),
    open(browser, readerUrl(route)),
  ])
  try {
    const reference = route === 'reference/components'
    const duration = /\d+ min read/
    const source = pages[0].locator('.kb-style-slot-active .kb-page-metadata-item').filter({hasText:duration})
    const expectedDuration = (await source.innerText()).match(duration)[0]
    assert.equal(await article(pages[1]).getByText(duration).innerText(), expectedDuration, route)
    for (const theme of styles) {
      await Promise.all(pages.map(async (page, i) => {
        await resize(page, 1440, 900)
        await select(page, theme, i === 0)
      }))
      if (!reference) {
        for (const label of [
          'Frame body supports standard markdown content.',
          'View wraps content in a labeled container for grouped output.',
          'First tab content',
        ]) {
          const [expected, actual] = await Promise.all(pages.map((page, i) =>
            page.locator(i === 0 ? '.kb-style-slot-active .prose' : '[aria-label=Article]')
              .getByText(label, {exact:true}).evaluate(el => getComputedStyle(el).color)))
          assert.equal(actual, expected, theme + ' ' + colorScheme + ' ' + label)
        }
      }
      for (const width of [1440, 375]) {
        const [expected, actual] = await Promise.all(pages.map(async (page, i) => {
          await resize(page, width, 900)
          return page.evaluate(blockGeometry, {source:i === 0, reference})
        }))
        for (const [part, value] of Object.entries(expected)) {
          assert.ok(Math.abs(actual[part] - value) <= 1,
            [route, theme, width, part, 'expected', value, 'got', actual[part]].join(' '))
        }
      }
    }
  } finally {
    await Promise.all(pages.map(p => p.close()))
  }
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
      .filter(n => n.style.width === '64px' && Math.abs(n.getBoundingClientRect().height - 61.3) < .1)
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
  await text('JAVA 21 REQUIRED').waitFor()
  await text('Tag Important').waitFor()
  await text('Important style variant.').waitFor()
  assert.deepEqual(errors, [])
  await page.close()
}

async function run() {
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  try {
    await checkRichBlocks(browser)
    await compareGeometry(browser, 'features/rich-markdown')
    await compareGeometry(browser, 'reference/components')
    await compareCode(browser, 'guide/basics/installation')
    await compareCode(browser, 'features/code-blocks')
    console.log('Lexicon ' + colorScheme + ' blocks and code passed across five styles')
  } finally {
    await browser.close()
  }
}
run().catch(error => { console.error(error); process.exitCode = 1 })
