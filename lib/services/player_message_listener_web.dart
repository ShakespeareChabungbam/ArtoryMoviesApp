import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

web.HTMLIFrameElement? _findPlayerFrame(String frameId) {
  final direct = web.document.getElementById(frameId);
  if (direct != null && direct.tagName == 'IFRAME') {
    return direct as web.HTMLIFrameElement;
  }
  // Flutter can place platform views inside its glass pane's shadow DOM.
  final roots = <web.ShadowRoot>[];
  void collectRoots(web.NodeList elements) {
    for (var index = 0; index < elements.length; index++) {
      final element = elements.item(index) as web.Element;
      final shadow = element.shadowRoot;
      if (shadow != null) roots.add(shadow);
    }
  }

  collectRoots(web.document.querySelectorAll('*'));
  for (var index = 0; index < roots.length; index++) {
    final element = roots[index].getElementById(frameId);
    if (element != null && element.tagName == 'IFRAME') {
      return element as web.HTMLIFrameElement;
    }
    collectRoots(roots[index].querySelectorAll('*'));
  }
  return null;
}

void Function() listenForPlayerMessages(
    String frameId, void Function(String origin, Object? data) onMessage) {
  Timer? attachmentTimer;
  void Function()? disconnect;
  var checks = 0;
  void connect() {
    final frame = _findPlayerFrame(frameId);
    if (frame == null) {
      if (++checks < 120) {
        attachmentTimer = Timer(const Duration(milliseconds: 16), connect);
      }
      return;
    }
    disconnect = _connect(frame, onMessage);
  }

  // onWebViewCreated can run before HtmlElementView is attached to the DOM.
  connect();
  return () {
    attachmentTimer?.cancel();
    disconnect?.call();
  };
}

void Function() _connect(web.HTMLIFrameElement frame,
    void Function(String origin, Object? data) onMessage) {
  final listener = ((web.MessageEvent event) {
    // Only the active player iframe may update this playback session.
    if (event.source.strictNotEquals(frame.contentWindow).toDart) {
      return;
    }
    onMessage(event.origin, event.data.dartify());
  }).toJS;
  web.window.addEventListener('message', listener);
  if (frame.hasAttribute('sandbox')) {
    // Plugin 1.1.2 compares a Set to Sandbox.ALLOW_ALL (a List), so its
    // documented unsandboxed option cannot work. Reload only this player after
    // removing the attribute; existing navigations retain their sandbox flags.
    frame.removeAttribute('sandbox');
    frame.src = frame.src;
  }
  return () => web.window.removeEventListener('message', listener);
}
