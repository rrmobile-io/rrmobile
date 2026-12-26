# rrmobile local-replay

Watch your own app's session replays on your own computer. `local-replay` receives the recordings of an app that uses [rrmobile](https://www.rrmobile.io), keeps them in a folder, and replays them in the browser, live and afterwards. It is made for development.

## Start it

With [Node.js](https://nodejs.org/) 22 or newer:

```sh
npx @rrmobile/local-replay
```

Or with Docker:

```sh
docker run --rm -p 127.0.0.1:4100:4100 -v rrmobile-recordings:/data ghcr.io/rrmobile-io/local-replay
```

Open `http://localhost:4100`. To see a replay before you touch your app, add `--sample` to either command: it adds a made-up recording.

## Point your app at it

Give the uploader of the rrmobile SDK this address, and any key:

| Option         | Value                                                      |
| -------------- | ---------------------------------------------------------- |
| `serverUrl`    | `http://localhost:4100/recordings/{recordingId}/events/ws` |
| `publicApiKey` | `local`                                                    |

An iPhone simulator reaches it as it is. For an Android emulator, or an Android phone connected by USB, run `adb reverse tcp:4100 tcp:4100` and allow plain HTTP in debug builds.

A phone on your Wi-Fi reaches it when you start it with `--host`. It then prints the address to use in place of `localhost`. With Docker, use `-p 4100:4100` and your computer's own address.

## Options

| Option                  | Environment                  | Meaning                                                                                          |
| ----------------------- | ---------------------------- | ------------------------------------------------------------------------------------------------ |
| `--port <number>`       | `PORT`                       | The port to listen on. 4100 when left out.                                                       |
| `--host [address]`      | `LOCAL_REPLAY_HOST`          | Lets other devices on your network open it. Only this computer when left out.                    |
| `--data <folder>`       | `LOCAL_REPLAY_DATA_DIR`      | Where recordings are kept. `~/.rrmobile/local-replay` when left out.                             |
| `--allowed-host <name>` | `LOCAL_REPLAY_ALLOWED_HOSTS` | Also answers to this name, such as the one of a tunnel, and takes recordings from its web pages. |
| `--sample`              |                              | Adds a made-up recording.                                                                        |
|                         | `LOCAL_REPLAY_API_KEY`       | The keys it takes recordings with, separated by commas. Any key when left out.                   |

## It has no login

Anyone who can reach it can open its recordings, so it listens on this computer only until you say otherwise. Use `--host` on a network you trust, and do not put it on the internet. For the recordings of real users, send the events to a backend of your own: the [Replay](https://www.rrmobile.io/docs/guide/replay) page says what it receives and how to play it.
