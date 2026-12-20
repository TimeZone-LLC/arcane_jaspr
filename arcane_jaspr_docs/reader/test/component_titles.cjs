// node component_titles.cjs [[original-root] reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open,select,resize,original,reader,colorScheme,themes} = require('./style_pages.cjs')

// A single URL overrides just the reader, as in toolbar_spacing.cjs.
const roots = process.argv.slice(2).filter(arg => !arg.startsWith('--'))
const reference = roots.length === 1 ? 'http://127.0.0.1:19848/arcane_jaspr/' : original
const target = roots.length === 1 ? roots[0].replace(/\/?$/, '/') : reader

async function measure(page,source) {
  return page.evaluate(source => {
    const root = document.querySelector(source ? '.kb-style-slot-active' : '[aria-label=Article]')
    const prose = source ? root.querySelector('.prose') : root
    const title = prose.querySelector('h1')
    const path = [...prose.querySelectorAll('code')].find(el => el.textContent.startsWith('lib/component/'))
    const api = [...prose.querySelectorAll('code')].find(el => el.textContent.startsWith('package:arcane_jaspr/'))
    const edit = root.querySelector(source ? '.kb-edit-link a' : 'a[aria-label="Edit this page"]')
    const column = title.getBoundingClientRect()
    function textBox(el) {
      const range = document.createRange()
      range.selectNodeContents(el)
      const lines = [...range.getClientRects()]
      const style = getComputedStyle(el)
      return {
        text:el.textContent, size:parseFloat(style.fontSize), leading:parseFloat(style.lineHeight),
        lines:lines.length, width:lines[0].width, column:column.width,
        inside:lines.every(r => r.left >= column.left - 1 && r.right <= column.right + 1),
      }
    }
    return {
      title:textBox(title), path:textBox(path), api:parseFloat(getComputedStyle(api).fontSize),
      top:column.top, height:column.height, edit:edit.getBoundingClientRect().top,
      overflow:root.scrollWidth - root.clientWidth,
    }
  },source)
}

async function check(browser,slug,themes,width=375) {
  const route = 'docs/components/' + slug
  const pages = await Promise.all([open(browser,reference + route + '/'),open(browser,target + '#/jaspr/' + route)])
  const phone = pages[1]
  try {
    for (const theme of themes) {
      const name = [slug,theme,colorScheme,width].join(' ')
      const [expected,actual] = await Promise.all(pages.map(async (page,i) => {
        await resize(page,1440,900)
        await select(page,theme,i === 0)
        await resize(page,width,900)
        return measure(page,i === 0)
      }))
      const detail = name + ' ' + JSON.stringify({expected,actual})
      for (const key of ['title','path']) {
        assert.equal(actual[key].text,expected[key].text,detail)
        assert.ok(actual[key].inside,detail)
        assert.ok(Math.abs(actual[key].leading - expected[key].leading) < .1,detail)
      }
      assert.ok(actual.overflow <= 1,detail)
      assert.equal(actual.api,expected.api,detail)
      assert.ok(Math.abs(actual.top - expected.top) <= 1,detail)
      assert.equal(actual.path.lines,1,detail)
      assert.equal(actual.title.lines,1,detail)
      const reduction = expected.title.size - actual.title.size
      assert.ok(reduction >= 0 && actual.title.size >= 29,detail)
      if (expected.title.inside) {
        assert.ok(reduction <= .5,detail)
      } else {
        // Long headings should fill the column without sacrificing more
        // than a quarter of the font size or changing the line height.
        assert.ok(reduction <= .25 * expected.title.size,detail)
        assert.ok(actual.title.width >= actual.title.column * .98,detail)
      }
      const smallerPath = ['breadcrumb','accordion','carousel','navigation-menu'].includes(slug)
      assert.equal(actual.path.size,smallerPath ? 13 : 14,detail)
      assert.ok(Math.abs(actual.height - expected.height) <= 1,detail)
      assert.ok(Math.abs(actual.edit - expected.edit) <= 1,detail)

      if (slug !== 'breadcrumb') continue
      // Both fits must release when the user enlarges text. A height change
      // also triggers the reader's resize observer at the same phone width.
      const zoom = await phone.addStyleTag({content:'html{font-size:200%!important}'})
      await resize(phone,375,901)
      const large = await measure(phone,false)
      const enlarged = name + ' enlarged ' + JSON.stringify(large)
      for (const key of ['title','path']) {
        assert.equal(large[key].text,actual[key].text,enlarged)
        assert.equal(large[key].size,2 * expected[key].size,enlarged)
        assert.ok(large[key].lines > 1 && large[key].inside,enlarged)
      }
      assert.ok(large.overflow <= 1,enlarged)
      await zoom.evaluate(el => el.remove())
    }
  } finally {
    await Promise.all(pages.map(page => page.close()))
  }
}

// A sidebar row that shrinks to the desktop size also pulls the entire
// article below its demo up by three times the missing height.
async function sidebarRows(browser) {
  const pages = await Promise.all([
    open(browser,reference+'docs/components/sidebar/'),
    open(browser,target+'#/jaspr/docs/components/sidebar'),
  ])
  try {
    for (const theme of Object.keys(themes)) {
      const breakpoint = theme === 'ascii' ? 720 : 900
      await Promise.all(pages.map(async (page,i) => {
        await resize(page,1440,900)
        await select(page,theme,i === 0)
      }))
      for (const width of [320,375,breakpoint,breakpoint+1,912,1440]) {
        const [expected,actual] = await Promise.all(pages.map(async (page,i) => {
          await resize(page,width,900)
          return page.locator(i === 0
            ? '.kb-style-slot-active .arcane-demo-preview-scope button'
            : '[aria-label=Article] [data-sidebar-item]').evaluateAll(rows =>
              rows.filter(row => /Dashboard|Projects|Settings/.test(row.textContent))
                .map(row => {
                  const {left,width,height} = row.getBoundingClientRect()
                  return {left,width,height}
                }))
        }))
        assert.equal(expected.length,3)
        assert.equal(actual.length,3)
        for (const [i,row] of actual.entries()) {
          const label = theme + ' sidebar at ' + width + ' row ' + i
          assert.equal(row.height,expected[i].height,label)
          assert.ok(row.left>=0 && row.left+row.width<=width+1,label)
          assert.ok(Math.abs(row.width-expected[i].width)<=1,label)
          // Win95 originally keeps its desktop rail on phones, pushing
          // the preview offscreen. Keep the demo centered in the reader.
          if (theme!=='win95' || width>900) {
            assert.ok(Math.abs(row.left-expected[i].left)<=1,label)
          }
        }
      }
    }
  } finally {
    await Promise.all(pages.map(page => page.close()))
  }
}

async function guidePaths(browser) {
  const route = 'docs/concepts/permeability'
  const pages = await Promise.all([
    open(browser,reference + route + '/'),
    open(browser,target + '#/jaspr/' + route),
  ])
  try {
    for (const theme of ['shadcn','minimalism','neon','neubrutalism','neucomic','ascii']) {
      await Promise.all(pages.map(async (page,i) => {
        await resize(page,1440,900)
        await select(page,theme,i === 0)
      }))
      for (const width of [375,390,320]) {
        const [expected,actual] = await Promise.all(pages.map(async (page,i) => {
          await resize(page,width,900)
          return page.evaluate(source => {
            const article = document.querySelector(source ? '.kb-style-slot-active' : '[aria-label=Article]')
            const prose = source ? article.querySelector('.prose') : article
            const paths = [...prose.querySelectorAll('code')].filter(el => el.textContent.startsWith('lib/core/'))
            const edit = article.querySelector(source ? '.kb-edit-link a' : 'a[aria-label="Edit this page"]')
            return {
              overflow:article.scrollWidth - article.clientWidth,
              paths:paths.map(el => {
                const box = el.parentElement.getBoundingClientRect()
                return {
                  text:el.textContent,
                  lines:el.getClientRects().length,
                  size:parseFloat(getComputedStyle(el).fontSize),
                  inside:[...el.getClientRects()].every(r => r.left >= box.left-1 && r.right <= box.right+1),
                }
              }),
              edit:edit.getBoundingClientRect().top + scrollY,
            }
          },i === 0)
        }))
        const detail = theme+' '+width+' '+JSON.stringify({expected,actual})
        assert.ok(actual.overflow <= 1,detail)
        assert.equal(actual.paths.length,2,detail)
        for (const [i,path] of actual.paths.entries()) {
          assert.ok(path.inside,detail)
          assert.equal(path.text,expected.paths[i].text,detail)
          if (width === 320 && theme !== 'ascii') {
            assert.equal(path.size,expected.paths[i].size,detail)
            assert.ok(path.lines > 1,detail)
          } else {
            assert.equal(path.lines,expected.paths[i].lines,detail)
            assert.ok(path.size >= expected.paths[i].size - 1,detail)
          }
        }
        if (width === 375) assert.ok(Math.abs(actual.edit-expected.edit) <= 1,detail)
      }
    }
  } finally {
    await Promise.all(pages.map(page => page.close()))
  }
}

async function main() {
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  try {
    await guidePaths(browser)
    await sidebarRows(browser)
    await check(browser,'breadcrumb',['neon','minimalism','neubrutalism','neucomic','shadcn'])
    await check(browser,'alert-dialog',['neubrutalism'])
    await check(browser,'accordion',['neon','minimalism'])
    await check(browser,'combobox',['neon','neubrutalism'])
    await check(browser,'dropdown-menu',['neon','shadcn','minimalism','neubrutalism'])
    await check(browser,'dropdown-menu',['neubrutalism'],1440)
    await check(browser,'radio-group',['neon','shadcn','minimalism'])
    for (const slug of ['switch','navigation-menu','input-group']) {
      await check(browser,slug,['neubrutalism'])
    }
    await check(browser,'carousel',['minimalism'])
    console.log('Sidebar rows, component headings and source paths passed at desktop, phone and enlarged text (' + colorScheme + ').')
  } finally {
    await browser.close()
  }
}

main().catch(error => { console.error(error); process.exitCode = 1 })
