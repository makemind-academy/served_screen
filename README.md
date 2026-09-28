# served-screen

The client ships no screen file; the owner swaps the screen on the server and the board draws the new one the next time it asks.

Article: [the-screen-arrives-from-the-server](https://makemind.dev/en/build/the-screen-arrives-from-the-server)

## What is here

- `menu_server/` — Dart MCP server (`mcp_server` from pub.dev). It holds the data and the tools and serves the app's pages as `ui://` resources.
- `captures/` — screenshots taken from AppPlayer by `verify.py`.
- `verify.py`, `verify.sh` — the check.

## Open it in AppPlayer

Start the server in shared mode: `dart run bin/server.dart --http=8765` in `menu_server/`. Add a server app with URL `http://localhost:8765/mcp` (streamable HTTP). More than one player can join the same server; that is the point of this sample.

## Verify

```bash
bash verify.sh
```

Needs AppPlayer with the debug MCP on (see `tools/README.md`). The script builds what needs building, drives the player through the screens above, asserts the claim at the top of this file, and writes `captures/`.
