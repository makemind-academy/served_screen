#!/usr/bin/env python3
"""served-screen: the client ships no screen file; the owner swaps the screen on the server and the board draws the new one the next time it asks."""
import os
import sys
import time

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "tools"))
from appplayer import AppPlayer  # noqa: E402
from mcpclient import HttpServer, serve_http  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
SERVER = os.path.join(HERE, "menu_server")
CAP = os.path.join(HERE, "captures")

PORT, URL = 8765, "http://localhost:8765/mcp"
with serve_http(["dart", "run", "bin/server.dart", f"--http={PORT}"], cwd=SERVER, port=PORT):
    owner = HttpServer(URL)
    assert "ui://pages/board" in owner.resources()
    v1 = owner.read("ui://pages/board")

    ap = AppPlayer()
    ap.register_http_server("com.makemind.sample.menu_board", "Menu board", URL)
    ap.restart()
    ap.open_server("com.makemind.sample.menu_board")
    ap.wait_text("Americano")
    ap.expect_text("v1_list.json")
    ap.expect_aligned("$", min_rows=4)
    ap.shot(f"{CAP}/01_as_served.png")

    print("owner:", owner.call_text("board.use", {"file": "screens/v2_cards.json"}))
    v2 = owner.read("ui://pages/board")
    assert v1 != v2, "the served screen must have changed"
    ap.restart()                                      # the board asks again
    ap.open_server("com.makemind.sample.menu_board")
    ap.wait_text("v2_cards.json")
    ap.expect_text("Americano")
    ap.shot(f"{CAP}/02_after_swap.png")

    print("owner asks for a file that is not there:", owner.call_text("board.use", {"file": "screens/v9.json"}))
    assert owner.read("ui://pages/board") == v2, "a bad request must not change the board"
    for outside in ("../README.md", "/etc/hosts"):
        answer = owner.call_text("board.use", {"file": outside})
        print("a file outside screens/:", answer)
        assert answer.startswith("not a screen file"), answer
        assert owner.read("ui://pages/board") == v2, "a file outside screens/ must never be served"
print("served-screen: screen swapped on the server, board drew the new one, bad request changed nothing")
