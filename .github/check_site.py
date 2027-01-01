"""Check the static project pages without making external requests."""
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import urlsplit
from xml.etree import ElementTree
import json

ROOT = Path("docs").resolve()
BASE = "https://nikhilgupta777.github.io/deskpipit/"


class Page(HTMLParser):
    def __init__(self, path):
        super().__init__()
        self.path = path
        self.canonical = None
        self.schema = None
        self.json = False

    def handle_starttag(self, tag, attributes):
        attrs = dict(attributes)
        if tag == "link" and attrs.get("rel") == "canonical":
            self.canonical = attrs["href"]
        if tag == "script" and attrs.get("type") == "application/ld+json":
            self.json = True
        if tag == "img":
            assert "alt" in attrs, self.path
        for key in ("href", "src", "poster"):
            href = attrs.get(key, "")
            url = urlsplit(href)
            if not url.path or url.scheme or url.netloc:
                continue
            local = (self.path.parent / url.path).resolve()
            if local.is_dir():
                local /= "index.html"
            assert local.is_relative_to(ROOT) and local.is_file(), local

    def handle_data(self, text):
        if self.json:
            self.schema = json.loads(text)

    def handle_endtag(self, tag):
        if tag == "script":
            self.json = False


urls = set()
for path in ROOT.rglob("index.html"):
    page = Page(path)
    page.feed(path.read_text(encoding="utf-8"))
    url = BASE + path.relative_to(ROOT).as_posix().removesuffix("index.html")
    assert page.canonical == url == page.schema["url"], path
    for key in ("thumbnailUrl", "contentUrl"):
        if key in page.schema:
            assert (ROOT / page.schema[key].removeprefix(BASE)).is_file()
    urls.add(url)
sitemap = ElementTree.parse(ROOT / "sitemap.xml")
assert urls == {node.text for node in sitemap.findall(".//{*}loc")}
print("Validated", len(urls), "pages")
