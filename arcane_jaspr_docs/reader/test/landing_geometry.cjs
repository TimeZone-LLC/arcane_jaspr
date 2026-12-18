// node landing_geometry.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open,select,original,reader,colorScheme} = require('./style_pages.cjs')

async function measure(page, source, width) {
  await page.setViewportSize({width,height:920})
  return page.evaluate(async source => {
    const frame = () => new Promise(resolve=>requestAnimationFrame(resolve))
    await frame()
    await document.fonts.ready
    await frame()
    await frame()
    const root = document.querySelector(source ? '.kb-style-slot-active' : '[aria-label="Article"]')
    const text = value => [...root.querySelectorAll('*')].reverse()
      .find(el=>el.textContent.trim().startsWith(value))
    const rect = el => {
      const {x,y,width,height} = el.getBoundingClientRect()
      return {x,y,width,height}
    }
    const action = label => rect([...root.querySelectorAll('a')].find(el=>el.textContent.trim()===label))
    const title = root.querySelector('h1')
    return {
      title:rect(title),
      titleOverflow:title.scrollWidth-title.clientWidth,
      pageOverflow:document.documentElement.scrollWidth-innerWidth,
      explore:action('Explore Ascii'), browse:action('Browse Components'),
      author:rect(text('Write Markdown once.')),
      render:rect(text('Lexicon owns nav')),
      theme:rect(text('Ascii, Minimalism, Shadcn')),
      resources:rect(root.querySelector('h2')),
    }
  }, source)
}

async function main() {
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  const differences = []
  try {
    const pages = await Promise.all([open(browser,original),open(browser,reader+'#/jaspr')])
    for (const theme of ['neon','shadcn','win95','neucomic','neubrutalism']) {
      await Promise.all(pages.map(async (page,i)=>{
        await page.setViewportSize({width:1440,height:920})
        await select(page,theme,i===0)
      }))
      for (const width of [1440,375,320]) {
        const [expected,actual] = await Promise.all(pages.map((page,i)=>measure(page,i===0,width)))
        const label = [theme,colorScheme,width].join('-')
        assert.ok(actual.titleOverflow<=1 && actual.pageOverflow<=1,label+' horizontal overflow')
        const compare = (name,keys) => {
          for (const key of keys) {
            const a = actual[name][key], b = expected[name][key]
            if (Math.abs(a-b)>0.1) differences.push([label,name,key,a,b])
          }
        }
        // The original Win95 phone rail and wide Syne heading extend past
        // the viewport. Keep those reader layouts inside the article.
        const phone = width<700
        const fitted = theme==='neucomic'||theme==='neubrutalism'
        if (!(phone && theme==='win95')) compare('title',['x'])
        if (!fitted && (!phone || theme!=='win95')) compare('title',['y','height'])
        // A compact label must not inherit an extra line of body leading.
        if (phone && theme==='neucomic') compare('title',['y'])
        if (!phone || theme==='neon' || theme==='shadcn' || theme==='neucomic') {
          // The heading rule is a sibling in the reader and a CSS border
          // on the original h2. Compare text origin and available width.
          compare('resources',['x','y','width'])
        }
        if (!phone || theme==='neon' || theme==='shadcn') {
          for (const key of ['author','render','theme']) compare(key,['x','y','width','height'])
          for (const key of ['explore','browse']) compare(key,fitted ? ['width','height'] : ['x','y','width','height'])
        }
        if (phone) {
          assert.ok(actual.author.y>=actual.browse.y+actual.browse.height,label+' action overlap')
        } else {
          assert.ok(actual.title.x+actual.title.width<=actual.author.x,label+' terminal overlap')
        }
      }
    }
  } finally {
    await browser.close()
  }
  assert.deepEqual(differences,[])
  console.log('Shared landing pages passed',colorScheme)
}

main().catch(error=>{console.error(error);process.exitCode=1})
