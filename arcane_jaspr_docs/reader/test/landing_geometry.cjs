// node landing_geometry.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open,select,original,reader,colorScheme} = require('./style_pages.cjs')

async function measure(page, source, width, height = 920) {
  await page.setViewportSize({width,height})
  return page.evaluate(async source => {
    const frame = () => new Promise(resolve=>requestAnimationFrame(resolve))
    await frame()
    await document.fonts.ready
    await frame()
    await frame()
    const root = document.querySelector(source ? '.kb-style-slot-active' : '.reader-landing')
    // The guide now follows the theme's own Home and component lab. Its
    // contents must stay aligned regardless of their height or scroll offset.
    const origin = (source ? root.querySelector('.kb-landing-hero') : root.firstElementChild).getBoundingClientRect()
    const text = value => [...root.querySelectorAll('*')].reverse()
      .find(el=>el.textContent.trim().startsWith(value))
    const rect = el => {
      const {x,y,width,height} = el.getBoundingClientRect()
      return {x,y:y-origin.top,width,height}
    }
    const action = label => {
      const link = [...root.querySelectorAll('a')].find(el=>el.textContent.trim()===label)
      const underline = [link,...link.querySelectorAll('*')].some(el =>
        getComputedStyle(el).textDecorationLine.includes('underline'))
      return {...rect(link),underline}
    }
    const paint = el => {
      const frames = []
      const ink = getComputedStyle(el).color
      for (let n=el; n && n!==root; n=n.parentElement) {
        const s = getComputedStyle(n)
        if (parseFloat(s.borderTopWidth)) {
          frames.push([s.borderTop,s.borderRadius,s.backgroundColor,s.boxShadow])
        }
      }
      return {ink,frames}
    }
    const glyphs = el => {
      const range = document.createRange()
      range.selectNodeContents(el)
      const {color,lineHeight,fontSize} = getComputedStyle(el)
      return {...rect(range),color,lineHeight,fontSize}
    }
    const numbers = [...root.querySelectorAll(source ? '.kb-landing-list-index' : '*')]
      .filter(el=>!el.children.length && /^[123]$/.test(el.textContent.trim()))
    const steps = ['Install Arcane','Use the primary','Let themes carry'].map((label,i)=>({
      number:glyphs(numbers.find(el=>el.textContent.trim()===String(i+1))),
      title:glyphs(text(label)),
    }))
    const title = root.querySelector('h1')
    return {
      articleWidth:origin.width, left:origin.left,
      title:rect(title),steps,
      actionPaint:paint(text('Explore Ascii')),
      terminalPaint:paint(text('Write Markdown once.')),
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
        if (i) {
          await page.getByRole('button',{name:/Documentation guide/}).click()
          await page.locator('.reader-landing').waitFor()
        }
      }))
      let desktop
      for (const [width,height=920] of [
        [1440],[1920,1080],[1280,800],[1101],[1100],[1024,768],[960],
        [901],[900],[800,400],[768],[568,320],[375],[320],
      ]) {
        const [expected,actual] = await Promise.all(pages.map((page,i)=>measure(page,i===0,width,height)))
        if (width===1440) desktop = expected
        const label = [theme,colorScheme,width+'x'+height].join('-')
        assert.ok(actual.titleOverflow<=1 && actual.pageOverflow<=1,label+' horizontal overflow')
        const compare = (name,keys,reference=expected) => {
          for (const key of keys) {
            const a = actual[name][key], b = reference[name][key]
            if (Math.abs(a-b)>0.1) differences.push([label,name,key,a,b])
          }
        }
        const bold = theme==='neucomic'||theme==='neubrutalism'
        if (bold) {
          for (const key of ['actionPaint','terminalPaint']) {
            assert.ok(expected[key].frames.length>=2,label+' missing '+key)
            assert.deepEqual(actual[key],expected[key],label+' '+key)
          }
        }
        // Between the two desktop rails the original printed headings can
        // run into the terminal. Keep the reader stacked in narrow columns.
        const narrowPrint = bold && width>900 && expected.articleWidth<680
        const stacked = width<=1100 || (bold && actual.articleWidth<680)
        // The reader no longer reserves an empty outline column in print
        // styles. Check the same insets even when the content wraps differently.
        const widerPrint = bold && Math.abs(actual.articleWidth-expected.articleWidth)>1
        if (widerPrint) {
          assert.ok(actual.articleWidth>expected.articleWidth,label+' lost usable width')
          for (const key of ['title','resources']) {
            const inset = box=>box[key].x-box.left
            assert.ok(Math.abs(inset(actual)-inset(expected))<.1,label+' '+key+' inset')
          }
          const resourcePadding = box=>box.articleWidth-box.resources.width
          assert.ok(Math.abs(resourcePadding(actual)-resourcePadding(expected))<.1,label+' resource padding')
          for (const key of ['render','theme']) {
            assert.ok(Math.abs(actual[key].x-actual.author.x)<.1,label+' terminal inset')
            assert.ok(Math.abs(actual[key].width-actual.author.width)<.1,label+' terminal width')
          }
        }
        // The original Win95 rail crowds the mobile article. Syne extends
        // beyond its column. Compare fitted layouts by bounds and order.
        const fitted = widerPrint || narrowPrint || (stacked && (theme==='win95'||theme==='neubrutalism'))
        // Measure the text itself. The reader uses a separate wrapper for
        // each square and the preceding hero can grow to fit narrow screens.
        const reflow = widerPrint || (narrowPrint && width>1100) || (theme==='win95' && width<=900)
        for (const [i,step] of actual.steps.entries()) {
          assert.ok(step.number.x+step.number.width<=step.title.x,label+' badge overlaps title')
          if (i) {
            const previous = actual.steps[i-1].title
            assert.ok(step.title.y>=previous.y+previous.height,label+' overlapping steps')
          }
          for (const key of ['number','title']) {
            const a = step[key], b = expected.steps[i][key]
            const id = label+' step '+(i+1)+' '+key
            assert.ok(a.x>=0 && a.x+a.width<=width+1,id+' offscreen')
            for (const prop of ['color','lineHeight','fontSize']) {
              if (prop==='color' && key==='number' && theme==='neon' && colorScheme==='dark') {
                // The source uses black on a near-black panel.
                assert.equal(a.color,'rgb(5, 150, 105)',id+' dark accent')
              } else if (a[prop]!==b[prop]) differences.push([id,prop,a[prop],b[prop]])
            }
            // When the column changes width, wrapping can change the
            // row height. The offset between each digit and its title stays fixed.
            const row = reflow ? i : 0
            const dx = a.x-b.x-(reflow ? step.title.x-expected.steps[i].title.x : 0)
            const dy = a.y-b.y-(actual.steps[row].title.y-expected.steps[row].title.y)
            if (Math.abs(dx)>0.2 || Math.abs(dy)>0.2) differences.push([id,dx,dy])
          }
        }
        if (!widerPrint && !(width<=900 && theme==='win95')) compare('title',['x'])
        if (!fitted && (!bold || stacked)) compare('title',['y','height'])
        if (!fitted) {
          // The heading rule is a sibling in the reader and a CSS border
          // on the original h2. Compare text origin and available width.
          compare('resources',['x','y','width'])
          for (const key of ['author','render','theme']) compare(key,['x','y','width','height'])
        }
        for (const key of ['explore','browse']) {
          // The original can squeeze the actions below their own labels.
          compare(key,['width','height'],narrowPrint ? desktop : expected)
          if (!fitted && (stacked || !bold)) compare(key,['x','y'])
          if (bold) assert.equal(actual[key].underline,expected[key].underline,label+' '+key)
        }
        for (const key of ['title','explore','browse','author','render','theme','resources']) {
          const box = actual[key]
          assert.ok(box.x>=0 && box.x+box.width<=width+1,label+' '+key+' offscreen')
        }
        assert.ok(actual.explore.y>=actual.title.y+actual.title.height,label+' title overlap')
        assert.ok(actual.browse.x>=actual.explore.x+actual.explore.width ||
          actual.browse.y>=actual.explore.y+actual.explore.height,label+' buttons overlap')
        if (stacked) {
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
