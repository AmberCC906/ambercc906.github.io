// Count a published article using its permanent URL, including visits through a language menu.
(async () => {
  const slot = document.querySelector('[data-post-views]');
  const canonical = document.querySelector('link[rel="canonical"]');
  if (!slot || !canonical || new URL(canonical.href).origin !== location.origin) return;
  try {
    const response = await fetch('https://cdn.busuanzi.cc/api.php', {
      method: 'POST', credentials: 'omit', referrerPolicy: 'no-referrer',
      body: JSON.stringify({url: canonical.href, referrer: ''})
    });
    if (!response.ok) return;
    const count = (await response.json()).busuanzi_page_pv;
    if (!/^\d+$/.test(String(count))) return;
    slot.querySelector('span').textContent = Number(count).toLocaleString(document.documentElement.lang);
    slot.hidden = false;
  } catch { /* A failed counter should not interrupt reading. */ }
})();
