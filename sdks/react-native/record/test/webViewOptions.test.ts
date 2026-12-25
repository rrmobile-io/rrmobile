// The options of RRWebView (specs/platforms/react-native.md, "Web views", rules 1 and 6).
import assert from "node:assert/strict";
import { test } from "node:test";
import { webViewOptionsJSON } from "../src/webViewOptions.ts";

test("only the origins are written when nothing else is set", () => {
  assert.equal(
    webViewOptionsJSON({ allowedOrigins: ["https://help.example.com"] }),
    '{"allowedOrigins":["https://help.example.com"]}',
  );
});

test("the script and keepDataUrls are written when set", () => {
  assert.deepEqual(
    JSON.parse(
      webViewOptionsJSON({
        allowedOrigins: ["https://a.example"],
        scriptUrl: "https://cdn.example/record.js",
        scriptIntegrity: "sha384-abc",
        keepDataUrls: true,
      }),
    ),
    {
      allowedOrigins: ["https://a.example"],
      scriptUrl: "https://cdn.example/record.js",
      scriptIntegrity: "sha384-abc",
      keepDataUrls: true,
    },
  );
});

test("the same options give the same text, so the web view is not recorded again (rule 6)", () => {
  const first = webViewOptionsJSON({
    allowedOrigins: ["https://a.example"],
    keepDataUrls: false,
  });
  const second = webViewOptionsJSON({
    keepDataUrls: false,
    allowedOrigins: ["https://a.example"],
  });
  assert.equal(first, second);
});

test("origins that are not text, and options that are not an array, are left for the SDK to report", () => {
  assert.equal(
    webViewOptionsJSON({ allowedOrigins: ["https://a.example", 7 as never] }),
    '{"allowedOrigins":["https://a.example"]}',
  );
  assert.equal(
    webViewOptionsJSON({ allowedOrigins: "https://a.example" as never }),
    '{"allowedOrigins":[]}',
  );
});
