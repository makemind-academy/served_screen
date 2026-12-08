// menu_server — a server that serves the screen, not just the data for it.
//
// Every other sample here ships the screen with the app: a `.mbd` folder that
// sits next to the client. That is fine when the same person owns both. It
// stops being fine the moment the screen belongs to somebody else — a display
// in a lobby, a board in a franchise, a panel a manufacturer ships.
//
// Here the client has no screen files at all. It asks the server what to draw,
// draws it, and when the server says the screen changed it asks again. Nothing
// is rebuilt and nothing is reinstalled.
//
// Run:  dart run bin/server.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:mcp_server/mcp_server.dart';

// The board is an app with one route, and the route's page is the file that
// gets swapped. Keeping the app stable is what lets the shop's colours be
// declared once while the screen behind the route changes with no build.
const _appUri = 'ui://app';
const _screenUri = 'ui://pages/board';
const _appFile = 'screens/app.json';
const _dataUri = 'data://board';

Future<void> main(List<String> args) async {
  // Relative paths below are the server folder's, wherever the server is started from.
  Directory.current = File.fromUri(Platform.script).parent.parent;
  final result = await McpServer.createAndStart(
    config: McpServerConfig(
      name: 'Menu Board',
      version: '1.0.1',
      // The board subscribes to its screen and data; a server that pushes
      // updates has to say it takes subscriptions.
      capabilities: ServerCapabilities(
        tools: ToolsCapability(),
        resources: ResourcesCapability(subscribe: true),
        prompts: PromptsCapability(),
      ),
    ),
    transportConfig: transportFor(args),
  );

  result.fold(
    (server) {
      _Board(server).register();
      server.onDisconnect.listen((_) => exit(0));
    },
    (error) {
      stderr.writeln('menu_server failed to start: $error');
      exit(1);
    },
  );
}

class _Board {
  _Board(this.server);

  final Server server;

  /// Which screen file is live. The owner changes this; nobody reinstalls
  /// anything.
  var _live = 'screens/v1_list.json';

  final _items = <Map<String, dynamic>>[
    {'name': 'Americano', 'price': '\$3.80', 'note': 'hot / iced'},
    {'name': 'Latte', 'price': '\$4.30', 'note': 'oat +\$0.50'},
    {'name': 'Cold brew', 'price': '\$4.80', 'note': 'today only'},
    {'name': 'Scone', 'price': '\$3.20', 'note': 'baked at 8'},
  ];

  Map<String, dynamic> _data() => {
        'rows': _items,
        'shop': 'CORNER COFFEE',
        'footer': 'served from $_live',
        // The line a board carries because a café has to: what the prices
        // mean. It travels with the data, not with the layout.
        'boardRule': 'Prices include tax · beans roasted on site',
      };

  void register() {
    // The app: routes and theme. It does not change when the board does.
    server.addResource(
      uri: _appUri,
      name: 'Board app',
      description: 'The board app — its one route and the shop\'s theme',
      mimeType: 'application/json',
      handler: (uri, params) async => ReadResourceResult(
        contents: [
          ResourceContentInfo(
            uri: _appUri,
            mimeType: 'application/json',
            text: File(_appFile).readAsStringSync(),
          ),
        ],
      ),
    );

    // The screen itself, as a resource. A client that can read this needs to
    // ship nothing.
    server.addResource(
      uri: _screenUri,
      name: 'Board screen',
      description: 'The screen definition this board should draw',
      mimeType: 'application/json',
      handler: (uri, params) async => ReadResourceResult(
        contents: [
          ResourceContentInfo(
            uri: _screenUri,
            mimeType: 'application/json',
            text: File(_live).readAsStringSync(),
          ),
        ],
      ),
    );

    server.addResource(
      uri: _dataUri,
      name: 'Board data',
      description: 'What goes into the screen',
      mimeType: 'application/json',
      handler: (uri, params) async => ReadResourceResult(
        contents: [
          ResourceContentInfo(
            uri: _dataUri,
            mimeType: 'application/json',
            text: jsonEncode(_data()),
          ),
        ],
      ),
    );

    // What goes into the screen, as a tool call the page makes on init. The
    // same content is also served as `data://board` for a client that reads
    // resources instead.
    server.addTool(
      name: 'board.data',
      description: 'The rows and the lines the board prints around them',
      inputSchema: const {'type': 'object', 'properties': {}},
      handler: (args) async => CallToolResult(content: [
        TextContent(text: jsonEncode(_data())),
      ]),
    );

    server.addTool(
      name: 'board.use',
      description: 'Point the board at a different screen file',
      inputSchema: const {
        'type': 'object',
        'properties': {
          'file': {'type': 'string'},
        },
        'required': ['file'],
      },
      handler: (args) async {
        final file = args['file'] as String;
        if (!File(file).existsSync()) {
          return CallToolResult(content: [TextContent(text: 'no such screen: $file')]);
        }
        // Only screen files the owner put in screens/ may be served. The
        // resource hands the file's text to every client that reads it, so a
        // path outside that folder would publish whatever file it names.
        final screensDir = Directory('screens').resolveSymbolicLinksSync();
        final real = File(file).resolveSymbolicLinksSync();
        if (!real.startsWith('$screensDir${Platform.pathSeparator}') ||
            !real.endsWith('.json')) {
          return CallToolResult(
              content: [TextContent(text: 'not a screen file: $file')]);
        }
        _live = file;
        // Two things changed: what to draw, and what the footer says. Say both.
        server.notifyResourceUpdated(_screenUri);
        server.notifyResourceUpdated(_dataUri);
        return CallToolResult(content: [TextContent(text: 'board now draws $file')]);
      },
    );
  }
}

/// `--http=<port>` serves over streamable HTTP so that more than one client can
/// share this one process (a screen in AppPlayer and a second party on the
/// side). Without it the server speaks stdio, which is what a launcher expects.
TransportConfig transportFor(List<String> args) {
  final http = args.firstWhere((a) => a.startsWith('--http='), orElse: () => '');
  if (http.isEmpty) return const TransportConfig.stdio();
  return TransportConfig.streamableHttp(
    host: 'localhost',
    port: int.parse(http.substring('--http='.length)),
    endpoint: '/mcp',
  );
}
