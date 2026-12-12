"""Offline extraction smoke test, independent of Jekyll and the production build."""

from pathlib import Path
import sys

from lxml import html
from readability import Document
from trafilatura import extract


def check(path, source):
    doc = html.fromstring(source)
    url = doc.cssselect('head link[rel="canonical"]')[0].get("href")
    plain = extract(source, url=url, include_links=True) or ""
    reader = html.fromstring(Document(source, url=url).summary())
    if doc.cssselect('main [data-section="home"]'):
        names = [el.text_content().strip() for el in doc.cssselect(
            '.profile-rail [itemprop="name"], .profile-rail [itemprop="alternateName"]'
        )]
        accounts = [a.get("href") for a in doc.cssselect('.profile-rail a[rel~="me"]')]
        missing = [name for name in names if name not in plain or name not in reader.text_content()]
        missing.extend(link for link in accounts if link not in plain)
        print(f"{path}: names={len(names)}, accounts={len(accounts)}, missing={missing}")
        return bool(names) and not missing

    links = {a.get("href") for a in doc.cssselect('[data-post] a[rel~="bookmark"]')}
    retained = {a.get("href") for a in reader.cssselect("a[href]")} & links
    missing = {link for link in links if link not in plain}
    print(f"{path}: Trafilatura {len(links - missing)}/{len(links)}, "
          f"Readability {len(retained)}/{len(links)} article links")
    # Readability selects a single main story and can omit other years.
    return not missing and (not links or bool(retained))


def main(root):
    results = []
    for path in sorted(root.rglob("index.html")):
        source = path.read_text(encoding="utf-8")
        if 'data-section="home"' in source or 'data-section="blog"' in source:
            results.append(check(path.relative_to(root), source))
    if not results or not all(results):
        raise SystemExit("Check rendered profiles and archive links.")


if __name__ == "__main__":
    main(Path(sys.argv[1] if len(sys.argv) > 1 else "_site"))
