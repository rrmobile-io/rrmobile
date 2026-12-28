---
title: Options from data, case by case
description: Settings that RecordOptions.from and UploadOptions.from read, and what comes of them. The tests of every SDK read this page.
status: accepted
internal: true
---

# Options from data, case by case

The tests of every SDK run each case below, which they read from the block of JSON on this page. The rules are on [Options](/api/options#options-from-data) and [Uploader](/api/uploader#options-from-data).

| Key                  | What it is                                                                             |
| -------------------- | -------------------------------------------------------------------------------------- |
| `call`               | `record` for `RecordOptions.from`, `upload` for `UploadOptions.from`                   |
| `base`               | Settings that make the base. Without them the base has the defaults                    |
| `settings` or `text` | What `from` is given: a map, which is also given as its JSON text, or text only        |
| `options`            | What differs from the base after it                                                    |
| `reports`            | The name of each option that is reported, once each. `settings` stands for all of them |

No report may hold a value, so a test fails when one has the word `secret`, which stands in some of the values.

```json
{
  "cases": [
    {
      "name": "nothing",
      "call": "record",
      "settings": {},
      "options": {},
      "reports": []
    },
    {
      "name": "every record option",
      "call": "record",
      "settings": {
        "checkoutEveryNth": 500,
        "checkoutEveryNms": 60000,
        "maskAllInputs": false,
        "maskInputOptions": { "email": true, "tel": true },
        "maskTextKeywords": ["salary", "iban"],
        "maskTextPatterns": [
          "\\bCH\\d{2}\\b",
          { "pattern": "^total", "flags": "im" }
        ],
        "blockSelector": [
          "account_map",
          { "pattern": "^payment_", "flags": "i" }
        ],
        "ignoreSelector": ["notes"],
        "maskTextSelector": [{ "pattern": "_private$" }],
        "includePii": true,
        "inlineIconSize": 48,
        "maxInlineIconLength": 20000,
        "maxDrawingLength": 0,
        "sampling": {
          "touchMove": 100,
          "touchMoveCallback": 1000,
          "touchInteraction": { "Focus": false, "TouchEnd": true },
          "scroll": 250,
          "input": "last",
          "mutation": 200
        }
      },
      "options": {
        "checkoutEveryNth": 500,
        "checkoutEveryNms": 60000,
        "maskAllInputs": false,
        "maskInputOptions": { "email": true, "tel": true },
        "maskTextKeywords": ["salary", "iban"],
        "maskTextPatterns": [
          { "pattern": "\\bCH\\d{2}\\b", "flags": "" },
          { "pattern": "^total", "flags": "im" }
        ],
        "blockSelector": [
          "account_map",
          { "pattern": "^payment_", "flags": "i" }
        ],
        "ignoreSelector": ["notes"],
        "maskTextSelector": [{ "pattern": "_private$", "flags": "" }],
        "includePii": true,
        "inlineIconSize": 48,
        "maxInlineIconLength": 20000,
        "maxDrawingLength": 0,
        "sampling": {
          "touchMove": 100,
          "touchMoveCallback": 1000,
          "touchInteraction": { "Focus": false, "TouchEnd": true },
          "scroll": 250,
          "input": "last",
          "mutation": 200
        }
      },
      "reports": []
    },
    {
      "name": "a list replaces the list of the base, and an empty one empties it",
      "call": "record",
      "base": {
        "blockSelector": ["map", "chart"],
        "maskTextKeywords": ["salary"],
        "ignoreSelector": ["notes"]
      },
      "settings": { "blockSelector": ["card"], "maskTextKeywords": [] },
      "options": { "blockSelector": ["card"], "maskTextKeywords": [] },
      "reports": []
    },
    {
      "name": "a map changes the base key by key",
      "call": "record",
      "base": {
        "maskInputOptions": { "email": true, "tel": true },
        "sampling": {
          "scroll": 300,
          "mutation": 400,
          "touchInteraction": { "Focus": false }
        }
      },
      "settings": {
        "maskInputOptions": { "tel": false, "url": true },
        "sampling": { "scroll": 500, "touchInteraction": { "Blur": false } }
      },
      "options": {
        "maskInputOptions": { "email": true, "tel": false, "url": true },
        "sampling": {
          "scroll": 500,
          "touchInteraction": { "Focus": false, "Blur": false }
        }
      },
      "reports": []
    },
    {
      "name": "no touches and no movement",
      "call": "record",
      "settings": {
        "sampling": { "touchMove": false, "touchInteraction": false }
      },
      "options": {
        "sampling": { "touchMove": false, "touchInteraction": false }
      },
      "reports": []
    },
    {
      "name": "every touch again",
      "call": "record",
      "base": { "sampling": { "touchInteraction": { "Focus": false } } },
      "settings": { "sampling": { "touchInteraction": true } },
      "options": { "sampling": { "touchInteraction": true } },
      "reports": []
    },
    {
      "name": "a map of interactions over none",
      "call": "record",
      "base": { "sampling": { "touchInteraction": false } },
      "settings": { "sampling": { "touchInteraction": { "Focus": false } } },
      "options": { "sampling": { "touchInteraction": { "Focus": false } } },
      "reports": []
    },
    {
      "name": "the flags of a pattern, and flags that say nothing here",
      "call": "record",
      "settings": {
        "maskTextPatterns": [
          { "pattern": "a.b", "flags": "gimsuy" },
          { "pattern": "c", "flags": null }
        ]
      },
      "options": {
        "maskTextPatterns": [
          { "pattern": "a.b", "flags": "ims" },
          { "pattern": "c", "flags": "" }
        ]
      },
      "reports": []
    },
    {
      "name": "a pattern that cannot be read matches everything",
      "call": "record",
      "settings": {
        "maskTextPatterns": ["ok", "(open"],
        "blockSelector": [{ "pattern": "[open" }]
      },
      "options": {
        "maskTextPatterns": [
          { "pattern": "ok", "flags": "" },
          { "pattern": "[\\s\\S]*", "flags": "" }
        ],
        "blockSelector": [{ "pattern": "[\\s\\S]*", "flags": "" }]
      },
      "reports": ["maskTextPatterns[1]", "blockSelector[0]"]
    },
    {
      "name": "values of the wrong kind are not used, and the rest is",
      "call": "record",
      "base": { "maskTextKeywords": ["salary"], "sampling": { "scroll": 300 } },
      "settings": {
        "checkoutEveryNth": "many-secret",
        "checkoutEveryNms": true,
        "maskAllInputs": "false-secret",
        "maskInputOptions": ["email-secret"],
        "maskTextKeywords": "salary-secret",
        "maskTextPatterns": { "pattern": "x-secret" },
        "blockSelector": "map-secret",
        "includePii": 1,
        "inlineIconSize": 36.5,
        "maxDrawingLength": 500,
        "sampling": {
          "touchMove": true,
          "scroll": "slow-secret",
          "input": "some-secret",
          "touchInteraction": 3,
          "mutation": 200
        }
      },
      "options": { "maxDrawingLength": 500, "sampling": { "mutation": 200 } },
      "reports": [
        "checkoutEveryNth",
        "checkoutEveryNms",
        "maskAllInputs",
        "maskInputOptions",
        "maskTextKeywords",
        "maskTextPatterns",
        "blockSelector",
        "includePii",
        "inlineIconSize",
        "sampling.touchMove",
        "sampling.scroll",
        "sampling.input",
        "sampling.touchInteraction"
      ]
    },
    {
      "name": "sampling of the wrong kind",
      "call": "record",
      "settings": { "sampling": 100, "includePii": true },
      "options": { "includePii": true },
      "reports": ["sampling"]
    },
    {
      "name": "a list with one entry of the wrong kind is not used at all",
      "call": "record",
      "base": { "blockSelector": ["map"] },
      "settings": {
        "blockSelector": ["card", 5],
        "ignoreSelector": [{ "flags": "i" }],
        "maskTextKeywords": ["salary", null],
        "maskTextPatterns": ["x", { "pattern": "y", "flags": 1 }]
      },
      "options": {},
      "reports": [
        "blockSelector",
        "ignoreSelector",
        "maskTextKeywords",
        "maskTextPatterns"
      ]
    },
    {
      "name": "a map with one entry of the wrong kind keeps the others",
      "call": "record",
      "settings": {
        "maskInputOptions": {
          "email": true,
          "tel": "yes-secret",
          "password": false
        },
        "sampling": {
          "touchInteraction": { "Focus": false, "Blur": 0, "Click": false }
        }
      },
      "options": {
        "maskInputOptions": { "email": true },
        "sampling": { "touchInteraction": { "Focus": false } }
      },
      "reports": [
        "maskInputOptions.tel",
        "maskInputOptions.password",
        "sampling.touchInteraction.Blur",
        "sampling.touchInteraction.Click"
      ]
    },
    {
      "name": "names that are not known",
      "call": "record",
      "settings": {
        "maskEverything": true,
        "includePii": true,
        "sampling": { "media": 800 }
      },
      "options": { "includePii": true },
      "reports": ["maskEverything", "sampling.media"]
    },
    {
      "name": "what only the app sets",
      "call": "record",
      "settings": {
        "emit": "x",
        "plugins": [],
        "errorHandler": "x",
        "maskInputFn": "x",
        "maskTextFn": "x",
        "transformImageUrlFn": "x",
        "emitExecutor": "x",
        "emitQueue": "x"
      },
      "options": {},
      "reports": [
        "emit",
        "plugins",
        "errorHandler",
        "maskInputFn",
        "maskTextFn",
        "transformImageUrlFn",
        "emitExecutor",
        "emitQueue"
      ]
    },
    {
      "name": "null counts as not there",
      "call": "record",
      "base": {
        "checkoutEveryNth": 100,
        "maskTextKeywords": ["salary"],
        "sampling": { "touchMove": 200 }
      },
      "settings": {
        "checkoutEveryNth": null,
        "maskTextKeywords": null,
        "maskInputOptions": { "email": null },
        "sampling": { "touchMove": null, "input": null }
      },
      "options": {},
      "reports": []
    },
    {
      "name": "a number below its least is left to the recorder",
      "call": "record",
      "settings": { "inlineIconSize": -1 },
      "options": { "inlineIconSize": -1 },
      "reports": []
    },
    {
      "name": "whole numbers in other forms",
      "call": "record",
      "text": "{\"inlineIconSize\": 40.0, \"maxDrawingLength\": 1e3, \"maxInlineIconLength\": 1e300}",
      "options": { "inlineIconSize": 40, "maxDrawingLength": 1000 },
      "reports": ["maxInlineIconLength"]
    },
    {
      "name": "letters written as escapes",
      "call": "record",
      "text": "\n{ \"maskTextKeywords\" : [ \"\\u0067ehalt\", \"l\\u00f6hne\", \"a\\\"b\\\\c\\/d\", \"\\ud83d\\ude00\" ] }\t",
      "options": { "maskTextKeywords": ["gehalt", "löhne", "a\"b\\c/d", "😀"] },
      "reports": []
    },
    {
      "name": "no text",
      "call": "record",
      "text": "",
      "options": {},
      "reports": ["settings"]
    },
    {
      "name": "text that is no JSON",
      "call": "record",
      "text": "secret",
      "options": {},
      "reports": ["settings"]
    },
    {
      "name": "JSON that is no object",
      "call": "record",
      "text": "[1]",
      "options": {},
      "reports": ["settings"]
    },
    {
      "name": "JSON null",
      "call": "record",
      "text": "null",
      "options": {},
      "reports": ["settings"]
    },
    {
      "name": "text that ends too early",
      "call": "record",
      "text": "{\"includePii\": true, \"maskTextKeywords\": [\"secret\"",
      "options": {},
      "reports": ["settings"]
    },
    {
      "name": "every upload option",
      "call": "upload",
      "settings": {
        "meta": { "plan": "gold", "seats": 3, "trial": false },
        "sessionTimeout": 60000,
        "maxQueueBytes": 5000000,
        "sendInterval": 10000,
        "maxRetryInterval": 120000,
        "requestTimeout": 15000,
        "maxRequestBytes": 32000,
        "maxSocketMessageBytes": 500000,
        "compressRequests": true,
        "allowedRedirects": "sameHost",
        "record": { "includePii": true, "sampling": { "scroll": 250 } }
      },
      "options": {
        "meta": { "plan": "gold", "seats": 3, "trial": false },
        "sessionTimeout": 60000,
        "maxQueueBytes": 5000000,
        "sendInterval": 10000,
        "maxRetryInterval": 120000,
        "requestTimeout": 15000,
        "maxRequestBytes": 32000,
        "maxSocketMessageBytes": 500000,
        "compressRequests": true,
        "allowedRedirects": "sameHost",
        "record": { "includePii": true, "sampling": { "scroll": 250 } }
      },
      "reports": []
    },
    {
      "name": "the metadata changes key by key",
      "call": "upload",
      "base": {
        "meta": { "plan": "gold", "seats": 3 },
        "record": { "blockSelector": ["map"], "includePii": true }
      },
      "settings": {
        "meta": { "plan": "free", "list": [1], "gone": null },
        "record": { "includePii": false },
        "allowedRedirects": "none"
      },
      "options": {
        "meta": { "plan": "free", "seats": 3 },
        "record": { "includePii": false },
        "allowedRedirects": "none"
      },
      "reports": ["meta.list"]
    },
    {
      "name": "where recordings go is not read",
      "call": "upload",
      "settings": {
        "serverUrl": "https://secret.example",
        "publicApiKey": "secret",
        "emit": "x",
        "sendInterval": 9000
      },
      "options": { "sendInterval": 9000 },
      "reports": ["serverUrl", "publicApiKey", "emit"]
    },
    {
      "name": "upload values of the wrong kind",
      "call": "upload",
      "settings": {
        "meta": "secret",
        "sendInterval": "secret",
        "allowedRedirects": "secret",
        "includePii": true,
        "record": {
          "maskAllInputs": "secret",
          "emit": "x",
          "sampling": { "scroll": [] }
        }
      },
      "options": {},
      "reports": [
        "meta",
        "sendInterval",
        "allowedRedirects",
        "includePii",
        "record.maskAllInputs",
        "record.emit",
        "record.sampling.scroll"
      ]
    },
    {
      "name": "record options that are no map",
      "call": "upload",
      "settings": { "record": true },
      "options": {},
      "reports": ["record"]
    },
    {
      "name": "upload text that is no JSON",
      "call": "upload",
      "text": "secret",
      "options": {},
      "reports": ["settings"]
    }
  ]
}
```
