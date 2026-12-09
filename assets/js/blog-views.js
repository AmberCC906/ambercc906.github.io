// Each edition records one view against the original post’s permanent URL.
(async () => {
  const slot = document.querySelector('[data-post-views]');
  if (!slot) return;
  try {
    const url = new URL(slot.dataset.postViews || document.querySelector('link[rel="canonical"]')?.href);
    if (url.origin !== location.origin) return;
    const response = await fetch('https://cdn.busuanzi.cc/api.php', {
      method: 'POST', credentials: 'omit', referrerPolicy: 'no-referrer',
      body: JSON.stringify({url: url.href, referrer: ''})
    });
    if (!response.ok) return;
    const count = (await response.json()).busuanzi_page_pv;
    if (!/^\d+$/.test(String(count))) return;
    slot.querySelector('span').textContent = Number(count).toLocaleString(document.documentElement.lang);
    slot.hidden = false;
  } catch { /* A failed counter should not interrupt reading. */ }
})();
