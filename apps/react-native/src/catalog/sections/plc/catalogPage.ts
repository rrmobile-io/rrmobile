// The page of catalog row PLC-03, the same page apps/ios bundles for its web views. The app
// replaces {{theme}} with "light" or "dark" before it loads the page. The page has no script of
// its own. The frame is a second document inside the page.

const page = `<!DOCTYPE html>
<html lang="en" class="{{theme}}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>A web page</title>
<style>
  :root { --ink: #121212; --paper: #ffffff; --muted: #55504a; --line: #d6d0c7; --accent: #3f51b5; }
  .dark { --ink: #ede8e1; --paper: #121212; --muted: #beb8af; --line: #44403b; --accent: #9fa8da; }
  * { box-sizing: border-box; }
  body { margin: 0; padding: 16px; background: var(--paper); color: var(--ink); font: 15px/1.45 -apple-system, sans-serif; }
  h1 { font-size: 20px; margin: 0 0 4px; }
  p { color: var(--muted); margin: 0 0 12px; }
  ul { margin: 0 0 12px; padding-left: 20px; }
  label { display: block; margin: 12px 0 4px; }
  input[type=text] { width: 100%; padding: 8px; border: 1px solid var(--line); border-radius: 6px; font: inherit;
          background: var(--paper); color: var(--ink); }
  details { margin-top: 16px; border: 1px solid var(--line); border-radius: 8px; padding: 8px 12px; }
  summary { color: var(--accent); font-weight: 700; }
  iframe { display: block; width: 100%; height: 96px; margin-top: 16px; border: 1px solid var(--line); border-radius: 8px; }
</style>
</head>
<body>
  <h1>A web page</h1>
  <p>HTML drawn by the web view. To the app it is one view.</p>
  <ul>
    <li>A heading, a paragraph and this list</li>
    <li>Two text fields, a part that opens and a frame</li>
  </ul>
  <p>Card on file: <span id="card_number">ends in 4242</span></p>
  <label for="name">A text field</label>
  <input id="name" type="text" placeholder="Type here">
  <div class="rrm-unmask">
    <label for="city">A text field inside rrm-unmask</label>
    <input id="city" type="text" placeholder="Type here">
  </div>
  <details>
    <summary>Tap to open</summary>
    <p>The web view opened this part itself. The app was not told.</p>
  </details>
  <iframe title="A frame" srcdoc="<!DOCTYPE html><html class='{{theme}}'><head><meta name='viewport' content='width=device-width, initial-scale=1'><style>:root { --ink: #121212; --paper: #f4f1ec; --accent: #3f51b5; } .dark { --ink: #ede8e1; --paper: #1e1c1a; --accent: #9fa8da; } body { margin: 0; padding: 12px; background: var(--paper); color: var(--ink); font: 14px/1.4 -apple-system, sans-serif; } strong { color: var(--accent); } label { display: block; margin-top: 8px; }</style></head><body><strong>A frame inside the page</strong><label><input id='agree' type='checkbox'> A checkbox in the frame</label></body></html>"></iframe>
</body>
</html>
`;

export function catalogPage(dark: boolean): string {
  return page.split('{{theme}}').join(dark ? 'dark' : 'light');
}
