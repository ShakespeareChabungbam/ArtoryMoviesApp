// Native WebViews can receive pointer events before Flutter does. Observe
// activity in every frame so embedded players can reveal the toolbar too.
const playerActivityScript = r'''
(() => {
  let lastMove = -Infinity;
  const activity = (event) => {
    if (!event.isTrusted) return;
    const now = performance.now();
    if (event.type === 'pointermove' && now - lastMove < 200) return;
    const bridge = window.flutter_inappwebview;
    if (!bridge || typeof bridge.callHandler !== 'function') return;
    lastMove = now;
    bridge.callHandler('artoryPlayerActivity').catch(() => {});
  };
  for (const type of ['pointermove', 'pointerdown', 'keydown', 'touchstart']) {
    window.addEventListener(type, activity, {capture: true, passive: true});
  }
})();
''';

// Capture media events in each frame, including videos added by HLS players
// after the document loads. A loaded page alone does not mean video is playing.
const playerPlaybackScript = r'''
(() => {
  let pending;
  let lastProgress = -Infinity;
  const report = (state) => {
    const bridge = window.flutter_inappwebview;
    if (!bridge || typeof bridge.callHandler !== 'function') {
      pending = state;
      return;
    }
    bridge.callHandler('artoryPlayerPlayback', {state, url: location.href}).catch(() => {});
  };
  window.addEventListener('flutterInAppWebViewPlatformReady', () => {
    if (pending) {
      const state = pending;
      pending = undefined;
      report(state);
    }
  });
  const observe = (type, state, accepts = () => true) => {
    document.addEventListener(type, (event) => {
      const video = event.target;
      if (!(video instanceof HTMLVideoElement) || !accepts(video)) return;
      report(state);
    }, true);
  };
  observe('playing', 'playing');
  observe('waiting', 'buffering', (video) => !video.paused && !video.ended);
  observe('stalled', 'buffering', (video) => !video.paused && !video.ended);
  observe('seeking', 'buffering', (video) => !video.paused && !video.ended);
  observe('pause', 'paused', (video) => !video.error);
  observe('ended', 'ended');
  observe('error', 'error', (video) => video.error && video.error.code !== 1);
  document.addEventListener('timeupdate', (event) => {
    const video = event.target;
    if (!(video instanceof HTMLVideoElement) || video.paused || video.ended ||
        video.seeking || video.readyState < 3) return;
    const now = performance.now();
    if (now - lastProgress < 1000) return;
    lastProgress = now;
    report('playing');
  }, true);
})();
''';
