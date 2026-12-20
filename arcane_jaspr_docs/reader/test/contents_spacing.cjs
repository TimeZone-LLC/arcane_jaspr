// node contents_spacing.cjs [reader-root] [--dark] [--scrollbars]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open, select, resize, reader, colorScheme} = require('./style_pages.cjs')
const root = process.argv.slice(2).filter(arg => !arg.startsWith('--')).at(-1) || reader

async function main() {
  const browser = await chromium.launch({
    executablePath:process.env.CHROME_EXECUTABLE,
    ignoreDefaultArgs:process.argv.includes('--scrollbars') ? ['--hide-scrollbars'] : [],
  })
  try {
    const base = root.replace(/\/?$/, '/')
    const page = await open(browser, base + '#/lexicon/reference/components')
    await select(page, 'ascii', false)
    await resize(page, 375, 900)
    const article = page.getByRole('region', {name:'Article'})
    const titles = await article.locator('h2,h3').allTextContents()
    assert.equal(titles.length, 16)
    const entries = region => region.getByRole('button').evaluateAll((buttons, titles) =>
      buttons.map(button => button.getAttribute('aria-label')).filter(name => titles.includes(name)), titles)
    assert.deepEqual(await entries(article), titles, 'Expanded ASCII contents on phones')
    // Lexicon at 375px has sixteen 40px rows above the breadcrumbs.
    const title = await article.locator('h1').boundingBox()
    assert.ok(Math.abs(title.y - 806) <= 2, 'Components title at ' + title.y)

    // At 320px the scrollbar takes just enough space for both long
    // subsection labels to need a second line in the original contents.
    await resize(page, 320, 900)
    const gutter = await page.evaluate(()=>innerWidth-document.documentElement.clientWidth)
    for (const name of ['Inline and Utility Components','KBSubpages and KBRelatedPages']) {
      const box = await article.getByRole('button',{name,exact:true}).boundingBox()
      assert.ok(Math.abs(box.height-(gutter ? 53.6875 : 40))<1,name+' height '+box.height)
    }

    await resize(page, 1440, 900)
    const contents = page.getByRole('region', {name:'Page contents'})
    assert.deepEqual(await entries(contents), titles, 'Desktop contents')
    const link = contents.getByRole('button', {name:'Layout Blocks', exact:true})
    await link.click()
    await link.getByText('→', {exact:true}).waitFor({timeout:3000})
    const heading = article.locator('h3').filter({hasText:'Layout Blocks'})
    const toolbar = await page.locator('.reader-toolbar').boundingBox()
    const target = await heading.boundingBox()
    assert.ok(Math.abs(target.y - toolbar.height) <= 1, 'Layout Blocks at ' + target.y)
    console.log('Lexicon inline contents and desktop subsection navigation passed (' + colorScheme + ').')

    await page.goto(base + '#/jaspr/docs/styles/typography')
    await article.locator('h2').filter({hasText:/^FontSize$/}).waitFor()
    await select(page, 'ascii', false)
    const usage = contents.getByRole('button', {name:/\bUsage\b/})
    const headings = article.locator('h3').filter({hasText:/^Usage$/})
    assert.equal(await usage.count(), 9)
    assert.equal(await headings.count(), 9)
    const checkActive = async index => {
      await usage.nth(index).getByText('→', {exact:true}).waitFor({timeout:3000})
      assert.equal(await contents.getByText('→', {exact:true}).count(), 1)
      const pin = await page.locator('.reader-toolbar').boundingBox()
      const position = await headings.nth(index).boundingBox()
      assert.ok(Math.abs(position.y - pin.height) <= 1, 'Usage ' + (index + 1) + ' at ' + position.y)
    }
    await usage.nth(1).click()
    await checkActive(1)
    // Scroll directly so the second selection must come from the scroll listener.
    await headings.nth(7).evaluate(node => node.scrollIntoView({block:'start'}))
    await checkActive(7)
    console.log('Jaspr repeated Usage headings track clicks and scrolling (' + colorScheme + ').')
  } finally {
    await browser.close()
  }
}

main().catch(error => { console.error(error); process.exitCode = 1 })
