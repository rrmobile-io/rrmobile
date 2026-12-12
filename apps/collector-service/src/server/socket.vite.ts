// The WebSocket ingest route, /recordings/{recordingId}/events/ws, as a Vite
// plugin. The framework's server routes answer requests and cannot take a
// WebSocket, and the service runs as Vite's dev server, so the route is added
// to that server here. What it does with a message is in ingest.server.ts.
// See work/collector-service/spec.md, "Ingest".

import type { IncomingMessage } from 'node:http'
import type { Duplex } from 'node:stream'

import { isRunnableDevEnvironment } from 'vite'
import type { Plugin, ViteDevServer } from 'vite'
import { WebSocketServer } from 'ws'

const ROUTE = /^\/recordings\/([^/]+)\/events\/ws$/

/** The client never sends an event longer than 1,000,000 characters over the socket. */
const MAX_MESSAGE_BYTES = 4 * 1024 * 1024

type IngestModule = typeof import('./ingest.server.ts')

/** The module the POST route uses too, so both routes share one storage queue. */
async function ingestModule(server: ViteDevServer): Promise<IngestModule> {
  const environment = server.environments.ssr
  if (!environment || !isRunnableDevEnvironment(environment)) throw new Error('The server code cannot be loaded here.')
  return (await environment.runner.import('/src/server/ingest.server.ts')) as IngestModule
}

function refuse(socket: Duplex, status: number, error: string): void {
  const body = JSON.stringify({ ok: false, error })
  const reason = status === 400 ? 'Bad Request' : status === 401 ? 'Unauthorized' : 'Internal Server Error'
  socket.end(
    `HTTP/1.1 ${status} ${reason}\r\nContent-Type: application/json\r\nContent-Length: ${Buffer.byteLength(body)}\r\nConnection: close\r\n\r\n${body}`,
  )
}

export function ingestSocket(): Plugin {
  return {
    name: 'collector-service:ingest-socket',
    configureServer(server) {
      const sockets = new WebSocketServer({ noServer: true, maxPayload: MAX_MESSAGE_BYTES })

      const upgrade = (request: IncomingMessage, socket: Duplex, head: Buffer) => {
        const url = new URL(request.url ?? '/', 'http://localhost')
        const match = ROUTE.exec(url.pathname)
        // Anything else is not ours: Vite's own socket for hot reload is on this server too.
        if (!match) return
        const recordingId = decodeURIComponent(match[1] ?? '')
        const header = request.headers.authorization ?? ''
        const apiKey = url.searchParams.get('token') || /^Bearer\s+(.+)$/i.exec(header)?.[1]?.trim() || null

        void ingestModule(server).then(
          ({ socketIngest, socketRefusal }) => {
            const refusal = socketRefusal(recordingId, apiKey)
            if (refusal) return refuse(socket, refusal.status, refusal.error)
            sockets.handleUpgrade(request, socket, head, (client) => {
              const ingest = socketIngest(recordingId, apiKey, (message) => {
                if (client.readyState === client.OPEN) client.send(JSON.stringify(message))
              })
              client.on('message', (data, isBinary) => {
                if (isBinary) client.send(JSON.stringify({ type: 'error', error: 'A message is text: one event as JSON.' }))
                else ingest.message(data.toString())
              })
              client.on('close', () => void ingest.close())
              client.on('error', () => client.terminate())
            })
          },
          (error: unknown) => refuse(socket, 500, error instanceof Error ? error.message : String(error)),
        )
      }

      server.httpServer?.on('upgrade', upgrade)
      server.httpServer?.once('close', () => {
        for (const client of sockets.clients) client.terminate()
        sockets.close()
      })
    },
  }
}
