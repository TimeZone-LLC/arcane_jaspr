// node lexicon_prose.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open, select, resize, original, reader, colorScheme} = require('./style_pages.cjs')

// Compare distances between headings so the toolbar and article intro do not
// affect measurements of the lists, quote, alerts and rich callout tags.
const routes = {
  'reference/site-config': ['Helper Methods', 'fullPath(String path)', 'assetPrefix', 'editUrl(String pagePath)'],
  'reference/frontmatter': ['hidden: true', 'draft: true'],
  'features/typography': ['Headings', 'Text Formatting', 'Unordered Lists', 'Ordered Lists', 'Blockquotes', 'Horizontal Rules'],
  'features/callouts': ['Note', 'Rich Callout Tags', 'Syntax'],
  // Search ends with a nested list. Typography nests lists between items.
  'reference/search': ['Runtime UI Search', 'Configuration'],
  'reference/theming': ['NeubrutalismTheme Options', 'Examples'],
  // An authored H1 moves author and date below the last list. Generated
  // titles retain metadata before the live example or its theme hint.
  'features/media': ['Media Embeds', 'YouTube Videos', 'Media guidelines', 'Edit this page'],
  'features/ascii-motion': ['Minimalism Motion', 'A quiet background'],
}

async function measure(page, source, width, titles) {
  await resize(page, width, 900)
  return page.evaluate(({source, titles}) => {
    const root = document.querySelector(source ? '.kb-style-slot-active .kb-article-panel' : '[aria-label=Article]')
    const headings = [...root.querySelectorAll('h1,h2,h3')]
    let index = -1
    return titles.map(title => {
      if (title === 'Edit this page') {
        const edit = root.querySelector(source ? '.kb-edit-link a' : 'a[aria-label="Edit this page"]')
        return edit.getBoundingClientRect().top
      }
      // The theme reference repeats "Examples" under each theme.
      index = headings.findIndex((el, i) => i > index &&
        el.textContent.trim().toLowerCase() === title.toLowerCase())
      if (index < 0) throw Error('Missing heading ' + title + ' at ' + location.href)
      return headings[index].getBoundingClientRect().top
    })
  }, {source, titles})
}

// Compare the same text nodes without counting surrounding headings, source
// examples or the inline table of contents as callout titles.
function callouts(reference) {
  const source = !reference
  const root = document.querySelector(source ? '.kb-style-slot-active .prose' : '[aria-label=Article]')
  const walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT)
  const nodes = []
  const ctx = document.createElement('canvas').getContext('2d',{willReadFrequently:true})
  while (walker.nextNode()) {
    const node = walker.currentNode
    if (!node.data.trim() || node.parentElement.closest(
      'h1,h2,h3,pre,code,button,nav,.reader-listing-frame,[aria-label="Page contents"]')) continue
    nodes.push(node)
  }
  const text = node => node.data.trim()
  const style = node => {
    const s = getComputedStyle(node.parentElement)
    ctx.fillStyle = s.color
    ctx.fillRect(0,0,1,1)
    return [s.fontSize,s.fontWeight,s.lineHeight,s.letterSpacing,...ctx.getImageData(0,0,1,1).data]
  }
  const left = node => {
    const range = document.createRange()
    range.selectNodeContents(node)
    return range.getBoundingClientRect().left
  }
  const labels = reference || [...root.querySelectorAll('.markdown-alert-title,.kb-callout-title .arcane-text')]
    .map(el => ({title:el.innerText.trim(),rich:!!el.closest('.kb-callout')}))
  return labels.map(({title,rich})=>{
    const i = nodes.findIndex(node => text(node).toUpperCase() === title.toUpperCase())
    if (i < 0) throw Error('Missing callout '+title)
    const label = nodes[i], body = nodes[i+1]
    const result = {
      title:label.parentElement.innerText.trim(),rich,body:text(body),
      heading:style(label),message:style(body),indent:Math.round(left(label)-left(body)),
    }
    if (rich) {
      const icon = nodes[i-1]
      result.mark = [text(icon),...style(icon).slice(4)]
    }
    return result
  })
}

async function main() {
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  const failures = []
  try {
    for (const [route, titles] of Object.entries(routes)) {
      const pages = await Promise.all([
        open(browser, new URL('/arcane_lexicon/' + route + '/', original).href),
        open(browser, reader + '#/lexicon/' + route),
      ])
      if (route === 'features/media') {
        const article = pages[1].locator('[aria-label=Article]')
        for (const [name, href] of [
          ['Watch on YouTube', 'https://www.youtube.com/watch?v=dQw4w9WgXcQ'],
          ['View post on X', 'https://x.com/i/status/1215212801876090880'],
        ]) {
          assert.equal(await article.getByRole('link', {name, exact:true}).getAttribute('href'), href)
        }
      }
      const styles = route === 'reference/theming' ? ['shadcn'] :
        ['minimalism', 'shadcn', 'neubrutalism', 'ascii', 'neon']
      for (const id of styles) {
        await Promise.all(pages.map(async (page, i) => {
          await page.setViewportSize({width:1440, height:900})
          await select(page, id, i === 0)
        }))
        for (const width of [1440, 375]) {
          const [expected, actual] = await Promise.all(pages.map((page, i) =>
            measure(page, i === 0, width, titles)))
          if (route === 'features/callouts') {
            const examples = await pages[0].evaluate(callouts)
            assert.equal(examples.length,13)
            assert.deepEqual(await pages[1].evaluate(callouts,examples),examples,
              id+' '+colorScheme+' '+width+' callout type, ink and alignment')
            const warning = pages[1].getByRole('group',{name:'Warning',exact:true})
            assert.ok(await warning.getByText('JAVA 21 REQUIRED',{exact:true}).isVisible())
          }
          if (route === 'features/typography') {
            const [sourceQuote, readerQuote] = await Promise.all(pages.map((page, i) =>
              page.locator(i === 0 ? '.kb-style-slot-active .prose' : '[aria-label=Article]')
                .getByText('They can span multiple paragraphs.', {exact:true})
                .evaluate(el => {
                  const {color, fontWeight} = getComputedStyle(el)
                  return {color, fontWeight}
                })))
            assert.deepEqual(readerQuote, sourceQuote, id+' '+width+'px quote ink and weight')
          }
          if (route === 'reference/site-config' || route === 'reference/frontmatter') {
            const metrics = await Promise.all(pages.map((page, i) =>
              page.locator(i === 0 ? '.kb-style-slot-active .prose h3 code' : '[aria-label=Article] h3 code')
                .evaluateAll(nodes => nodes.map(node => {
                  const {fontSize, fontWeight, lineHeight, padding} = getComputedStyle(node)
                  return [node.textContent, fontSize, fontWeight, lineHeight, padding]
                }))))
            assert.ok(metrics[0].length >= 2)
            assert.deepEqual(metrics[1], metrics[0], route + ' inline heading code in ' + id)
          }
          for (let i = 1; i < titles.length; i++) {
            const delta = actual[i] - actual[i-1] - (expected[i] - expected[i-1])
            if (Math.abs(delta) > 1) {
              failures.push(`${route} ${id} ${width}px after ${titles[i-1]}: ${delta.toFixed(2)}px`)
            }
          }
        }
      }
      await Promise.all(pages.map(page => page.close()))
    }
    assert.deepEqual(failures, [], 'Lexicon section spacing (' + colorScheme + ')')
    console.log('Lexicon prose, media metadata and motion example matched at 375px and 1440px.')
  } finally {
    await browser.close()
  }
}

main().catch(error => { console.error(error); process.exitCode = 1 })
