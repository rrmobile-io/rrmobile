// The command line of the packaged collector.

import { homedir } from "node:os";
import path from "node:path";
import { parseArgs } from "node:util";

export interface Options {
  port: number;
  /** The address to listen on. */
  host: string;
  dataDir: string;
  allowedHosts: string[];
  /** The keys it takes recordings with, separated by commas. Any key when empty. */
  apiKeys: string;
  sample: boolean;
  help: boolean;
  version: boolean;
}

export const THIS_COMPUTER = "127.0.0.1";
export const EVERY_NETWORK = "0.0.0.0";

export const HELP = `Receives the recordings of an app that uses rrmobile, and replays them in the browser.

Options
  --port <number>        The port to listen on. 4100 when left out.
  --host [address]       Also let other devices on your network open it, such as a phone.
  --data <folder>        Where recordings are kept. ~/.rrmobile/local-replay when left out.
  --sample               Add a made-up recording, to see a replay without an app.
  --allowed-host <name>  Also answer to this name, such as the one of a tunnel, and take
                         recordings from its web pages. Can be repeated.
  --version              Print the version.
  --help                 Print this.

Environment
  PORT, LOCAL_REPLAY_HOST, LOCAL_REPLAY_DATA_DIR
  LOCAL_REPLAY_ALLOWED_HOSTS  The same, separated by commas.
  LOCAL_REPLAY_API_KEY        The keys it takes recordings with, separated by commas. Any key when left out.
`;

const list = (value: string | undefined) =>
  (value ?? "")
    .split(",")
    .map((item) => item.trim())
    .filter(Boolean);

/** Reads the options. An option on the command line wins over the environment. Throws with a message for the user. */
export function readOptions(
  args: readonly string[],
  env: Record<string, string | undefined>,
): Options {
  // `--host` may stand alone, which parseArgs has no way to say.
  const full = args.flatMap((arg, index) => {
    const next = args[index + 1];
    return arg === "--host" && (next === undefined || next.startsWith("-"))
      ? [arg, EVERY_NETWORK]
      : [arg];
  });
  const { values } = parseArgs({
    args: full,
    options: {
      port: { type: "string" },
      host: { type: "string" },
      data: { type: "string" },
      sample: { type: "boolean" },
      "allowed-host": { type: "string", multiple: true },
      version: { type: "boolean" },
      help: { type: "boolean", short: "h" },
    },
  });

  const wanted = values.port ?? env.PORT ?? "";
  const port = wanted === "" ? 4100 : Number(wanted);
  if (!Number.isInteger(port) || port < 0 || port > 65535)
    throw new Error(`"${wanted}" is not a port.`);

  return {
    port,
    host: values.host || env.LOCAL_REPLAY_HOST || THIS_COMPUTER,
    dataDir: path.resolve(
      values.data ||
        env.LOCAL_REPLAY_DATA_DIR ||
        path.join(homedir(), ".rrmobile", "local-replay"),
    ),
    allowedHosts: [
      ...(values["allowed-host"] ?? []),
      ...list(env.LOCAL_REPLAY_ALLOWED_HOSTS),
    ],
    apiKeys: env.LOCAL_REPLAY_API_KEY ?? "",
    sample: values.sample ?? false,
    help: values.help ?? false,
    version: values.version ?? false,
  };
}
