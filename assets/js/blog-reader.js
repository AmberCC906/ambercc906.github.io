(() => {
  const reader = document.querySelector('[data-reader]');
  if (!reader) return;
  const prose = reader.querySelector('.post-prose');
  const progress = document.querySelector('.post-progress');
  const bar = progress.firstElementChild;
  const header = document.querySelector('.site-header');
  let scheduled = false;
  let dirty = true;
  let distance = 0;
  function paint() {
    scheduled = false;
    const y = window.scrollY;
    if (dirty) {
      distance = prose.getBoundingClientRect().bottom + y - window.innerHeight;
      const top = header.offsetHeight;
      progress.hidden = distance <= 0;
      progress.style.top = top + 'px';
      dirty = false;
    }
    if (distance > 0) bar.style.transform = 'scaleX(' + Math.max(0, Math.min(1, y / distance)) + ')';
  }
  function schedule() {
    if (!scheduled) { scheduled = true; requestAnimationFrame(paint); }
  }
  function invalidate() {
    dirty = true;
    schedule();
  }
  if (window.ResizeObserver) {
    const observer = new ResizeObserver(invalidate);
    for (const element of [header, reader, prose]) observer.observe(element);
  }
  window.addEventListener('scroll', window.ResizeObserver ? schedule : invalidate, {passive: true});
  window.addEventListener('resize', invalidate);
  window.addEventListener('pageshow', invalidate);

  function enableCopy(button, getText) {
    const label = button.textContent;
    let timer;
    button.addEventListener('click', async () => {
      try {
        await navigator.clipboard.writeText(getText());
        button.textContent = reader.dataset.copied;
        clearTimeout(timer);
        timer = setTimeout(() => { button.textContent = label; }, 1400);
      } catch (_) { window.prompt(label, getText()); }
    });
    button.hidden = false;
  }
  const copyLink = reader.querySelector('[data-copy-link]');
  enableCopy(copyLink, () => {
    const url = new URL(document.querySelector('link[rel="canonical"]').href);
    if (document.documentElement.lang !== prose.lang) url.searchParams.set('ui', document.documentElement.lang);
    return url.href;
  });
  for (const pre of prose.querySelectorAll('pre')) {
    const block = document.createElement('div');
    block.className = 'post-code';
    pre.before(block);
    const copy = document.createElement('button');
    copy.type = 'button';
    copy.textContent = reader.dataset.copy;
    block.append(copy, pre);
    enableCopy(copy, () => pre.textContent);
  }

  paint();
  if (!window.HTMLDialogElement || !HTMLDialogElement.prototype.showModal) return;
  const images = reader.querySelectorAll('.post-prose img, .post-cover');
  if (!images.length) return;
  const dialog = document.createElement('dialog');
  dialog.className = 'post-lightbox';
  const close = document.createElement('button');
  close.type = 'button';
  close.textContent = reader.dataset.close;
  const full = document.createElement('img');
  dialog.append(close, full);
  dialog.addEventListener('click', event => { if (event.target !== full) dialog.close(); });
  for (const img of images) {
    if (img.closest('a, button')) continue;
    const image = img.closest('picture') || img;
    const zoom = document.createElement('button');
    zoom.type = 'button';
    zoom.className = 'post-zoom';
    zoom.setAttribute('aria-label', [reader.dataset.zoom, img.alt].filter(Boolean).join(' · '));
    image.before(zoom);
    zoom.append(image);
    zoom.addEventListener('click', () => {
      if (!dialog.isConnected) document.body.append(dialog);
      full.src = img.currentSrc || img.src;
      full.alt = img.alt;
      dialog.setAttribute('aria-label', img.alt || reader.dataset.zoom);
      dialog.showModal();
    });
  }
})();
