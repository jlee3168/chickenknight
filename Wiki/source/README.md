# Building the Chicken Knight wiki

Open `Wiki/Chicken Knight Wiki.html` directly in a browser. The single file includes game artwork and works offline. The build planner keeps selections in browser storage when available.

To regenerate the catalog from an imported Godot project, run these commands from the workspace root with Godot 4.8 and Node.js on the PATH.

```powershell
godot --headless --path chickenknight --script "$PWD/Wiki/source/extract.gd"
node Wiki/source/build.cjs
```

The first step updates `catalog.json` from game data and sprites. The second runs `verify.js` and writes the HTML. No npm packages are needed. Revisit the explanations in `guide.js`, page assembly in `index.js` and formulas in `planner.js` after balance changes.

For a browser check, run `node Wiki/source/browser-check.cjs` and open the generated `test.html` and `small.html` in a fresh browser profile. The first runs interaction checks and exercises planner storage. The second previews three phone layouts. Only the main wiki HTML needs to be shared.
