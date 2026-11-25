// Idioma de las páginas legales: el mismo que eligió en el juego o en la portada (roa_idioma),
// si no el del navegador; si no es es/pt, inglés. Sin JS se ven los tres idiomas.
(function () {
  var secs = document.querySelectorAll('section[lang]');
  function show(l) {
    secs.forEach(function (s) { s.className = s.lang === l ? 'on' : ''; });
    document.documentElement.lang = l;
    document.querySelectorAll('.lang button').forEach(function (b) {
      b.setAttribute('aria-pressed', b.getAttribute('data-l') === l ? 'true' : 'false');
    });
  }
  var l = '';
  try { l = localStorage.getItem('roa_idioma') || ''; } catch (e) {}
  if (!l) l = (navigator.language || 'en').slice(0, 2).toLowerCase();
  show(l === 'es' || l === 'pt' ? l : 'en');
  document.querySelectorAll('.lang button').forEach(function (b) {
    b.addEventListener('click', function () {
      var v = b.getAttribute('data-l');
      try { localStorage.setItem('roa_idioma', v); } catch (e) {}
      show(v);
    });
  });
})();
