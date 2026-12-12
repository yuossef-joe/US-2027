/**
 * Photos are resized in the browser before upload: longest side 1600px,
 * WebP at quality 0.8 (~150–300 KB). The phone app never needs more.
 */
export const MAX_SIDE = 1600

export async function toWebp(file: File, maxSide = MAX_SIDE, quality = 0.8): Promise<Blob> {
  // `from-image` applies the EXIF rotation, so portrait phone photos stay upright.
  const bitmap = await createImageBitmap(file, { imageOrientation: 'from-image' })
  const scale = Math.min(1, maxSide / Math.max(bitmap.width, bitmap.height))
  const w = Math.round(bitmap.width * scale)
  const h = Math.round(bitmap.height * scale)

  const canvas = document.createElement('canvas')
  canvas.width = w
  canvas.height = h
  const ctx = canvas.getContext('2d')
  if (!ctx) throw new Error('Canvas is not available in this browser.')
  ctx.imageSmoothingQuality = 'high'
  ctx.drawImage(bitmap, 0, 0, w, h)
  bitmap.close()

  const blob = await new Promise<Blob | null>((resolve) => canvas.toBlob(resolve, 'image/webp', quality))
  if (!blob) throw new Error('Could not convert the photo.')
  return blob
}

/**
 * The date a photo was taken, from its EXIF data (JPEG only), falling back
 * to the file's modified date. Returned as YYYY-MM-DD.
 */
export async function photoDate(file: File): Promise<string> {
  const exif = await readExifDate(file).catch(() => null)
  const d = exif ?? new Date(file.lastModified)
  return toIsoDate(d)
}

export function toIsoDate(d: Date): string {
  const y = d.getFullYear()
  const m = String(d.getMonth() + 1).padStart(2, '0')
  const day = String(d.getDate()).padStart(2, '0')
  return `${y}-${m}-${day}`
}

/** Minimal EXIF reader: finds DateTimeOriginal (0x9003) or DateTime (0x0132). */
async function readExifDate(file: File): Promise<Date | null> {
  if (!/jpe?g$/i.test(file.type) && !/\.jpe?g$/i.test(file.name)) return null
  const view = new DataView(await file.slice(0, 256 * 1024).arrayBuffer())
  if (view.getUint16(0) !== 0xffd8) return null

  let offset = 2
  while (offset + 4 < view.byteLength) {
    const marker = view.getUint16(offset)
    const size = view.getUint16(offset + 2)
    if (marker === 0xffe1 && view.getUint32(offset + 4) === 0x45786966) {
      return parseTiff(view, offset + 10)
    }
    if ((marker & 0xff00) !== 0xff00) return null
    offset += 2 + size
  }
  return null
}

function parseTiff(view: DataView, start: number): Date | null {
  const little = view.getUint16(start) === 0x4949
  const u16 = (o: number) => view.getUint16(start + o, little)
  const u32 = (o: number) => view.getUint32(start + o, little)

  const readAscii = (o: number, len: number) => {
    let s = ''
    for (let i = 0; i < len - 1; i++) s += String.fromCharCode(view.getUint8(start + o + i))
    return s
  }
  const scanIfd = (ifd: number, tags: number[]): Record<number, number> => {
    const found: Record<number, number> = {}
    const count = u16(ifd)
    for (let i = 0; i < count; i++) {
      const entry = ifd + 2 + i * 12
      const tag = u16(entry)
      if (tags.includes(tag)) found[tag] = entry
    }
    return found
  }

  const ifd0 = u32(4)
  const top = scanIfd(ifd0, [0x8769, 0x0132])
  let raw: string | null = null
  if (top[0x8769] !== undefined) {
    const exifIfd = u32(top[0x8769] + 8)
    const sub = scanIfd(exifIfd, [0x9003])
    if (sub[0x9003] !== undefined) raw = readAscii(u32(sub[0x9003] + 8), u32(sub[0x9003] + 4))
  }
  if (!raw && top[0x0132] !== undefined) raw = readAscii(u32(top[0x0132] + 8), u32(top[0x0132] + 4))
  if (!raw) return null

  const m = raw.match(/^(\d{4}):(\d{2}):(\d{2})/)
  if (!m) return null
  const d = new Date(Number(m[1]), Number(m[2]) - 1, Number(m[3]))
  return Number.isNaN(d.getTime()) ? null : d
}
