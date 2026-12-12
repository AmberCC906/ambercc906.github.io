// Count the original work once, when an article is actually visible.
(() => {
  const slot = document.querySelector('[data-post-views]');
  if (!slot || !window.fetch) return;
  async function record() {
    if (document.hidden || document.prerendering) return;
    document.removeEventListener('visibilitychange', record);
    document.removeEventListener('prerenderingchange', record);
    const controller = window.AbortController && new AbortController();
    let timer;
    try {
      const url = new URL(slot.dataset.postViews);
      if (url.origin !== location.origin) return;
      if (controller) timer = setTimeout(() => controller.abort(), 8000);
      const response = await fetch('https://cdn.busuanzi.cc/api.php', {
        method: 'POST', credentials: 'omit', referrerPolicy: 'no-referrer',
        signal: controller ? controller.signal : undefined,
        body: JSON.stringify({url: url.href, referrer: ''})
      });
      if (!response.ok) return;
      const count = (await response.json()).busuanzi_page_pv;
      if (!/^\d+$/.test(String(count))) return;
      slot.querySelector('span').textContent = Number(count).toLocaleString(document.documentElement.lang);
      slot.hidden = false;
    } catch (_) { /* A failed counter should not interrupt reading. */ }
    finally { clearTimeout(timer); }
  }
  document.addEventListener('visibilitychange', record);
  document.addEventListener('prerenderingchange', record);
  record();
})();
