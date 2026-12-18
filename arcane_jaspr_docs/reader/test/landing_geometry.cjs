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
    const action = label => {
      const link = [...root.querySelectorAll('a')].find(el=>el.textContent.trim()===label)
      const underline = [link,...link.querySelectorAll('*')].some(el =>
        getComputedStyle(el).textDecorationLine.includes('underline'))
      return {...rect(link),underline}
    }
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
      for (const width of [1440,768,375,320]) {
        const [expected,actual] = await Promise.all(pages.map((page,i)=>measure(page,i===0,width)))
        const label = [theme,colorScheme,width].join('-')
        assert.ok(actual.titleOverflow<=1 && actual.pageOverflow<=1,label+' horizontal overflow')
        const compare = (name,keys) => {
          for (const key of keys) {
            const a = actual[name][key], b = expected[name][key]
            if (Math.abs(a-b)>0.1) differences.push([label,name,key,a,b])
          }
        }
        const stacked = width <= 1100
        const bold = theme==='neucomic'||theme==='neubrutalism'
        // The original Win95 rail crowds the mobile article. Syne extends
        // beyond its column. Compare fitted layouts by bounds and order.
        const fitted = stacked && (theme==='win95'||theme==='neubrutalism')
        if (!(stacked && theme==='win95')) compare('title',['x'])
        if ((!bold && !fitted) || (stacked && theme==='neucomic')) compare('title',['y','height'])
        if (!fitted) {
          // The heading rule is a sibling in the reader and a CSS border
          // on the original h2. Compare text origin and available width.
          compare('resources',['x','y','width'])
          for (const key of ['author','render','theme']) compare(key,['x','y','width','height'])
        }
        for (const key of ['explore','browse']) {
          compare(key,['width','height'])
          if (!fitted && (stacked || !bold)) compare(key,['x','y'])
          if (bold) assert.equal(actual[key].underline,expected[key].underline,label+' '+key)
        }
        if (stacked) {
          for (const key of ['title','explore','browse','author','render','theme','resources']) {
            const box = actual[key]
            assert.ok(box.x>=0 && box.x+box.width<=width+1,label+' '+key+' offscreen')
          }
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
