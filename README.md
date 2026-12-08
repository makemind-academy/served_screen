# served-screen

The client ships no screen file; the owner swaps the screen on the server and the board draws the new one the next time it asks.

- Magazine: [The Screen Arrives from the Server](https://makemind.dev/en/build/the-screen-arrives-from-the-server)

## What is here

- `menu_server/` — Dart MCP server (`mcp_server` from pub.dev). It holds the menu data and the tools and serves the app and the screen as `ui://` resources.
- `menu_server/screens/` — the app file and the two screen files the owner can switch between.
- `captures/` — screenshots taken from AppPlayer by `verify.py`.
- `verify.py`, `verify.sh` — the check.

## Open it in AppPlayer

Start the server in shared mode: `dart run bin/server.dart --http=8765` in `menu_server/`. Add a server app with URL `http://localhost:8765/mcp` (streamable HTTP). You start this server yourself, so AppPlayer does not need the path of dart. More than one player can join the same server; that is the point of this sample.

## Verify

```bash
bash verify.sh
```

Needs AppPlayer with the debug MCP on (see `tools/README.md`). The script gets the server's packages and runs `dart analyze`, then starts the server over HTTP and opens the board in the player. It swaps the screen with `board.use` from the owner's side and checks that the board draws the card screen, then asks for a missing file and two files outside `screens/` and checks that all are refused and the screen stays the same. It writes `captures/`.
