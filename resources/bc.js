

function showhide(id) {
  e = document.getElementById(id);
  e.style.display = e.style.display == 'none' ? '' : 'none';
}

function shapewrap() {
  document.querySelectorAll('img.shape-wrap').forEach(img => {
    img.style.shapeOutside = `url(${img.src})`;
  });
}

(function () {
  const KEY = "textScale";
  const STEP = 1.1, MIN = 0.6, MAX = 2.2;

  function getScale() {
    return parseFloat(localStorage.getItem(KEY)) || 1;
  }

  function applyScale(scale) {
    const html = document.documentElement;
    html.style.fontSize = "";
    const base = parseFloat(getComputedStyle(html).fontSize);
    html.style.fontSize = (base * scale) + "px";
  }

  function changeScale(factor) {
    const scale = Math.min(MAX, Math.max(MIN, getScale() * factor));
    localStorage.setItem(KEY, scale);
    applyScale(scale);
  }

  function makeNormal() {
    localStorage.removeItem(KEY);
    document.documentElement.style.fontSize = "";
    //html.style.fontSize = "";
  }


  applyScale(getScale());

  document.addEventListener("click", e => {
    if (e.target.closest("#text-larger"))  changeScale(STEP);
    if (e.target.closest("#text-smaller")) changeScale(1 / STEP);
    if (e.target.closest("#text-normal"))  makeNormal();
  });
})();

window.onload = shapewrap;
