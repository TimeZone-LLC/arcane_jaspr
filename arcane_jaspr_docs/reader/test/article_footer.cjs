// Compare the reader's article endings with both original sites.
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open,select,resize,original,reader,themes} = require('./style_pages.cjs')

async function footer(page, source, width) {
  await page.setViewportSize({width,height:900})
  return page.evaluate(async source => {
    await document.fonts.ready
    await new Promise(done => requestAnimationFrame(()=>requestAnimationFrame(done)))
    const root = document.querySelector(source ? '.kb-style-slot-active' : '[aria-label=Article]')
    const nav = root.querySelector('nav[aria-label="Previous and next page"]')
    const edit = root.querySelector(source ? '.kb-edit-link a' : 'a[aria-label="Edit this page"]')
    const r = nav.getBoundingClientRect()
    const site = source ? root.querySelector('.kb-footer-nav') :
      document.querySelector('nav[aria-label=Footer]')
    return {
      // Compare independently of any wrapping earlier in the article.
      end:document.documentElement.scrollHeight-(r.bottom+scrollY),
      site:[...site.querySelectorAll('a')].map(link=>{
        const b = link.getBoundingClientRect()
        const ink = document.createRange()
        ink.selectNodeContents(link.querySelector('span') || link)
        return [b.x,b.top-r.bottom,b.width,b.height,ink.getBoundingClientRect().top-b.top]
      }),
      box:[r.x,r.width,r.height],
      edit:edit?.href,
      links:[...nav.querySelectorAll('a')].map(a=>{
        const b = a.getBoundingClientRect()
        const route = source ? a.pathname.replace(/^\/arcane_/,'') : a.hash.slice(2)
        return {route,box:[b.x,b.y-r.y,b.width,b.height]}
      })
    }
  },source)
}

async function check(browser, slug, file) {
  const lexicon = slug.startsWith('lexicon/')
  const pages = await Promise.all([
    open(browser,new URL('/arcane_'+slug+'/',original).href),
    open(browser,reader+'#/'+slug),
  ])
  try {
    for (const id of Object.keys(themes)) {
      if (lexicon && ['win95','neucomic'].includes(id)) continue
      await Promise.all(pages.map(async (p,i)=>{
        await p.setViewportSize({width:1440,height:900})
        await select(p,id,i===0)
      }))
      for (const width of [1920,1440,768,375,320]) {
        const [a,b] = await Promise.all(pages.map((p,i)=>footer(p,i===0,width)))
        const title = slug+' '+id+' '+width
        assert.ok(a.edit && b.edit?.endsWith(file),title+' source link')
        assert.equal(b.links.length,2,title)
        assert.deepEqual(b.links.map(l=>l.route),a.links.map(l=>l.route),title)
        if (id==='win95' && width<=900) {
          // The source keeps the sidebar on phones, so only compare the
          // full-width pager with the space reclaimed by the drawer.
          assert.ok(b.box[1]>=width-48 && b.links.every(l=>Math.abs(l.box[2]-(width<=640?b.box[1]:(b.box[1]-16)/2))<=1),title)
          assert.ok(b.site.every(([x,,w])=>x>=0 && x+w<=width),title)
          continue
        }
        function compare(expected, actual) {
          assert.ok(expected.every((v,i)=>Math.abs(v-actual[i])<=1),
            title+' expected '+expected+' got '+actual)
        }
        assert.equal(b.site.length,a.site.length,title+' site links')
        for (const [i,box] of a.site.entries()) compare(box,b.site[i])
        compare([a.end],[b.end])
        compare(a.box,b.box)
        for (const [i,link] of a.links.entries()) compare(link.box,b.links[i].box)
      }
      await Promise.all(pages.map(p=>resize(p,1440,900)))
      const hover = await Promise.all(pages.map(async(p,i)=>{
        const link = p.locator(i ? 'nav[aria-label=Footer] a' : '.kb-style-slot-active .kb-footer-link').first()
        await link.hover()
        return link.evaluate(a=>{
          const ink = getComputedStyle(a.querySelector('span') || a)
          return [ink.color,ink.textDecorationLine,ink.textUnderlineOffset,
            ink.textDecorationThickness,ink.textDecorationColor,getComputedStyle(a).backgroundColor]
        })
      }))
      assert.deepEqual(hover[1],hover[0],slug+' '+id+' site link hover')
      console.log(slug,id,'article footer passed')
    }
    const page = pages[1]
    await resize(page,375,900)
    const nav = page.getByRole('navigation',{name:'Previous and next page'})
    const next = nav.getByRole('link',{name:/^Next,/})
    const hash = await next.getAttribute('href')
    await next.click()
    await page.waitForFunction(h=>location.hash===h && scrollY===0,hash)
    await nav.getByRole('link',{name:/^Previous,/}).click()
    await page.waitForFunction(h=>location.hash===h && scrollY===0,'#/'+slug)
    const siteFooter = page.getByRole('navigation',{name:'Footer',exact:true})
    const docs = siteFooter.getByRole('link',{name:'Docs',exact:true})
    async function reopenDocs() {
      await docs.scrollIntoViewIfNeeded()
      assert.ok(await page.evaluate(()=>scrollY>0),'Footer should be below the initial viewport')
      const hash = await docs.getAttribute('href')
      const count = await page.evaluate(()=>history.length)
      await docs.click()
      await page.waitForFunction(route=>location.hash===route && scrollY===0,hash)
      assert.equal(await page.evaluate(()=>history.length),count,'Reopening the current page replaces history')
    }
    if (lexicon) {
      await docs.click()
      await page.waitForFunction(()=>location.hash==='#/lexicon/docs' && scrollY===0)
      const quickStart = page.getByRole('heading',{name:'Quick Start',exact:true})
      await quickStart.waitFor()
      const rect = await quickStart.boundingBox()
      assert.ok(rect && rect.y<700,'The original index should open directly on documentation')
      await reopenDocs()
      const article = page.getByRole('region',{name:'Article'})
      await article.getByRole('link',{name:'Guide',exact:true}).click()
      await page.waitForFunction(()=>location.hash==='#/lexicon/guide' && scrollY===0)
      const previous = nav.getByRole('link',{name:'Previous, Arcane Lexicon',exact:true})
      assert.equal(await previous.getAttribute('href'),'#/lexicon/docs')
      await previous.click()
      await page.waitForFunction(()=>location.hash==='#/lexicon/docs' && scrollY===0)
      await quickStart.waitFor()
      assert.equal(await nav.count(),0,'The original landing page omits article pagination')
      await page.getByRole('button',{name:'Browse docs'}).click()
      const sidebar = page.getByRole('region',{name:'Documentation navigation'})
      assert.match(await sidebar.getByRole('link',{name:/Lexicon releases/}).getAttribute('href'),/\/releases$/)
      await sidebar.getByRole('link',{name:'Home',exact:true}).click()
      await page.waitForFunction(()=>location.hash==='#/lexicon')
      await page.getByText('83 live examples',{exact:true}).first().waitFor()
    } else {
      await reopenDocs()
      await siteFooter.getByRole('link',{name:'Components',exact:true}).click()
      await page.waitForFunction(()=>location.hash==='#/jaspr/docs/components/accordion' && scrollY===0)
    }
  } finally {
    await Promise.all(pages.map(p=>p.close()))
  }
}

async function checkWrappedPagination(browser) {
  const slug = 'lexicon/guide/advanced/github-integration'
  const page = await open(browser,reader+'#/'+slug)
  try {
    const nav = page.getByRole('navigation',{name:'Previous and next page'})
    for (const id of ['ascii','minimalism','neon','shadcn','neubrutalism']) {
      await resize(page,1440,900)
      await select(page,id,false)
      for (const width of [680,1024]) {
        await resize(page,width,900)
        const title = slug+' '+id+' '+width
        // A full-height link can still contain a shorter painted card.
        const cards = await nav.getByRole('link').evaluateAll(links=>links.map(link=>{
          const face = [link,...link.querySelectorAll('div')].find(el=>{
            const style = getComputedStyle(el)
            return parseFloat(style.borderTopWidth)>0 || style.backgroundColor!=='rgba(0, 0, 0, 0)'
          })
          if (!face) throw new Error('Missing painted card for '+link.getAttribute('aria-label'))
          const {top,bottom} = face.getBoundingClientRect()
          return {top,bottom}
        }))
        assert.equal(cards.length,2,title)
        const [previous,next] = cards
        for (const edge of ['top','bottom']) {
          assert.ok(Math.abs(previous[edge]-next[edge])<=1,
            title+' painted '+edge+' Previous '+previous[edge]+' Next '+next[edge])
        }
      }
    }
  } finally {
    await page.close()
  }
}

async function run() {
  const browser = await chromium.launch()
  try {
    await check(browser,'jaspr/docs','arcane_jaspr_docs/arcane_jaspr_docs_web/content/docs/index.md')
    await check(browser,'lexicon/guide/basics/installation','example/content/guide/basics/installation.md')
    await checkWrappedPagination(browser)
  } finally {
    await browser.close()
  }
}
run().catch(error=>{console.error(error);process.exitCode=1})
