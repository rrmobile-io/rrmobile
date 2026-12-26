# local-replay, the published collector, as an image. It holds the files of the npm package, so build those first, from the repo root:
#
#   pnpm --filter collector-service package
#   docker build -f apps/collector-service/Dockerfile -t local-replay apps/collector-service/build/package

# The folder for the recordings. It is made on the machine that builds, so that an image for another
# kind of processor is built without running anything on it.
FROM --platform=$BUILDPLATFORM node:24-alpine AS folder
RUN mkdir /data

FROM node:24-alpine

LABEL org.opencontainers.image.source="https://github.com/rrmobile-io/rrmobile"
LABEL org.opencontainers.image.description="Receives rrmobile recordings and replays them in the browser. For development."
LABEL org.opencontainers.image.licenses="MIT"

WORKDIR /local-replay
COPY . .
COPY --from=folder --chown=node:node /data /data

# Inside the container it listens on every address. What can reach it is up to `docker run -p`.
ENV NODE_ENV=production LOCAL_REPLAY_HOST=0.0.0.0 LOCAL_REPLAY_DATA_DIR=/data LOCAL_REPLAY_IN_CONTAINER=1
VOLUME /data

USER node
EXPOSE 4100
ENTRYPOINT ["node", "/local-replay/local-replay.mjs"]
