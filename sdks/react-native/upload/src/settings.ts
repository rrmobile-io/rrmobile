// Options from data (specs/api/uploader.md, "Options from data"). It gets the recorder's reader handed
// to it and imports nothing but types, so that its tests run in Node without React Native.

import type { internal } from "@rrmobile/react-native-record";
import type { UploadOptionsInput } from "./options";

/** What only the app sets, on any platform: where recordings go, code, and what says which app it is. */
const APP_ONLY = ["serverUrl", "publicApiKey", "emit", "domain", "visitor"];

/** The uploader's options that settings hold, over the app's own. A new option that is data gets its line here. */
export function uploadSettings<T extends UploadOptionsInput>(
  settings: internal.SettingsReader,
  base: T,
  {
    changed,
    recordSettings,
  }: Pick<typeof internal, "changed" | "recordSettings">,
): T {
  const meta = settings.inner("meta");
  const record = settings.inner("record");
  const changes: Partial<UploadOptionsInput> = {
    meta: meta && { ...base.meta, ...meta.metadata() },
    sessionTimeout: settings.number("sessionTimeout"),
    maxQueueBytes: settings.number("maxQueueBytes"),
    sendInterval: settings.number("sendInterval"),
    maxRetryInterval: settings.number("maxRetryInterval"),
    requestTimeout: settings.number("requestTimeout"),
    maxRequestBytes: settings.number("maxRequestBytes"),
    maxSocketMessageBytes: settings.number("maxSocketMessageBytes"),
    compressRequests: settings.boolean("compressRequests"),
    allowedRedirects: settings.word("allowedRedirects", [
      "any",
      "sameHost",
      "none",
    ]),
    record: record && recordSettings(record, base.record ?? {}),
  };
  settings.reportOthers(APP_ONLY);
  return changed<UploadOptionsInput>(base, changes) as T;
}
