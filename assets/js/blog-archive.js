(() => {
  const archive = document.querySelector('[data-archive]');
  if (!archive || !window.URLSearchParams || !window.URL) return;
  const editionLinks = document.querySelectorAll('.language-picker a[data-same-section]');
  const categories = archive.querySelector('[data-categories]');
  const buttons = Array.from(categories.querySelectorAll('button'));
  const search = archive.querySelector('[data-search]');
  const year = archive.querySelector('select[data-year]');
  const empty = archive.querySelector('[data-no-results]');
  const normalize = value => (value.normalize ? value.normalize('NFKC') : value).toLowerCase().trim();
  const groups = Array.from(archive.querySelectorAll('[data-group]'), group => ({
    group,
    rows: Array.from(group.querySelectorAll('[data-post]'), element => ({
      element,
      category: element.dataset.category,
      year: element.dataset.year,
      text: normalize(element.textContent + ' ' + element.dataset.tags)
    }))
  }));
  let category = '';
  let loaded = false;
  let pending = false;
  if (!search) return;
  categories.hidden = false;
  archive.querySelector('[data-search-tools]').hidden = false;

  function filter() {
    const words = normalize(search.value).split(/\s+/).filter(Boolean);
    const selectedYear = year.value;
    let any = false;
    for (const {group, rows} of groups) {
      let visible = false;
      for (const row of rows) {
        const match = (!category || category === row.category) &&
          (!selectedYear || selectedYear === row.year) && words.every(word => row.text.includes(word));
        if (row.element.hidden === match) row.element.hidden = !match;
        if (match) visible = true;
      }
      if (group.hidden === visible) group.hidden = !visible;
      if (visible) any = true;
    }
    for (const button of buttons) {
      const pressed = String(button.value === category);
      if (button.getAttribute('aria-pressed') !== pressed) button.setAttribute('aria-pressed', pressed);
    }
    const hide = any || (pending && words.length > 0);
    if (empty.hidden !== hide) {
      empty.hidden = hide;
      empty.textContent = hide ? '' : empty.dataset.noResults;
    }
  }

  // The index may contain Unicode paths. Normalize both sides, ignoring the UI query.
  function pathOf(url) {
    const path = new URL(url, location.href).pathname;
    try { return decodeURI(path); } catch (_) { return path; }
  }

  // One request per archive. XHR has a native timeout even without AbortController.
  function loadIndex() {
    if (loaded || pending || !archive.dataset.index) return;
    const request = new XMLHttpRequest();
    request.open('GET', archive.dataset.index);
    request.responseType = 'json';
    request.timeout = 8000;
    request.onloadend = () => {
      pending = false;
      const entries = request.response;
      if (request.status === 200 && entries && typeof entries === 'object') {
        const index = new Map();
        for (const key of Object.keys(entries)) {
          if (typeof entries[key] === 'string') index.set(pathOf(key), normalize(entries[key]));
        }
        for (const {rows} of groups) {
          for (const row of rows) {
            // Translations share the default archive's key. The link still opens the preferred edition.
            const key = row.element.dataset.searchPath || row.element.querySelector('a[rel~=bookmark]').href;
            const body = index.get(pathOf(key));
            if (body) row.text += ' ' + body;
          }
        }
        loaded = true;
      }
      // Read the current filters, including edits made while the index was loading.
      filter();
    };
    pending = true;
    request.send();
  }

  function withFilters(href) {
    const url = new URL(href);
    for (const [key, value] of [['category', category], ['year', year.value], ['q', search.value.trim()]]) {
      if (value) url.searchParams.set(key, value);
      else url.searchParams.delete(key);
    }
    return url.href;
  }

  function update() {
    if (search.value.trim()) loadIndex();
    filter();
    for (const link of editionLinks) {
      const href = withFilters(link.href);
      if (link.href !== href) link.href = href;
    }
  }

  function restore() {
    const params = new URLSearchParams(location.search);
    const selected = params.get('category');
    category = buttons.some(button => button.value === selected) ? selected : '';
    search.value = params.get('q') || '';
    year.value = params.get('year') || '';
    if (year.selectedIndex < 0) year.selectedIndex = 0;
    update();
  }

  function save(push) {
    const href = withFilters(location.href);
    if (href !== location.href) {
      try { history[push ? 'pushState' : 'replaceState'](null, '', href); }
      catch (_) { /* Some browsers rate-limit history changes. */ }
    }
    update();
  }
  buttons.forEach(button => button.addEventListener('click', () => { category = button.value; save(true); }));
  year.addEventListener('change', () => save(true));
  search.addEventListener('input', event => { if (!event.isComposing) save(false); });
  search.addEventListener('compositionend', () => save(false));
  window.addEventListener('popstate', restore);
  restore();
})();
