"""Compare the deployed Pages artifact with the last acknowledged IndexNow snapshot."""
import argparse
import hashlib
import json
import re
import sys
import tarfile
import time
from pathlib import Path
from urllib.error import HTTPError, URLError
from urllib.parse import unquote, urlsplit
from urllib.request import Request, urlopen
from xml.etree import ElementTree


def deployed_pages(artifact, origin):
    pages = {}
    with tarfile.open(artifact) as archive:
        files = {m.name.removeprefix("./"): m for m in archive if m.isfile()}
        keys = [p[:-4] for p in files if re.fullmatch(r"[0-9a-f]{32}\.txt", p)]
        key, = keys
        if archive.extractfile(files[key + ".txt"]).read().decode().strip() != key:
            raise ValueError("IndexNow key contents do not match the filename")
        sitemap = ElementTree.parse(archive.extractfile(files["sitemap.xml"]))
        for loc in sitemap.findall("{*}url/{*}loc"):
            url = loc.text.strip()
            parts = urlsplit(url)
            if parts.scheme + "://" + parts.netloc != origin or parts.query or parts.fragment:
                raise ValueError(f"Unexpected sitemap URL: {url}")
            path = unquote(parts.path).lstrip("/")
            if parts.path.endswith("/"):
                path += "index.html"
            body = archive.extractfile(files[path]).read()
            if path.endswith(".html"):
                # Only the revision in local asset attributes changes on every build.
                body = re.sub(rb'((?:src|href|data-index)="[^"]*?)\?v=[a-f0-9]{12}(?=")', rb'\1', body)
            pages[url] = hashlib.sha256(body).hexdigest()
    return key, pages


def submit(origin, key, urls):
    payload = {"host": urlsplit(origin).netloc, "key": key,
               "keyLocation": f"{origin}/{key}.txt", "urlList": urls}
    request = Request("https://api.indexnow.org/indexnow", json.dumps(payload).encode(),
                      headers={"Content-Type": "application/json; charset=utf-8"})
    for attempt in range(4):
        try:
            with urlopen(request, timeout=30) as response:
                if response.status not in (200, 202):
                    raise ValueError(f"Unexpected IndexNow response: {response.status}")
                print(f"IndexNow HTTP {response.status} for {len(urls)} URL(s)", flush=True)
                return
        except HTTPError as error:
            if error.code not in (408, 429, 500, 502, 503, 504) or attempt == 3:
                raise
            delay = error.headers.get("Retry-After", "")
        except (URLError, TimeoutError):
            if attempt == 3:
                raise
            delay = ""
        time.sleep(int(delay) if delay.isdecimal() and int(delay) <= 180 else 5 * 2**attempt)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("artifact", type=Path)
    parser.add_argument("state", type=Path)
    parser.add_argument("origin")
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()
    key, current = deployed_pages(args.artifact, args.origin)
    previous = json.loads(args.state.read_text()) if args.state.exists() else {}
    changes = sorted(url for url in current.keys() | previous.keys()
                     if current.get(url) != previous.get(url))
    if any(urlsplit(url).netloc != urlsplit(args.origin).netloc for url in changes):
        sys.exit("IndexNow state belongs to another host")
    print(f"{len(changes)} changed URL(s) across {len(current)} published pages", flush=True)
    if args.dry_run:
        print("\n".join(changes))
        return
    for start in range(0, len(changes), 10000):
        submit(args.origin, key, changes[start:start + 10000])
    args.state.write_text(json.dumps(current, sort_keys=True) + "\n")


if __name__ == "__main__":
    main()
