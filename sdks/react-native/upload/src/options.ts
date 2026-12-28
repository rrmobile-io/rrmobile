// Writes the uploader's options as the JSON the native module reads. Imports nothing but types,
// so that its tests run in Node.

import type {
  internal,
  RecordOptionsWithoutEmit,
} from "@rrmobile/react-native-record";

type NativeRecordOptions = internal.NativeRecordOptions;

/** A value of the recording's metadata (specs/api/uploader.md, "Recording metadata"). */
export type MetaValue = string | number | boolean;

export type NativeUploadOptions = {
  serverUrl: string;
  publicApiKey: string;
  meta?: Record<string, MetaValue>;
  sessionTimeout?: number;
  maxQueueBytes?: number;
  sendInterval?: number;
  maxRetryInterval?: number;
  requestTimeout?: number;
  maxRequestBytes?: number;
  maxSocketMessageBytes?: number;
  compressRequests?: boolean;
  allowedRedirects?: "any" | "sameHost" | "none";
  record: NativeRecordOptions;
};

/** The options that are numbers. The native uploader checks that each is large enough. */
const NUMBERS = [
  "sessionTimeout",
  "maxQueueBytes",
  "sendInterval",
  "maxRetryInterval",
  "requestTimeout",
  "maxRequestBytes",
  "maxSocketMessageBytes",
] as const;

/**
 * Keeps the entries of `meta` that are strings, finite numbers and booleans, and reports the
 * others (specs/platforms/react-native.md, "Uploader", rule 6).
 */
export function metaValues(
  meta: unknown,
  report: (message: string) => void,
): Record<string, MetaValue> | undefined {
  if (meta === undefined) return undefined;
  if (meta === null || typeof meta !== "object" || Array.isArray(meta)) {
    report("meta must be an object of strings, numbers and booleans.");
    return undefined;
  }
  const out: Record<string, MetaValue> = {};
  for (const [key, value] of Object.entries(meta)) {
    if (typeof value === "string" || typeof value === "boolean")
      out[key] = value;
    else if (typeof value === "number" && Number.isFinite(value))
      out[key] = value;
    else
      report(
        `The value of ${key} in meta is not a string, a finite number or a boolean, and is left out.`,
      );
  }
  return out;
}

export type UploadOptionsInput = {
  serverUrl: string;
  publicApiKey: string;
  meta?: Record<string, MetaValue>;
  sessionTimeout?: number;
  maxQueueBytes?: number;
  sendInterval?: number;
  maxRetryInterval?: number;
  requestTimeout?: number;
  maxRequestBytes?: number;
  maxSocketMessageBytes?: number;
  compressRequests?: boolean;
  allowedRedirects?: "any" | "sameHost" | "none";
  record?: RecordOptionsWithoutEmit;
};

/** The uploader's own options, checked. `record` is written by the recorder's writer. */
export function nativeUploadOptions(
  options: UploadOptionsInput,
  record: NativeRecordOptions,
  report: (message: string) => void,
): NativeUploadOptions | undefined {
  if (typeof options.serverUrl !== "string" || options.serverUrl.length === 0) {
    report("serverUrl is required, so the uploader does not start.");
    return undefined;
  }
  if (
    typeof options.publicApiKey !== "string" ||
    options.publicApiKey.length === 0
  ) {
    report("publicApiKey is required, so the uploader does not start.");
    return undefined;
  }
  const out: NativeUploadOptions = {
    serverUrl: options.serverUrl,
    publicApiKey: options.publicApiKey,
    record,
  };
  const meta = metaValues(options.meta, report);
  if (meta) out.meta = meta;
  for (const key of NUMBERS) {
    const value = options[key];
    if (value === undefined) continue;
    if (typeof value === "number" && Number.isFinite(value)) out[key] = value;
    else report(`The option ${key} must be a number; its default is used.`);
  }
  if (typeof options.compressRequests === "boolean")
    out.compressRequests = options.compressRequests;
  else if (options.compressRequests !== undefined)
    report(
      "The option compressRequests must be true or false; its default is used.",
    );
  if (options.allowedRedirects !== undefined) {
    const value = options.allowedRedirects;
    if (value === "any" || value === "sameHost" || value === "none")
      out.allowedRedirects = value;
    else
      report(
        "allowedRedirects must be 'any', 'sameHost' or 'none'; its default is used.",
      );
  }
  return out;
}
