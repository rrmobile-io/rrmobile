// The body of an ingest request, which may come compressed with gzip.

import { promisify } from "node:util";
import { gunzip } from "node:zlib";

/** The most a request may hold. A compressed one counts as it is after it is unpacked. */
const MAX_BODY_BYTES = 32 * 1024 * 1024;

const unpack = promisify(gunzip);

export type Body = { bytes: Buffer } | { status: number; error: string };

const tooLarge = {
  status: 413,
  error: "The request is larger than 32 MB.",
};

/** Reads the body, or says with which status and why it is refused. */
export async function readBody(request: Request): Promise<Body> {
  const encoding =
    request.headers.get("content-encoding")?.trim().toLowerCase() || "identity";
  if (encoding !== "identity" && encoding !== "gzip") {
    return {
      status: 415,
      error: `The service reads a request compressed with gzip, or not compressed, and not with "${encoding}".`,
    };
  }
  if (Number(request.headers.get("content-length")) > MAX_BODY_BYTES)
    return tooLarge;
  let bytes: Buffer = Buffer.from(await request.arrayBuffer());
  if (encoding === "gzip") {
    try {
      // It stops as soon as there is more, so a small request cannot fill the memory.
      bytes = await unpack(bytes, { maxOutputLength: MAX_BODY_BYTES });
    } catch (error) {
      return (error as NodeJS.ErrnoException).code === "ERR_BUFFER_TOO_LARGE"
        ? tooLarge
        : { status: 400, error: "The request is not valid gzip." };
    }
  }
  return bytes.byteLength > MAX_BODY_BYTES ? tooLarge : { bytes };
}
