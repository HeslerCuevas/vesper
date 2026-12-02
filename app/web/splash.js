// Takes the themed splash (see index.html) away once Flutter has painted its first frame.
window.addEventListener('flutter-first-frame', function () {
  var splash = document.getElementById('vesper-splash');
  if (!splash) return;
  splash.classList.add('done');
  window.setTimeout(function () { splash.remove(); }, 400);
});
