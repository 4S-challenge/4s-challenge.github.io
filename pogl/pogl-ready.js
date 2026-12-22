// Pogl 빌드 전용.
// 1) Flutter가 첫 화면을 그리면 Pogl에 플레이 영역(실제로 그리는 캔버스)을 등록하고 "플레이 가능"을 알린다.
//    이걸 안 하면 Pogl이 로딩 화면을 10초 동안 띄운 뒤에야 게임을 넘겨준다.
//    Flutter(CanvasKit)는 캔버스를 flt-glass-pane의 shadow DOM 안에 그려서, 페이지에서 바로 찾을 수 없다.
// 2) 홈 화면의 "혼자 하기" 버튼(접근성 표시 pogl-start)에 data-pogl-card="start"를 붙인다.
//    Pogl 자동 검사는 이 버튼을 눌러 게임 안으로 들어가 조작 반응을 확인한다.
//    Flutter는 접근성 요소를 다시 만들 수 있어서 바뀔 때마다 다시 붙인다.
// Pogl 밖(window.pogl 없음)에서도 표시는 붙지만, 화면이나 동작에는 영향이 없다.
(function () {
  function flutterCanvas() {
    var pane = document.querySelector('flt-glass-pane');
    var root = pane && pane.shadowRoot;
    return (root && root.querySelector('canvas')) || document.querySelector('canvas');
  }

  function markStart() {
    var marked = document.querySelectorAll('[data-pogl-card="start"]');
    var holder = document.querySelector('[flt-semantics-identifier="pogl-start"]');
    var target = holder && (holder.querySelector('[role="button"]') || holder);
    for (var i = 0; i < marked.length; i++) {
      if (marked[i] !== target) marked[i].removeAttribute('data-pogl-card');
    }
    if (target && target.getAttribute('data-pogl-card') !== 'start') {
      target.setAttribute('data-pogl-card', 'start');
    }
  }

  function watchStart() {
    markStart();
    var host = document.querySelector('flt-semantics-host') || document.body;
    new MutationObserver(markStart).observe(host, { childList: true, subtree: true, attributes: true, attributeFilter: ['flt-semantics-identifier'] });
  }

  function ready() {
    watchStart();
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
