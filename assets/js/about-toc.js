(() => {
  const nav = document.querySelector('.about-toc');
  if (!nav || !window.matchMedia) return;

  const toggle = nav.querySelector('.about-toc-toggle');
  const wide = window.matchMedia('(min-width: 64rem)');
  const links = Array.from(nav.querySelectorAll('a[href^="#"]'));
  const sections = links.map(link => document.getElementById(link.hash.slice(1)));
  if (!sections.length || sections.some(section => !section)) return;

  if (toggle) {
    const close = () => toggle.setAttribute('aria-expanded', 'false');
    toggle.hidden = false;
    nav.dataset.enhanced = '';
    toggle.addEventListener('click', () => {
      toggle.setAttribute('aria-expanded', String(toggle.getAttribute('aria-expanded') !== 'true'));
    });
    nav.addEventListener('click', event => {
      if (!wide.matches && event.target.closest('a')) close();
    });
    nav.addEventListener('keydown', event => {
      if (event.key === 'Escape' && toggle.getAttribute('aria-expanded') === 'true') {
        close();
        toggle.focus();
      }
    });
    function closeOutside(event) {
      if (!nav.contains(event.target) && toggle.getAttribute('aria-expanded') === 'true') close();
    }
    document.addEventListener('click', closeOutside);
    document.addEventListener('focusin', closeOutside);
    if (wide.addEventListener) wide.addEventListener('change', close);
    else wide.addListener(close);
  }

  let active;
  let pending = false;
  let dirty = true;
  let starts, bottom;

  function update() {
    pending = false;
    const y = window.scrollY;
    if (dirty) {
      const inset = parseFloat(getComputedStyle(sections[0]).scrollMarginTop) || 0;
      starts = sections.map(section => section.getBoundingClientRect().top + y - inset);
      bottom = document.documentElement.scrollHeight - window.innerHeight;
      dirty = false;
    }
    let index = 0;
    while (index + 1 < starts.length && starts[index + 1] <= y + 2) index++;
    // Several short sections can share the bottom of the viewport.
    if (y >= bottom - 2) {
      const target = links.findIndex(link => link.hash === location.hash);
      index = target >= 0 && starts[target] >= y - 2 ? target : links.length - 1;
    }
    if (active === links[index]) return;
    if (active) active.removeAttribute('aria-current');
    active = links[index];
    active.setAttribute('aria-current', 'location');
  }
  function schedule() {
    if (!pending) {
      pending = true;
      requestAnimationFrame(update);
    }
  }
  function invalidate() {
    dirty = true;
    schedule();
  }
  if (window.ResizeObserver) {
    const observer = new ResizeObserver(invalidate);
    for (const el of [document.body, ...sections]) observer.observe(el);
  }
  window.addEventListener('scroll', window.ResizeObserver ? schedule : invalidate, {passive: true});
  window.addEventListener('resize', invalidate);
  window.addEventListener('hashchange', schedule);
  window.addEventListener('pageshow', invalidate);
  update();
})();
