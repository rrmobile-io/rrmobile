// The size guide, shown in a WebView on the product details screen (catalog row PLC-03). It is
// the page of apps/ios (Resources/size_guide.html), kept here as a string: the app puts "light"
// or "dark" in place of {{theme}} before loading it, and a string needs no file in the Android
// and iOS bundles. Nothing is loaded from the network, and the page has no JavaScript.

export const sizeGuideHtml = `<!DOCTYPE html>
<html lang="en" class="{{theme}}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Size guide</title>
<style>
  :root { --ink: #121212; --paper: #faf7f2; --muted: #55504a; --line: #d6d0c7; --accent: #ff4b1f; --row: #f0ebe4; }
  .dark { --ink: #ede8e1; --paper: #0f0e0d; --muted: #beb8af; --line: #44403b; --accent: #ff7a52; --row: #1c1a18; }
  * { box-sizing: border-box; }
  body { margin: 0; padding: 20px; background: var(--paper); color: var(--ink);
         font: 15px/1.45 sans-serif; }
  h1 { font-size: 26px; font-weight: 900; letter-spacing: -0.5px; margin: 0 0 4px; }
  h2 { font-size: 17px; margin: 28px 0 8px; }
  p { color: var(--muted); margin: 0 0 12px; }
  table { width: 100%; border-collapse: collapse; font-variant-numeric: tabular-nums; }
  th, td { padding: 10px 8px; text-align: left; border-bottom: 1px solid var(--line); }
  th { font-size: 12px; text-transform: uppercase; letter-spacing: 1px; color: var(--muted); }
  tbody tr:nth-child(odd) { background: var(--row); }
  td:first-child { font-weight: 700; }
  .tip { border-left: 3px solid var(--accent); padding: 8px 12px; margin-top: 24px; color: var(--ink); }
</style>
</head>
<body>
  <h1>Size guide</h1>
  <p>Body measurements in centimetres. Between two sizes? Take the larger one.</p>

  <h2>Clothing</h2>
  <table>
    <thead><tr><th>Size</th><th>Bust</th><th>Waist</th><th>Hips</th></tr></thead>
    <tbody>
      <tr><td>XS</td><td>80</td><td>62</td><td>88</td></tr>
      <tr><td>S</td><td>84</td><td>66</td><td>92</td></tr>
      <tr><td>M</td><td>90</td><td>72</td><td>98</td></tr>
      <tr><td>L</td><td>96</td><td>78</td><td>104</td></tr>
      <tr><td>XL</td><td>102</td><td>84</td><td>110</td></tr>
    </tbody>
  </table>

  <h2>Shoes</h2>
  <table>
    <thead><tr><th>EU</th><th>UK</th><th>US</th><th>Foot length</th></tr></thead>
    <tbody>
      <tr><td>36</td><td>3</td><td>5.5</td><td>22.9</td></tr>
      <tr><td>37</td><td>4</td><td>6.5</td><td>23.5</td></tr>
      <tr><td>38</td><td>5</td><td>7.5</td><td>24.1</td></tr>
      <tr><td>39</td><td>6</td><td>8.5</td><td>24.8</td></tr>
      <tr><td>40</td><td>6.5</td><td>9</td><td>25.4</td></tr>
      <tr><td>41</td><td>7.5</td><td>10</td><td>26.0</td></tr>
    </tbody>
  </table>

  <p class="tip">How to measure: stand straight and keep the tape level and snug, not tight.</p>
</body>
</html>
`;
