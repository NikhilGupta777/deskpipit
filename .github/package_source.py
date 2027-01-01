"""Create a DeskPipit source preview from committed Git objects only."""
import argparse
from hashlib import sha256
from io import BytesIO
from pathlib import Path
import re
import subprocess
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parents[1]
COMMON = ROOT / "libs/hbb_common"


def git(folder, *args):
    return subprocess.check_output(["git", *args], cwd=folder)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("tag")
    parser.add_argument("destination", type=Path)
    args = parser.parse_args()
    if not re.fullmatch(r"v[0-9]+\.[0-9]+\.[0-9]+-preview\.[0-9]+", args.tag):
        parser.error("Expected a preview tag, for example v0.1.0-preview.1")
    dest = args.destination.resolve()
    if dest.is_relative_to(ROOT):
        parser.error("Choose a destination outside the repository")
    commit = git(ROOT, "rev-parse", "HEAD").decode().strip()
    common = git(ROOT, "rev-parse", "HEAD:libs/hbb_common").decode().strip()
    if git(COMMON, "rev-parse", "HEAD").decode().strip() != common:
        parser.error("Initialize the pinned submodule with git submodule update --init")
    if git(ROOT, "status", "--porcelain", "--untracked-files=no"):
        parser.error("Commit or set aside tracked changes first")
    dest.mkdir(parents=True, exist_ok=True)
    name = "DeskPipit-" + args.tag
    result = dest / (name + "-source.zip")
    checksum = result.with_suffix(".zip.sha256")
    if result.exists() or checksum.exists():
        parser.error("Use a new destination to preserve existing release files")
    sources = [
        (ROOT, commit, "", []),
        (COMMON, common, "libs/hbb_common/", ["Cargo.toml", "build.rs", "src", "protos", "examples"]),
    ]
    with ZipFile(result, "x", compression=ZIP_DEFLATED) as out:
        for folder, sha, subpath, paths in sources:
            payload = git(folder, "archive", "--format=zip", sha, "--", *paths)
            with ZipFile(BytesIO(payload)) as src:
                for entry in src.infolist():
                    if entry.is_dir():
                        continue
                    path = Path(entry.filename)
                    if (path.is_absolute() or ".." in path.parts or ".git" in path.parts
                            or path.suffix.lower() in {".pem", ".key", ".pfx", ".p12", ".jks", ".apk", ".exe", ".keystore"}
                            or path.name in {".env", "approved-phones.json", "sign-ins.json", "key.properties", "id_ed25519"}):
                        raise ValueError("Unexpected release file: " + entry.filename)
                    data = src.read(entry)
                    entry.filename = name + "/" + subpath + entry.filename
                    out.writestr(entry, data)
        info = out.getinfo(name + "/README.md")
        meta = ZipInfo(name + "/SOURCE.txt", info.date_time)
        out.writestr(meta, f"DeskPipit {args.tag}\nSource commit {commit}\nhbb_common {common}\n"
                     "Source preview only. See README.md and .github/RELEASE.md.\n"
                     "For upstream tests and fixtures use a recursive clone of this tag.\n")
    with ZipFile(result) as archive:
        if archive.testzip() or len(archive.namelist()) != len(set(archive.namelist())):
            raise ValueError("Archive failed integrity checks")
        for path in ["Cargo.toml", "Cargo.lock", "LICENCE", "NOTICE.txt", "libs/hbb_common/Cargo.toml",
                     "docs/GUIDE.md", "docs/GUIDE.hi.md", "docs/HANDOFF.md", "README.md"]:
            archive.getinfo(name + "/" + path)
    digest = sha256(result.read_bytes()).hexdigest()
    with checksum.open("x", encoding="utf-8", newline="\n") as stream:
        stream.write(f"{digest}  {result.name}\n")
    print(commit, result.name, digest)


if __name__ == "__main__":
    main()
