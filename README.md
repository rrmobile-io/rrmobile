# rrmobile

Session replay for mobile apps that records UI structure, not pixels. "rrmobile" is a working name.

- **Specs** live in [`specs/`](specs/index.md) and are the source of truth. Start with [`specs/index.md`](specs/index.md).
- **Coding agents** start from [`AGENTS.md`](AGENTS.md).
- **SDK code** will live in `sdks/`, and the rrweb converter in `converter/`. Neither exists yet.
- **Example apps** for testing the SDKs live in [`apps/`](apps/README.md).

## Preview the spec site

This repo uses pnpm.

```shell
pnpm install
pnpm docs:dev
```

To build the publishable site without draft pages:

```shell
pnpm docs:build
```
