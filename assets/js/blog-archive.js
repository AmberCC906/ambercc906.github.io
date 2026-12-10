(() => {
  const archive = document.querySelector('[data-archive]');
  if (!archive) return;
  const editionLinks = document.querySelectorAll('.language-picker a[data-same-section]');
  const categories = archive.querySelector('[data-categories]');
  const buttons = Array.from(categories.querySelectorAll('button'));
  const search = archive.querySelector('[data-search]');
  const year = archive.querySelector('select[data-year]');
  const groups = Array.from(archive.querySelectorAll('[data-group]'));
  const empty = archive.querySelector('[data-no-results]');
  const noResultsMessage = empty?.dataset.noResults || empty?.textContent;
  const normalize = text => text.normalize('NFKC').toLocaleLowerCase().trim();
  const rows = Array.from(archive.querySelectorAll('[data-post]'), element => ({
    element,
    path: new URL(element.querySelector('h3 a').href).pathname,
    text: normalize(element.textContent + ' ' + element.dataset.tags)
  }));
  let category = '';
  let index;
  let pending;
  categories.hidden = false;
  if (search) archive.querySelector('[data-search-tools]').hidden = false;

  function filter() {
    const words = normalize(search ? search.value : '').split(/\s+/).filter(Boolean);
    for (const row of rows) {
      const data = row.element.dataset;
      const haystack = row.text + ' ' + (index?.[row.path] || '');
      row.element.hidden = Boolean((category && category !== data.category) ||
        (year?.value && year.value !== data.year) || !words.every(word => haystack.includes(word)));
    }
    for (const group of groups) group.hidden = !group.querySelector('[data-post]:not([hidden])');
    for (const button of buttons) button.setAttribute('aria-pressed', String(button.value === category));
    if (empty) {
      const hide = rows.some(row => !row.element.hidden) || Boolean(words.length && pending);
      if (empty.hidden !== hide) {
        empty.hidden = hide;
        empty.textContent = hide ? '' : noResultsMessage;
      }
    }
  }

  function withFilters(href) {
    const url = new URL(href);
    for (const [key, value] of [['category', category], ['year', year?.value], ['q', search?.value.trim()]]) {
      if (value) url.searchParams.set(key, value);
      else url.searchParams.delete(key);
    }
    return url.href;
  }

  function update() {
    for (const link of editionLinks) link.href = withFilters(link.href);
    if (search?.value.trim() && !index && !pending && archive.dataset.index) {
      pending = fetch(archive.dataset.index)
        .then(response => { if (!response.ok) throw Error(); return response.json(); })
        .then(entries => { index = Object.fromEntries(Object.entries(entries).map(([key, text]) => [key, normalize(text)])); })
        .catch(() => { /* Titles, summaries and tags remain searchable offline. */ })
        .finally(() => { pending = null; filter(); });
    }
    filter();
  }

  function restore() {
    const params = new URLSearchParams(location.search);
    category = buttons.some(button => button.value === params.get('category')) ? params.get('category') : '';
    if (search) search.value = params.get('q') || '';
    if (year) year.value = params.get('year') || '';
    update();
  }

  function save(push) {
    const href = withFilters(location.href);
    if (href !== location.href) history[push ? 'pushState' : 'replaceState'](null, '', href);
    update();
  }
  buttons.forEach(button => button.addEventListener('click', () => { category = button.value; save(true); }));
  year?.addEventListener('change', () => save(true));
  search?.addEventListener('input', () => save(false));
  window.addEventListener('popstate', restore);
  restore();
})();
