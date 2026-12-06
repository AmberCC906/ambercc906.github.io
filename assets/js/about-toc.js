(() => {
  const nav = document.querySelector('.about-toc');
  if (!nav) return;

  const toggle = nav.querySelector('.about-toc-toggle');
  const wide = window.matchMedia('(min-width: 64rem)');
  const links = Array.from(nav.querySelectorAll('a[href^="#"]'));
  const sections = links.map(link => document.getElementById(link.hash.slice(1)));
  if (!sections.length) return;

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

  function update() {
    pending = false;
    const inset = parseFloat(getComputedStyle(sections[0]).scrollMarginTop) || 0;
    let index = 0;
    for (let i = 1; i < sections.length; i++) {
      if (sections[i].getBoundingClientRect().top > inset + 2) break;
      index = i;
    }
    // Short final sections can share the viewport when the page reaches its end.
    if (window.scrollY + window.innerHeight >= document.documentElement.scrollHeight - 2) {
      const target = links.findIndex(link => link.hash === location.hash);
      index = target >= 0 && sections[target].getBoundingClientRect().top >= inset - 2
        ? target : links.length - 1;
    }
    if (active === links[index]) return;
    if (active) active.removeAttribute('aria-current');
    active = links[index];
    active.setAttribute('aria-current', 'location');
  }
  function schedule() {
    if (!pending) {
      pending = true;
      window.requestAnimationFrame(update);
    }
  }
  window.addEventListener('scroll', schedule, { passive: true });
  window.addEventListener('resize', schedule);
  window.addEventListener('hashchange', schedule);
  window.addEventListener('pageshow', schedule);
  update();
})();
