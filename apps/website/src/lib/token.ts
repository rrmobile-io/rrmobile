/**
 * A demo token: 32 hex characters (128 bits) from the browser's random source.
 * It is the only key to the visitor's replay, so it stays in the page's memory:
 * never in the page's address, in storage or in a log.
 */
export function makeToken(): string {
  const bytes = crypto.getRandomValues(new Uint8Array(16))
  return Array.from(bytes, (byte) => byte.toString(16).padStart(2, '0')).join('')
}
