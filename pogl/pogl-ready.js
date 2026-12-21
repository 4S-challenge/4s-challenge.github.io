// Pogl 빌드 전용. Flutter가 첫 화면을 그리면 Pogl에 플레이 영역을 등록하고 "플레이 가능"을 알린다.
// 이걸 안 하면 Pogl이 로딩 화면을 10초 동안 띄운 뒤에야 게임을 넘겨준다.
// Pogl 밖(window.pogl 없음)에서는 아무것도 하지 않는다.
(function () {
  function ready() {
    var pogl = window.pogl;
    if (!pogl || !pogl.performance) return;
    try {
      var surface = document.querySelector('flutter-view') || document.querySelector('flt-glass-pane') || document.body;
      pogl.performance.registerSurface(surface, { kind: 'dom', primary: true });
      pogl.performance.reportPlayable();
    } catch (e) {
      console.warn('pogl ready 실패', e);
    }
  }
  window.addEventListener('flutter-first-frame', ready, { once: true });
})();
