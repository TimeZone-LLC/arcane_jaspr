// node dialog_panels.cjs [original-root] [reader-root] [--dark] [--webkit]
const assert = require('node:assert/strict')
const {chromium, webkit} = require('playwright')
const {open, original, reader, themes, colorScheme, resize, select} = require('./style_pages.cjs')
const engine = process.argv.includes('--webkit') ? webkit : chromium
const demos = [
  ['dialog', 'Open dialog', 'Apply changes to your current workspace?', 'Apply'],
  ['alert-dialog', 'Show alert', 'This alert has one dismissal action.', 'Understood'],
  ['alert-dialog', 'Confirm action', 'Confirm or cancel this demonstration action.', 'Save example'],
  ['sheet', 'Open sheet', 'Sheet content'],
  ['drawer', 'Open drawer', 'Drawer content', 'Close'],
]

function measure(panel, message) {
  // The alert text is a block in the reference and a span in the reader.
  // Read the text node's own style so inherited wrapper styles cannot hide a mismatch.
  const walker = document.createTreeWalker(panel,NodeFilter.SHOW_TEXT)
  while (walker.nextNode()) {
    const node = walker.currentNode
    if (node.data.trim() !== message) continue
    const font = getComputedStyle(node.parentElement)
    const range = document.createRange()
    range.selectNodeContents(node)
    const body = range.getBoundingClientRect()
    const box = panel.getBoundingClientRect()
    const fits = r => r.left>=box.left-1 && r.top>=box.top-1 && r.right<=box.right+1 && r.bottom<=box.bottom+1
    return {
      width:box.width, height:box.height, font:parseFloat(font.fontSize), line:parseFloat(font.lineHeight),
      body:body.height,
      visible:box.top>=-1 && box.left>=-1 && box.bottom<=innerHeight+1 && box.right<=innerWidth+1,
      overflow:panel.scrollWidth>panel.clientWidth+1 || panel.scrollHeight>panel.clientHeight+1 ||
        !fits(body) || [...panel.querySelectorAll('button')].some(button=>!fits(button.getBoundingClientRect())),
    }
  }
  throw Error('Missing dialog body: '+message)
}

async function inspect(page, source, demo, width, height) {
  const [,name,message,action] = demo
  await resize(page,width,height)
  const scope = page.locator(source ? '.kb-style-slot-active .arcane-demo-preview-scope' :
    '[aria-label=Article] .arcane-ui').first()
  const trigger = scope.getByText(name,{exact:true})
  const panel = page.locator(source ? '[role=dialog]:visible,[role=alertdialog]:visible' : 'dialog[open]')
    .filter({hasText:message}).last()
  await trigger.click()
  await panel.waitFor()
  await resize(page,width,height)
  const result = await panel.evaluate(measure,message)
  await page.keyboard.press('Escape')
  await panel.waitFor({state:'hidden'})
  if (!source) {
    if (name==='Confirm action') assert.match(await scope.innerText(),/Action cancelled\./)
    await trigger.press('Enter')
    await panel.waitFor()
    if (action) {
      const button = panel.getByRole('button',{name:action,exact:true})
      if (width===1440) await button.press('Enter')
      else await button.click()
    } else {
      await page.keyboard.press('Escape')
    }
    await panel.waitFor({state:'hidden'})
    if (name==='Confirm action') assert.match(await scope.innerText(),/Example saved\./)
  }
  return result
}

async function compare(browser,demo,failures) {
  const [slug,name] = demo
  const route = 'docs/components/'+slug
  const pages = await Promise.all([open(browser,original+route+'/'),open(browser,reader+'#/jaspr/'+route)])
  try {
    for (const theme of Object.keys(themes)) {
      await Promise.all(pages.map(async(page,i)=>{
        page.setDefaultTimeout(5000)
        await resize(page,1440,920)
        await select(page,theme,i===0)
      }))
      for (const [width,height] of [[1440,920],[375,812]]) {
        const label = [name,theme,width,colorScheme].join(' ')
        const [before,after] = await Promise.all(pages.map((page,i)=>inspect(page,i===0,demo,width,height)))
        // The original modern drawers stop at the demo's 180px container.
        // Win95 and Neon retain the desktop drawer width on smaller screens.
        if (slug==='drawer') {
          if (theme==='minimalism' || theme==='shadcn') before.height = height
          before.width = Math.min(before.width,width)
        }
        for (const field of ['width','height','font','line','body']) {
          const tolerance = field==='font' ? 0.01 : field==='line' ? 0.1 : 1
          if (!(Math.abs(before[field]-after[field])<=tolerance)) {
            failures.push(label+' '+field+' expected '+before[field]+', got '+after[field])
          }
        }
        if (!after.visible || after.overflow) failures.push(label+' bounds '+JSON.stringify(after))
      }
    }
  } finally {
    await Promise.all(pages.map(page=>page.close()))
  }
}

async function main() {
  const browser = await engine.launch()
  const failures = []
  try {
    for (const demo of demos) await compare(browser,demo,failures)
    assert.equal(failures.length,0,failures.join('\n'))
    console.log(engine.name(),colorScheme,'70 dialog, alert, confirmation, sheet and drawer checks passed')
  } finally {
    await browser.close()
  }
}
main().catch(error=>{console.error(error);process.exitCode=1})
