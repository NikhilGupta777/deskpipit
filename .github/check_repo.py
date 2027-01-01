"""Fast, offline checks for the DeskPipit GitHub repository. Run at the root."""
from pathlib import Path
import re
import subprocess
from urllib.parse import unquote, urlsplit

ROOT = Path(__file__).resolve().parents[1]
tracked = set(subprocess.check_output(
    ["git", "ls-files", "-z"], cwd=ROOT).decode().split("\0")) - {""}
issues = []


def check(value, message):
    if not value:
        issues.append(message)


def local_target(path, target):
    url = urlsplit(target)
    if url.scheme or url.netloc or not url.path:
        return
    dest = (path.parent / unquote(url.path)).resolve()
    if not dest.is_relative_to(ROOT):
        issues.append(f"{path.name} links outside the checkout")
        return
    rel = dest.relative_to(ROOT).as_posix()
    check(rel in tracked or any(f.startswith(rel + "/") for f in tracked),
          f"{path.name} links to missing {rel}")


check("Cargo.lock" in tracked, "Missing workspace lockfile")
check("libs/hbb_common" in tracked, "Missing hbb_common gitlink")
for f in sorted(tracked):
    if f.startswith("libs/") and f.endswith("/Cargo.lock"):
        check(False, f"Review nested lockfile {f} against the workspace manifest")
    if f.endswith((".jks", ".keystore", ".pfx", ".p12", ".apk", ".exe")) or (
        Path(f).name in {".env", "approved-phones.json", "sign-ins.json", "key.properties", "id_ed25519"}
        or f.startswith("server/data/")
    ):
        check(False, f"Private state or installer tracked at {f}")
    path = ROOT / f
    if f.endswith(".md") and ("/" not in f or f.startswith("docs/")):
        for target in re.findall(r"\]\(([^)\s]+)\)", path.read_text(encoding="utf-8")):
            local_target(path, target)
    if f.startswith(".github/") and f.endswith((".yml", ".yaml")):
        body = path.read_text(encoding="utf-8")
        for name in re.findall(r"(?m)^\s*(?:-\s*)?uses:\s*([^\s#]+)", body):
            if name.startswith("./"):
                check(name[2:] in tracked or name[2:] + "/action.yml" in tracked,
                      f"Missing local action {name} in {f}")
            else:
                check(re.fullmatch(r"[^@]+@[A-Fa-f0-9]{40}", name),
                      f"Pin {name} to a commit in {f}")
        if f.startswith(".github/ISSUE_TEMPLATE/"):
            check("MyDesk" not in body, f"Outdated name in {f}")

build = (ROOT / ".github/workflows/mydesk.yml").read_text(encoding="utf-8")
before, separator, signing = build.partition("\n  sign-android:")
check(separator and "secrets.ANDROID_" not in before, "Signing secrets outside the signing job")
check("environment: android-signing" in signing and "github.event.repository.private" in signing,
      "Missing private signing boundary")
check("refs/heads/master" not in build, "Hard-coded upstream branch")
if issues:
    raise SystemExit("\n".join(issues))
print(f"Checked {len(tracked)} tracked entries, documentation links and workflow boundaries.")
