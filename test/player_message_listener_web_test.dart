@TestOn('browser')
library;

import 'dart:async';
import 'dart:js_interop';

import 'package:artory_movies/services/player_message_listener_web.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:web/web.dart' as web;

void main() {
  test('connects a player inside Flutter shadow DOM and removes its sandbox',
      () {
    final host = web.HTMLDivElement();
    final root = host.attachShadow(web.ShadowRootInit(mode: 'open'));
    final frame = web.HTMLIFrameElement()
      ..id = 'artory-shadow-player'
      ..src = 'about:blank'
      ..setAttribute('sandbox', 'allow-scripts allow-same-origin');
    root.append(frame);
    web.document.body!.append(host);
    addTearDown(() => host.remove());

    final received = <String>[];
    final disconnect = listenForPlayerMessages(frame.id, (origin, data) {
      received.add(origin);
    });
    addTearDown(disconnect);
    expect(frame.hasAttribute('sandbox'), isFalse);

    web.window.dispatchEvent(web.MessageEvent(
        'message',
        web.MessageEventInit(
            origin: 'https://vidsrc.sh',
            source: frame.contentWindow,
            data: 'playing'.toJS)));
    expect(received, ['https://vidsrc.sh']);

    web.window.dispatchEvent(web.MessageEvent(
        'message',
        web.MessageEventInit(
            origin: 'https://unrelated.example',
            source: web.window,
            data: 'playing'.toJS)));
    expect(received, hasLength(1));

    disconnect();
    web.window.dispatchEvent(web.MessageEvent(
        'message',
        web.MessageEventInit(
            origin: 'https://vidsrc.sh',
            source: frame.contentWindow,
            data: 'playing'.toJS)));
    expect(received, hasLength(1));
  });

  test('a missing player does not subscribe to global messages', () {
    var received = false;
    final disconnect = listenForPlayerMessages('missing-player', (_, __) {
      received = true;
    });
    addTearDown(disconnect);
    web.window.dispatchEvent(web.MessageEvent('message',
        web.MessageEventInit(source: web.window, data: 'playing'.toJS)));
    expect(received, isFalse);
  });

  test('connects when the creation callback runs before DOM attachment',
      () async {
    final disconnect =
        listenForPlayerMessages('artory-delayed-player', (_, __) {});
    addTearDown(disconnect);
    final host = web.HTMLDivElement();
    final root = host.attachShadow(web.ShadowRootInit(mode: 'open'));
    final frame = web.HTMLIFrameElement()
      ..id = 'artory-delayed-player'
      ..src = 'about:blank'
      ..setAttribute('sandbox', 'allow-scripts');
    root.append(frame);
    web.document.body!.append(host);
    addTearDown(() => host.remove());
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(frame.hasAttribute('sandbox'), isFalse);
  });

  test('accepts a real cross-origin window without Dart property access',
      () async {
    final frame = web.HTMLIFrameElement()..id = 'artory-cross-origin-player';
    web.document.body!.append(frame);
    addTearDown(() => frame.remove());
    final received = Completer<String>();
    final disconnect = listenForPlayerMessages(frame.id, (origin, data) {
      if (data == 'ready' && !received.isCompleted) received.complete(origin);
    });
    addTearDown(disconnect);
    frame.src =
        'data:text/html,<script>parent.postMessage("ready","*")</script>';
    expect(await received.future.timeout(const Duration(seconds: 5)), 'null');
  });
}
