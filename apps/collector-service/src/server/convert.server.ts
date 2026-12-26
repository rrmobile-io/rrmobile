// Runs the converter from sdks/convert over a stored recording, unless its
// events are rrweb's already.

import { Converter, ConvertError } from "@rrmobile/convert";
import type { ConvertOptions } from "@rrmobile/convert";

import type { ConverterWarning, RecordedEvent, Replay } from "../lib/types.ts";

const MAX_WARNINGS = 200;

/** The uploader's own events. They are metadata about the recording and are kept out of the replay. */
export function isUploaderEvent(event: RecordedEvent): boolean {
  if (event.type !== 5) return false;
  const tag = (event.data as { tag?: unknown } | null)?.tag;
  return tag === "recording-meta" || tag === "pageview-meta";
}

const META = 4;

/** Whether a meta event is one of the wireframe format: only those have an `rrmobile` object. */
function isWireframeMeta(event: RecordedEvent): boolean {
  const info = (event.data as { rrmobile?: unknown } | null)?.rrmobile;
  return typeof info === "object" && info !== null;
}

/**
 * Tells what a recording's events are from its first events: `wireframe`, or
 * `rrweb` for rrweb's own events.
 *
 * An uploader of rrmobile says it as `eventFormat` in the recording's
 * metadata, which it sends before any event
 * (specs/api/uploader.md#recording-metadata). Metadata that comes after an
 * event says nothing about it. When the metadata does not say, the first meta
 * event tells: rrweb's own has no `rrmobile` object. That is how a recording
 * is known that a page sends with rrweb's browser client, which says no
 * `eventFormat` by itself.
 */
class FormatOf {
  /** Null while nothing told, and any other word as the uploader wrote it. */
  value: string | null = null;
  private begun = false;

  see(event: RecordedEvent): void {
    if (this.value !== null) return;
    if (isUploaderEvent(event)) {
      if (this.begun) return;
      const data = event.data as { tag?: unknown; payload?: unknown };
      if (data.tag !== "recording-meta") return;
      const format = (data.payload as { eventFormat?: unknown } | null)
        ?.eventFormat;
      if (typeof format === "string") this.value = format;
      return;
    }
    this.begun = true;
    if (event.type === META)
      this.value = isWireframeMeta(event) ? "wireframe" : "rrweb";
  }
}

/**
 * What a recording's events are: `wireframe`, `rrweb`, or any other word as
 * the uploader wrote it. A recording that tells nothing is in the wireframe
 * format. Null while no event of the recording has arrived.
 */
export function eventFormatOf(events: RecordedEvent[]): string | null {
  const format = new FormatOf();
  for (const event of events) {
    format.see(event);
    if (format.value !== null) return format.value;
  }
  return events.some((event) => !isUploaderEvent(event)) ? "wireframe" : null;
}

export const unknownFormat = (format: string) =>
  `The recording says its events are "${format.slice(0, 40)}". This service knows "wireframe" and "rrweb".`;

/**
 * Reads a recording from its first event and gives the rrweb events to replay.
 *
 * A recording in the wireframe format is converted. A recording that rrweb
 * made itself is kept as it is: the player takes its events as they are. One
 * reader reads a recording that arrives in pieces, so what it gives later fits
 * what it gave before.
 */
export class ReplayReader {
  private readonly converter: Converter;
  private readonly format = new FormatOf();

  constructor(options: ConvertOptions = {}) {
    this.converter = new Converter(options);
  }

  /**
   * The events to replay for the next events of the recording, in order.
   * Throws a ConvertError as the converter does, and for a format this
   * service does not know.
   */
  read(events: RecordedEvent[]): RecordedEvent[] {
    const out: RecordedEvent[] = [];
    for (const event of events) {
      this.format.see(event);
      if (isUploaderEvent(event)) continue;
      const format = this.format.value;
      if (format === "rrweb") out.push(event);
      else if (format === null || format === "wireframe")
        out.push(
          ...(this.converter.convert(event as never) as RecordedEvent[]),
        );
      else throw new ConvertError(unknownFormat(format));
    }
    return out;
  }
}

export function convertRecording(events: RecordedEvent[]): Replay {
  const warnings: ConverterWarning[] = [];
  const reader = new ReplayReader({
    onWarning: (message, event) => {
      if (warnings.length < MAX_WARNINGS)
        warnings.push({ message, timestamp: event.timestamp });
    },
  });
  try {
    return { events: reader.read(events), warnings, error: null };
  } catch (error) {
    if (error instanceof ConvertError)
      return { events: [], warnings, error: error.message };
    throw error;
  }
}
