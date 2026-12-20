// node code_geometry.cjs [original-root] [reader-root] [--dark] [--scrollbars]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open, select, original, reader, themes, colorScheme} = require('./style_pages.cjs')

// The first Dart import and the installation YAML exercise a single line,
// a multiline sample, and long paths that need horizontal scrolling on phones.
async function measure({source, theme}) {
  await new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve)))
  await document.fonts.ready
  const root = document.querySelector(source ? '.kb-style-slot-active .prose' : '[aria-label=Article]')
  const code = source ? root.querySelector('pre code.hljs') :
    [...root.querySelectorAll('code')].find(node => getComputedStyle(node).whiteSpace === 'pre-wrap')
  const text = source ? code : code.parentElement
  const copy = root.querySelector('button[aria-label="Copy code"]')
  const button = copy.getBoundingClientRect()
  let scroll = text.parentElement
  while (!['auto','scroll'].includes(getComputedStyle(scroll).overflowX)) scroll = scroll.parentElement

  // The illustrated styles put the border on the wrapper instead of the pre.
  let panel = scroll
  if (source) {
    if (theme === 'neubrutalism' || theme === 'neucomic') panel = scroll.closest('.code-block-wrapper')
  } else {
    while (panel.tagName !== 'SECTION' && !panel.clientLeft) panel = panel.parentElement
  }
  const frame = panel.getBoundingClientRect()
  // On narrow Win95 pages the original pre can overflow its wrapper.
  // The wrapper is the actual positioning context for its Copy button.
  const copyFrame = source && theme==='win95'
    ? scroll.closest('.code-block-wrapper').getBoundingClientRect() : frame
  const viewport = scroll.getBoundingClientRect()
  const right = viewport.left + scroll.clientLeft + scroll.clientWidth

  // Compare actual glyphs, not CSS font names. Lexicon's Hack declaration
  // falls back to a platform serif in the Shadcn reference.
  const walker = document.createTreeWalker(text, NodeFilter.SHOW_TEXT)
  const range = document.createRange()
  const paint = []
  let first, last, longest = 0
  while (walker.nextNode()) {
    const node = walker.currentNode
    const style = getComputedStyle(node.parentElement)
    const ink = [style.color,style.fontWeight,style.fontSize].join(' ')
    for (const match of node.data.matchAll(/\S+/g)) {
      const word = match[0]
      range.setStart(node,match.index)
      range.setEnd(node,match.index + word.length)
      const rect = range.getBoundingClientRect()
      first ??= rect
      last = rect
      longest = Math.max(longest,rect.right)
      for (const char of word) paint.push(ink)
    }
  }
  scroll.scrollLeft = scroll.scrollWidth
  const end = scroll.scrollLeft
  scroll.scrollLeft = 0
  return {
    text:text.textContent.trimEnd(), paint,
    hidden:longest - end - right,
    metrics:{
      x:frame.x, y:frame.y, width:frame.width, height:frame.height,
      firstX:first.left - frame.left, firstY:first.top - frame.top,
      pitch:last.top - first.top, glyphWidth:longest - first.left,
      rightInset:frame.right - right, end,
      copyTop:button.top - frame.top, copyRight:copyFrame.right - button.right,
      copyWidth:button.width, copyHeight:button.height,
    },
  }
}

async function compare(browser, slug) {
  const lexicon = slug.startsWith('lexicon/')
  const pages = await Promise.all([
    open(browser,new URL('/arcane_' + slug + '/',original).href),
    open(browser,reader + '#/' + slug),
  ])
  const differences = []
  try {
    for (const theme of Object.keys(themes)) {
      if (lexicon && ['win95','neucomic'].includes(theme)) continue
      await Promise.all(pages.map(async (page,index) => {
        await page.setViewportSize({width:1440,height:900})
        await select(page,theme,index === 0)
      }))
      await pages[0].locator('.kb-style-slot-active .prose pre code.hljs').first().waitFor()
      for (const width of [1440,375]) {
        const [expected,actual] = await Promise.all(pages.map(async (page,index) => {
          await page.setViewportSize({width,height:900})
          return page.evaluate(measure,{source:index === 0,theme})
        }))
        const name = [slug,theme,width,colorScheme].join(' ')
        assert.equal(actual.text,expected.text,name + ' source')
        const offset = actual.paint.findIndex((ink,i) => ink !== expected.paint[i])
        assert.equal(offset,-1,name + ' syntax at ' + offset)
        assert.ok(actual.hidden <= 1,name + ' last characters cannot be scrolled into view')
        const {x,width:panelWidth} = actual.metrics
        assert.ok(x >= 0 && panelWidth >= 300 && x + panelWidth <= width + 1,name + ' panel outside article')
        // The original Win95 phone sidebar can crowd the article offscreen.
        // Compare local measurements even where absolute positions differ.
        const crowded = width === 375 && (theme === 'win95' ||
          (theme === 'ascii' && expected.metrics.x + expected.metrics.width > width + 1))
        for (const [key,value] of Object.entries(expected.metrics)) {
          if (crowded && ['x','y','width','end'].includes(key)) continue
          if (Math.abs(actual.metrics[key] - value) > 0.1) {
            differences.push(`${name} ${key}: ${actual.metrics[key]} expected ${value}`)
          }
        }
      }
    }
    // Check the real mobile action without changing the system clipboard.
    const page = pages[1]
    await page.evaluate(() => Object.defineProperty(navigator,'clipboard',{
      value:{writeText:async value => {window.copiedSnippet = value}},
    }))
    const sample = await pages[0].locator('.kb-style-slot-active .prose pre code').first().textContent()
    await page.locator('[aria-label=Article]').getByRole('button',{name:'Copy code',exact:true}).first().click()
    await page.waitForFunction(() => typeof window.copiedSnippet === 'string')
    assert.equal(await page.evaluate(() => window.copiedSnippet.trimEnd()),sample.trimEnd(),slug + ' copied source')
    return differences
  } finally {
    await Promise.all(pages.map(page => page.close()))
  }
}

async function main() {
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE,
    ignoreDefaultArgs:process.argv.includes('--scrollbars') ? ['--hide-scrollbars'] : []})
  try {
    const differences = await Promise.all(['jaspr/docs','lexicon/guide/basics/installation']
      .map(slug => compare(browser,slug)))
    assert.equal(differences.flat().length,0,differences.flat().join('\n'))
    console.log('Article code geometry, syntax and Copy match both collections (' + colorScheme + ').')
  } finally {
    await browser.close()
  }
}

main().catch(error => {console.error(error); process.exitCode = 1})
