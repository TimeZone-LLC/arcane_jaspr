// node hourglass.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const {chromium} = require('playwright')
const {open,select,reader,colorScheme} = require('./style_pages.cjs')

function originals(scale) {
  return ['gif','apng'].map(format=>{
    const ext = format==='gif'?'gif':'png'
    const file = path.join(__dirname,'../../../assets/loaders',format,
      'win98-hourglass_win98_'+scale+'x.'+ext)
    return {type:'image/'+ext,data:fs.readFileSync(file).toString('base64')}
  })
}

// Capture the browser's actual image-set selection. Copy each frame's
// computed background into a single row to avoid 15 separate screenshots.
function sample(el) {
  const style = getComputedStyle(el)
  const animation = el.getAnimations().find(a=>a.animationName==='meter-glass')
  if (!animation || animation.playState!=='running') throw Error('Missing hourglass animation')
  animation.pause()
  const timing = animation.effect.getTiming()
  const keys = animation.effect.getKeyframes()
  if (timing.iterations!==Infinity || keys.length!==16) throw Error('Expected 15 looping frames')
  const row = document.createElement('div')
  row.id = 'hourglass-samples'
  row.style.cssText = 'position:fixed;top:0;left:0;z-index:2147483647;display:flex;background:#ff00ff'
  const starts = keys.map(k=>k.computedOffset*timing.duration)
  for (let i=0;i<keys.length-1;i++) {
    if (keys[i].easing!=='steps(1)') throw Error('Non-discrete movement at frame '+i)
    animation.currentTime = (starts[i]+starts[i+1])/2
    const frame = document.createElement('div')
    for (const key of ['width','height','backgroundImage','backgroundSize',
                       'backgroundPosition','backgroundRepeat','imageRendering'])
      frame.style[key] = style[key]
    row.append(frame)
  }
  animation.currentTime = timing.duration
  if (parseFloat(style.backgroundPositionX)!==0) throw Error('Loop boundary')
  document.body.append(row)
  return starts
}

// GIF and APNG have separate clocks. Decode both explicitly instead of
// relying on animation synchronization or wall-clock screenshot timing.
async function compare({png,originals,starts,scale}) {
  const bytes = data=>Uint8Array.from(atob(data),x=>x.charCodeAt(0))
  const strip = await createImageBitmap(new Blob([bytes(png)],{type:'image/png'}))
  const side = 26*scale
  if (strip.width!==side*15 || strip.height!==side) throw Error('Unexpected strip size '+strip.width+'x'+strip.height+' at '+scale+'x')
  const ctx = new OffscreenCanvas(side,side).getContext('2d',{willReadFrequently:true})
  function pixels(image,x=0) {
    ctx.fillStyle = '#ff00ff'
    ctx.fillRect(0,0,side,side)
    ctx.drawImage(image,x,0)
    return new Uint32Array(ctx.getImageData(0,0,side,side).data.buffer)
  }
  for (const {type,data} of originals) {
    const decoder = new ImageDecoder({type,data:bytes(data)})
    await decoder.tracks.ready
    const track = decoder.tracks.selectedTrack
    if (!track.animated || track.repetitionCount!==Infinity || track.frameCount!==15)
      throw Error(type+' must loop 15 frames')
    let elapsed = 0
    for (let i=0;i<track.frameCount;i++) {
      const {image} = await decoder.decode({frameIndex:i})
      if (Math.abs(starts[i]-elapsed)>.001) throw Error(type+' timing at frame '+i)
      const reference = pixels(image)
      const rendered = pixels(strip,-side*i)
      const index = rendered.findIndex((pixel,j)=>pixel!==reference[j])
      if (index!==-1) throw Error(type+' '+scale+'x frame '+i+' differs at pixel '+index)
      elapsed += image.duration/1000
      image.close()
    }
    decoder.close()
    if (elapsed!==4650 || starts.at(-1)!==elapsed) throw Error(type+' loop boundary '+elapsed+'ms')
  }
  strip.close()
}

async function main() {
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  try {
    for (const component of ['spinner','progress']) {
      const page = await open(browser,reader+'#/jaspr/docs/components/'+component,{animate:true})
      await select(page,'win95',false)
      const loader = page.locator('[aria-label=Article] [data-spinner=win95]')
      await loader.scrollIntoViewIfNeeded()
      await page.locator('[data-spinner=win95][data-motion-visible]').waitFor()
      const client = await page.context().newCDPSession(page)
      for (const scale of [1,2,3]) {
        await client.send('Emulation.setDeviceMetricsOverride',
          {...page.viewportSize(),deviceScaleFactor:scale,mobile:false})
        const starts = await loader.evaluate(sample)
        const row = page.locator('#hourglass-samples')
        // Playwright's element screenshot uses the context's original density.
        // Read the actual display pixels after each emulated density change.
        const clip = await row.evaluate(el=>({
          x:scrollX,y:scrollY,width:el.offsetWidth,height:el.offsetHeight,scale:1,
        }))
        const {data:png} = await client.send('Page.captureScreenshot',{format:'png',clip})
        await page.evaluate(compare,{png,starts,scale,originals:originals(scale)})
        await row.evaluate(el=>el.remove())
        await loader.evaluate(el=>el.getAnimations()[0].play())
        console.log(component,colorScheme,scale+'x','all 15 GIF and APNG frames and timings match')
      }
      await page.emulateMedia({reducedMotion:'reduce'})
      assert.deepEqual(await loader.evaluate(el=>[
        el.getAnimations().length,parseFloat(getComputedStyle(el).backgroundPositionX),
      ]),[0,0])
      await page.close()
    }
  } finally {
    await browser.close()
  }
}
main().catch(error=>{console.error(error);process.exitCode=1})
