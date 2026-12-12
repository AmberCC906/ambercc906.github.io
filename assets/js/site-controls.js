(() => {
  const picker = document.querySelector('.language-picker');
  if (!picker) return;

  const trigger = picker.querySelector('summary');
  const choices = Array.from(picker.querySelectorAll('a'));

  function closePicker(restoreFocus) {
    if (!picker.open) return;
    picker.open = false;
    if (restoreFocus) trigger.focus();
  }

  document.addEventListener('click', event => {
    if (!picker.contains(event.target)) closePicker(false);
  });
  document.addEventListener('focusin', event => {
    if (!picker.contains(event.target)) closePicker(false);
  });
  picker.addEventListener('keydown', event => {
    if (event.key === 'Escape' && picker.open) {
      event.preventDefault();
      closePicker(true);
      return;
    }
    if (event.key !== 'ArrowDown' && event.key !== 'ArrowUp') return;
    if (!choices.length) return;
    event.preventDefault();
    picker.open = true;
    const index = choices.indexOf(document.activeElement);
    const next = index < 0
      ? (event.key === 'ArrowDown' ? 0 : choices.length - 1)
      : (index + (event.key === 'ArrowDown' ? 1 : -1) + choices.length) % choices.length;
    choices[next].focus();
  });
  function linkToSection() {
    for (const link of picker.querySelectorAll('[data-same-section]')) {
      link.hash = window.location.hash;
    }
  }
  linkToSection();
  window.addEventListener('hashchange', linkToSection);
  picker.addEventListener('click', event => {
    if (event.target.closest('a')) closePicker(true);
  });

  const appearance = document.querySelector('[data-theme-toggle]');
  if (!appearance) return;
  const root = document.documentElement;
  const system = window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)');
  let preference;
  try { preference = localStorage.getItem('theme'); } catch (_) { /* use the system preference */ }

  function applyTheme() {
    const dark = preference === 'dark' || (preference !== 'light' && system && system.matches);
    if (dark) root.dataset.theme = 'dark';
    else root.removeAttribute('data-theme');
  }
  applyTheme();
  window.addEventListener('storage', event => {
    if (event.key !== 'theme' && event.key !== null) return;
    preference = event.newValue;
    applyTheme();
  });
  window.addEventListener('pageshow', event => {
    closePicker(false);
    if (!event.persisted) return;
    try { preference = localStorage.getItem('theme'); } catch (_) { /* keep this tab's choice */ }
    applyTheme();
    linkToSection();
  });
  appearance.addEventListener('click', () => {
    preference = root.dataset.theme === 'dark' ? 'light' : 'dark';
    try { localStorage.setItem('theme', preference); } catch (_) { /* keep the choice for this page */ }
    applyTheme();
  });
  if (system && system.addEventListener) system.addEventListener('change', applyTheme);
  else if (system && system.addListener) system.addListener(applyTheme);
})();
