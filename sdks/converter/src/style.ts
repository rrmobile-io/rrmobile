// Wireframe style -> CSS, as the table in specs/format/rrweb-mapping.md says.
// Every value is checked before it is written, so a recording cannot put
// CSS of its own into the replay.

import type { Gradient, Shadow, Wireframe, WireframeStyle } from './types.ts'

const COLOR = /^#(?:[0-9a-f]{6}|[0-9a-f]{8})$/i
const GENERIC_FONTS = new Set(['sans-serif', 'serif', 'monospace', 'cursive'])
const TEXT_ALIGN = new Set(['left', 'center', 'right', 'justify'])
const TEXT_DECORATION = new Set(['underline', 'line-through'])

export const isNumber = (value: unknown): value is number =>
  typeof value === 'number' && Number.isFinite(value)

/** A number as CSS writes it: two decimals at most, no trailing zeros. */
export function num(value: number): string {
  const rounded = Math.round(value * 100) / 100
  return String(Object.is(rounded, -0) ? 0 : rounded)
}

const px = (value: number) => `${num(value)}px`

export function color(value: unknown): string | null {
  return typeof value === 'string' && COLOR.test(value) ? value.toLowerCase() : null
}

/** Which font the device drew each font family with: `fonts` of the meta event. */
export type FontTable = Readonly<Record<string, string>>

const NO_FONTS: FontTable = {}

function fontName(value: unknown): string | null {
  if (typeof value !== 'string') return null
  const name = value.replace(/["'\\;{}<>\n\r]/g, '').trim()
  return name && name.length <= 100 ? name : null
}

/** The `fonts` of a meta event, with everything left out that is not a font family and a usable name. */
export function fontTable(value: unknown): FontTable {
  const table: Record<string, string> = {}
  if (!value || typeof value !== 'object') return table
  for (const [family, font] of Object.entries(value as Record<string, unknown>)) {
    const name = fontName(font)
    if (GENERIC_FONTS.has(family) && name && !GENERIC_FONTS.has(name)) table[family] = name
  }
  return table
}

/** A font family as CSS: the font the device drew it with, when the recording names it, then the family. */
export function familyCss(family: string, fonts: FontTable): string {
  const font = fonts[family]
  return font ? `"${font}", ${family}` : family
}

function fontFamily(value: unknown, fonts: FontTable): string | null {
  const name = fontName(value)
  if (!name) return null
  if (GENERIC_FONTS.has(name)) return familyCss(name, fonts)
  return `"${name}", ${familyCss('sans-serif', fonts)}`
}

function borderRadius(value: unknown): string | null {
  if (isNumber(value)) return value > 0 ? px(value) : null
  if (Array.isArray(value) && value.length === 4 && value.every(isNumber)) {
    return value.some((v) => v > 0) ? value.map((v) => px(Math.max(0, v))).join(' ') : null
  }
  return null
}

function gradientStops(gradient: Gradient, position: (offset: number) => string): string | null {
  const stops = Array.isArray(gradient.stops) ? gradient.stops : []
  const parts: string[] = []
  for (const stop of stops) {
    const stopColor = color(stop?.color)
    if (!stopColor || !isNumber(stop?.offset)) return null
    parts.push(`${stopColor} ${position(Math.min(1, Math.max(0, stop.offset)))}`)
  }
  return parts.length >= 2 ? parts.join(', ') : null
}

function point(value: unknown): [number, number] | null {
  if (!Array.isArray(value) || value.length !== 2) return null
  const [x, y] = value as unknown[]
  return isNumber(x) && isNumber(y) ? [x, y] : null
}

/**
 * A linear gradient from one point of the box to another. CSS draws a linear
 * gradient along a line through the middle of the box, whose length depends
 * on the angle, so the stops are moved to where `from` and `to` fall on it.
 */
function linearGradient(gradient: Gradient, width: number, height: number): string | null {
  const from = point(gradient.from)
  const to = point(gradient.to)
  if (!from || !to) return null
  const ax = from[0] * width
  const ay = from[1] * height
  const dx = to[0] * width - ax
  const dy = to[1] * height - ay
  const length = Math.hypot(dx, dy)
  if (!length) return null
  const ux = dx / length
  const uy = dy / length
  const angle = (Math.atan2(ux, -uy) * 180) / Math.PI
  const line = Math.abs(width * ux) + Math.abs(height * uy)
  if (!line) return null
  const start = ((ax - width / 2) * ux + (ay - height / 2) * uy + line / 2) / line
  const span = length / line
  const stops = gradientStops(gradient, (offset) => `${num((start + offset * span) * 100)}%`)
  return stops ? `linear-gradient(${num(angle)}deg, ${stops})` : null
}

/** A gradient as a CSS image over a box of this size. */
function gradientImage(gradient: unknown, box: { width?: unknown; height?: unknown }): string | null {
  if (!gradient || typeof gradient !== 'object') return null
  const g = gradient as Gradient
  const width = isNumber(box.width) ? box.width : 0
  const height = isNumber(box.height) ? box.height : 0
  return g.type === 'linear' ? linearGradient(g, width, height)
    : g.type === 'radial' ? radialGradient(g)
    : null
}

/** The first color of a gradient, for where it cannot be drawn. */
function firstStopColor(gradient: unknown): string | null {
  if (!gradient || typeof gradient !== 'object') return null
  const stops = (gradient as Gradient).stops
  return Array.isArray(stops) ? color(stops[0]?.color) : null
}

function radialGradient(gradient: Gradient): string | null {
  const center = point(gradient.center)
  if (!center) return null
  const size = isNumber(gradient.radius) && gradient.radius > 0 ? `circle ${px(gradient.radius)}` : 'circle farthest-corner'
  const stops = gradientStops(gradient, (offset) => `${num(offset * 100)}%`)
  return stops ? `radial-gradient(${size} at ${num(center[0] * 100)}% ${num(center[1] * 100)}%, ${stops})` : null
}

/** A shadow as CSS writes it, for `box-shadow` and for `text-shadow`. */
function shadowCss(shadow: unknown): string | null {
  if (!shadow || typeof shadow !== 'object') return null
  const { color: shadowColor, offsetX, offsetY, blur } = shadow as Shadow
  const written = color(shadowColor)
  if (!written) return null
  const x = isNumber(offsetX) ? offsetX : 0
  const y = isNumber(offsetY) ? offsetY : 0
  return `${px(x)} ${px(y)} ${px(isNumber(blur) ? Math.max(0, blur) : 0)} ${written}`
}

function boxShadow(style: WireframeStyle): string | null {
  if (style.shadow && typeof style.shadow === 'object') return shadowCss(style.shadow)
  // The platform told the SDK only how far the view is raised. The converter
  // chooses a shadow for that height; it will not match the device exactly.
  if (isNumber(style.elevation) && style.elevation > 0) {
    const e = style.elevation
    return `0 ${px(e * 0.5)} ${px(e * 1.5)} rgba(0, 0, 0, 0.2), 0 0 ${px(Math.max(1, e * 0.25))} rgba(0, 0, 0, 0.12)`
  }
  return null
}

function transform(style: WireframeStyle, out: string[]): void {
  const t = style.transform
  if (!t || typeof t !== 'object') return
  const parts: string[] = []
  if (isNumber(t.rotation) && t.rotation !== 0) parts.push(`rotate(${num(t.rotation)}deg)`)
  const sx = isNumber(t.scaleX) ? t.scaleX : 1
  const sy = isNumber(t.scaleY) ? t.scaleY : 1
  if (sx !== 1 || sy !== 1) parts.push(`scale(${num(sx)}, ${num(sy)})`)
  if (!parts.length) return
  const ox = isNumber(t.originX) ? t.originX : 0.5
  const oy = isNumber(t.originY) ? t.originY : 0.5
  out.push(`transform: ${parts.join(' ')}`)
  if (ox !== 0.5 || oy !== 0.5) out.push(`transform-origin: ${num(ox * 100)}% ${num(oy * 100)}%`)
}

/** How wide the wireframe's border is. Children are moved back by this much. */
export function borderWidthOf(wireframe: Wireframe): number {
  const width = wireframe.style?.borderWidth
  return isNumber(width) && width > 0 ? width : 0
}

/**
 * Position and size. A child is placed inside its parent's element, and CSS
 * measures that from the inside of the parent's border, so the parent's
 * border width is taken off again.
 */
export function boxDeclarations(wireframe: Wireframe, parentBorderWidth: number, isRoot: boolean): string[] {
  const out: string[] = []
  if (!isRoot) {
    out.push(`left: ${px((isNumber(wireframe.x) ? wireframe.x : 0) - parentBorderWidth)}`)
    out.push(`top: ${px((isNumber(wireframe.y) ? wireframe.y : 0) - parentBorderWidth)}`)
  }
  out.push(`width: ${px(Math.max(0, isNumber(wireframe.width) ? wireframe.width : 0))}`)
  out.push(`height: ${px(Math.max(0, isNumber(wireframe.height) ? wireframe.height : 0))}`)
  return out
}

/**
 * How far past its left and right edges a text with `clip` is cut, in percent of its width, and
 * at most half an em (specs/format/rrweb-mapping.md#text). Roboto in the browser draws a line
 * up to about 3% wider than Android draws it. The limit keeps a long line that the device did
 * cut from showing much more than it showed.
 */
const TEXT_CLIP_ALLOWANCE = 5

/** The style properties every wireframe can have. */
export function surfaceDeclarations(wireframe: Wireframe, scrolls: boolean): string[] {
  const style = wireframe.style ?? {}
  const out: string[] = []
  const background = color(style.backgroundColor)
  if (background) out.push(`background-color: ${background}`)
  const image = gradientImage(style.backgroundGradient, wireframe)
  if (image) out.push(`background-image: ${image}`)
  if (isNumber(style.opacity) && style.opacity < 1) out.push(`opacity: ${num(Math.max(0, style.opacity))}`)
  const border = borderWidthOf(wireframe)
  if (border) {
    out.push(`border-width: ${px(border)}`)
    const borderColor = color(style.borderColor)
    if (borderColor) out.push(`border-color: ${borderColor}`)
  }
  const radius = borderRadius(style.borderRadius)
  if (radius) out.push(`border-radius: ${radius}`)
  if (style.clip === true && wireframe.type === 'text') {
    // The replay's font can draw a line a little wider than the device's did, and the device
    // put its last letter inside the box. The letters are cut a little past the sides.
    out.push(`clip-path: inset(0 max(-${TEXT_CLIP_ALLOWANCE}%, -0.5em)${radius ? ` round ${radius}` : ''})`)
  } else if (style.clip === true || scrolls) out.push('overflow: hidden')
  const shadow = boxShadow(style)
  if (shadow) out.push(`box-shadow: ${shadow}`)
  // The format's number is twice the standard deviation, as a shadow's is. CSS `blur()` takes the standard deviation.
  if (isNumber(style.backdropBlur) && style.backdropBlur > 0) {
    const blur = `blur(${px(style.backdropBlur / 2)})`
    out.push(`-webkit-backdrop-filter: ${blur}`, `backdrop-filter: ${blur}`)
  }
  if (isNumber(style.blur) && style.blur > 0) out.push(`filter: blur(${px(style.blur / 2)})`)
  transform(style, out)
  return out
}

/** The style properties of text and inputs. Also used for a span, which may add a background. */
/**
 * @param fill the text's box, when the letters may be filled with the text's
 *   `colorGradient`. Without it a gradient is drawn as its first color.
 */
export function textDeclarations(
  style: WireframeStyle | undefined,
  withBackground = false,
  fonts: FontTable = NO_FONTS,
  fill?: { width?: unknown; height?: unknown },
): string[] {
  const out: string[] = []
  if (!style || typeof style !== 'object') return out
  const textColor = color(style.color) ?? firstStopColor(style.colorGradient)
  if (textColor) out.push(`color: ${textColor}`)
  const letters = fill ? gradientImage(style.colorGradient, fill) : null
  if (letters) {
    // The box's background is drawn only where the letters are. The color stays for lines drawn on the text.
    out.push(`background-image: ${letters}`, '-webkit-background-clip: text', 'background-clip: text', '-webkit-text-fill-color: transparent')
  }
  if (isNumber(style.fontSize) && style.fontSize > 0) out.push(`font-size: ${px(style.fontSize)}`)
  if (isNumber(style.fontWeight) && style.fontWeight >= 1 && style.fontWeight <= 1000)
    out.push(`font-weight: ${num(style.fontWeight)}`)
  if (style.fontStyle === 'italic') out.push('font-style: italic')
  const family = fontFamily(style.fontFamily, fonts)
  if (family) out.push(`font-family: ${family}`)
  if (typeof style.textAlign === 'string' && TEXT_ALIGN.has(style.textAlign)) out.push(`text-align: ${style.textAlign}`)
  if (isNumber(style.lineHeight) && style.lineHeight > 0) out.push(`line-height: ${px(style.lineHeight)}`)
  if (isNumber(style.letterSpacing) && style.letterSpacing !== 0) out.push(`letter-spacing: ${px(style.letterSpacing)}`)
  if (typeof style.textDecoration === 'string') {
    const lines = style.textDecoration.split(/\s+/).filter((line) => TEXT_DECORATION.has(line))
    if (lines.length) out.push(`text-decoration: ${[...new Set(lines)].join(' ')}`)
  }
  const textShadow = shadowCss(style.textShadow)
  if (textShadow) out.push(`text-shadow: ${textShadow}`)
  if (withBackground) {
    const background = color(style.backgroundColor)
    if (background) out.push(`background-color: ${background}`)
  }
  return out
}

export const css = (declarations: string[]): string => declarations.join('; ')
