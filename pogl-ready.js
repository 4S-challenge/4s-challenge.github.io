// Pogl 빌드 전용. Flutter가 첫 화면을 그리면 Pogl에 플레이 영역(실제로 그리는 캔버스)을 등록하고 "플레이 가능"을 알린다.
// 이걸 안 하면 Pogl이 로딩 화면을 10초 동안 띄운 뒤에야 게임을 넘겨준다.
// Flutter(CanvasKit)는 캔버스를 flt-glass-pane의 shadow DOM 안에 그려서, 페이지에서 바로 찾을 수 없다.
// Pogl 밖(window.pogl 없음)에서는 아무것도 하지 않는다.
(function () {
  function flutterCanvas() {
    var pane = document.querySelector('flt-glass-pane');
    var root = pane && pane.shadowRoot;
    return (root && root.querySelector('canvas')) || document.querySelector('canvas');
  }

  function ready() {
    var pogl = window.pogl;
    if (!pogl || !pogl.performance) return;
    try {
      var canvas = flutterCanvas();
      if (canvas) {
        pogl.performance.registerSurface(canvas, { kind: 'webgl2', primary: true });
      } else {
        pogl.performance.registerSurface(document.querySelector('flutter-view') || document.body, { kind: 'dom', primary: true });
      }
      pogl.performance.reportPlayable();
    } catch (e) {
      console.warn('pogl ready 실패', e);
    }
  }
  window.addEventListener('flutter-first-frame', ready, { once: true });
})();
