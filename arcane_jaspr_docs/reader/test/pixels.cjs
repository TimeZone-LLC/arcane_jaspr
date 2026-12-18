// Byte equality is the fast path. Different PNG encodings can contain the
// same pixels, so compare decoded RGBA bytes before reporting a regression.
async function difference(canvasPage, [master,preview]) {
  if (master.equals(preview)) return null
  return canvasPage.evaluate(async data => {
    async function decode(png) {
      const image = await createImageBitmap(await (await fetch('data:image/png;base64,' + png)).blob())
      const canvas = new OffscreenCanvas(image.width,image.height)
      const ctx = canvas.getContext('2d')
      ctx.drawImage(image,0,0)
      return ctx.getImageData(0,0,image.width,image.height)
    }
    const [a,b] = await Promise.all(data.map(decode))
    if (a.width !== b.width || a.height !== b.height) return {original:[a.width,a.height],reader:[b.width,b.height]}
    let pixels = 0, left = a.width, right = 0, top = a.height, bottom = 0
    const first = new Uint32Array(a.data.buffer), second = new Uint32Array(b.data.buffer)
    for (let i = 0; i < first.length; i++) {
      if (first[i] === second[i]) continue
      pixels++
      const x = i % a.width, y = Math.floor(i/a.width)
      left = Math.min(left,x)
      right = Math.max(right,x)
      top = Math.min(top,y)
      bottom = Math.max(bottom,y)
    }
    return pixels ? {pixels,left,top,right,bottom} : null
  },[master.toString('base64'),preview.toString('base64')])
}

module.exports = {difference}
