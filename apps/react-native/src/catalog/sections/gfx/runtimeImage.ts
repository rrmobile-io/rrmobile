// Pictures the app makes while it runs (catalog row GFX-05): a PNG file built byte by byte and
// handed to Image as a data: URI, and the modules of a pattern that looks like a QR code.
// A PNG file is made of bytes, checksums and bit fields, so this file needs bitwise operators.
/* eslint-disable no-bitwise */

const crcTable = (() => {
  const table = new Uint32Array(256);
  for (let n = 0; n < 256; n++) {
    let c = n;
    for (let k = 0; k < 8; k++) {
      c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
    }
    table[n] = c >>> 0;
  }
  return table;
})();

function crc32(bytes: number[]): number {
  let c = 0xffffffff;
  for (const byte of bytes) {
    c = crcTable[(c ^ byte) & 0xff] ^ (c >>> 8);
  }
  return (c ^ 0xffffffff) >>> 0;
}

function uint32(value: number): number[] {
  return [
    (value >>> 24) & 0xff,
    (value >>> 16) & 0xff,
    (value >>> 8) & 0xff,
    value & 0xff,
  ];
}

function chunk(kind: string, data: number[]): number[] {
  const body = [...kind].map(char => char.charCodeAt(0)).concat(data);
  return uint32(data.length).concat(body, uint32(crc32(body)));
}

/**
 * Wraps bytes in a zlib stream of stored blocks. Nothing is compressed, so no deflate code is
 * needed: the picture is small.
 */
function zlibStored(data: number[]): number[] {
  const out = [0x78, 0x01];
  for (let start = 0; start < data.length || start === 0; start += 65535) {
    const block = data.slice(start, start + 65535);
    const last = start + 65535 >= data.length ? 1 : 0;
    out.push(
      last,
      block.length & 0xff,
      block.length >>> 8,
      ~block.length & 0xff,
      (~block.length >>> 8) & 0xff,
    );
    for (const byte of block) {
      out.push(byte);
    }
  }
  let a = 1;
  let b = 0;
  for (const byte of data) {
    a = (a + byte) % 65521;
    b = (b + a) % 65521;
  }
  return out.concat(uint32(((b << 16) | a) >>> 0));
}

const base64Alphabet =
  'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';

function base64(bytes: number[]): string {
  let out = '';
  for (let i = 0; i < bytes.length; i += 3) {
    const n =
      (bytes[i] << 16) | ((bytes[i + 1] ?? 0) << 8) | (bytes[i + 2] ?? 0);
    out += base64Alphabet[(n >>> 18) & 63] + base64Alphabet[(n >>> 12) & 63];
    out += i + 1 < bytes.length ? base64Alphabet[(n >>> 6) & 63] : '=';
    out += i + 2 < bytes.length ? base64Alphabet[n & 63] : '=';
  }
  return out;
}

type RGB = [number, number, number];

/** A PNG of the given size, as a data: URI. */
export function pngDataURI(
  width: number,
  height: number,
  pixel: (x: number, y: number) => RGB,
): string {
  const raw: number[] = [];
  for (let y = 0; y < height; y++) {
    raw.push(0);
    for (let x = 0; x < width; x++) {
      raw.push(...pixel(x, y));
    }
  }
  const header = uint32(width).concat(uint32(height), [8, 2, 0, 0, 0]);
  const file = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a].concat(
    chunk('IHDR', header),
    chunk('IDAT', zlibStored(raw)),
    chunk('IEND', []),
  );
  return `data:image/png;base64,${base64(file)}`;
}

/** A small random number maker that gives the same numbers for the same seed. */
function seeded(seed: number): () => number {
  let state = seed >>> 0;
  return () => {
    state = (state + 0x6d2b79f5) >>> 0;
    let t = state;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

/** Stripes in two colors that the seed picks, 24 by 24 pixels. */
export function ticketPNG(seed: number): string {
  const random = seeded(seed);
  const pick = (): RGB => [
    Math.floor(random() * 200) + 30,
    Math.floor(random() * 200) + 30,
    Math.floor(random() * 200) + 30,
  ];
  const first = pick();
  const second = pick();
  return pngDataURI(24, 24, (x, y) =>
    Math.floor((x + y) / 4) % 2 === 0 ? first : second,
  );
}

export const codeSize = 25;

/**
 * The dark modules of a pattern that looks like a QR code: the three finder squares, and
 * modules the seed picks. It encodes nothing.
 */
export function fakeCode(seed: number): boolean[][] {
  const random = seeded(seed * 7919);
  const grid: boolean[][] = [];
  for (let y = 0; y < codeSize; y++) {
    const row: boolean[] = [];
    for (let x = 0; x < codeSize; x++) {
      row.push(random() < 0.48);
    }
    grid.push(row);
  }
  const finder = (left: number, top: number) => {
    for (let y = -1; y <= 7; y++) {
      for (let x = -1; x <= 7; x++) {
        const gx = left + x;
        const gy = top + y;
        if (gx < 0 || gy < 0 || gx >= codeSize || gy >= codeSize) {
          continue;
        }
        const ring = Math.max(Math.abs(x - 3), Math.abs(y - 3));
        grid[gy][gx] = ring !== 2 && ring !== 4;
      }
    }
  };
  finder(0, 0);
  finder(codeSize - 7, 0);
  finder(0, codeSize - 7);
  return grid;
}
