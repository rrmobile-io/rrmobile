// The build of src/server.ts, which scripts/build-package.mjs puts in place of this name.
declare module "collector:app" {
  const app: import("./serve.ts").App["default"];
  export default app;
  export { socketIngest, socketRefusal } from "../server/ingest.server.ts";
}
