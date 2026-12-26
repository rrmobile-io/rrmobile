import { report } from "./session";
import { applySettings, recordSettings } from "./settings";
import type {
  RecordOptions as Options,
  RecordOptionsWithoutEmit,
} from "./types";

export type RecordOptions = Options;

export const RecordOptions = {
  /**
   * `base` with the options that `settings` hold, which an app can load from somewhere and so change
   * without a release: the text of a JSON object, or an object, with the names and values of
   * specs/api/options.md. What the settings do not hold stays as it is in `base`. Options that are code,
   * such as `emit` and `errorHandler`, are set in `base` only. It never throws: a setting that cannot be
   * used is left out and reported to the `errorHandler` of `base`.
   */
  from<T extends RecordOptionsWithoutEmit>(
    settings: string | object,
    base: T,
  ): T {
    return applySettings(
      settings,
      base,
      (message) => report(base.errorHandler, message),
      (reader) => recordSettings(reader, base),
    );
  },
};
