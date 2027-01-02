"""Private, read-only 37C candidate. No installation, tag or upload operation."""
import argparse
from hashlib import sha256
from io import BytesIO
import json
from pathlib import Path
import sys
from tempfile import TemporaryDirectory
from zipfile import ZipFile

from tools import addon

SOURCE = "43003b08a8643cb7f5c266c3cb2e2657ac8fd6d7"
FIELD_SHA = "4249fa3e6bbf3481652ec040b028f5e05d28ebbd2bde306d727dbfd46e852436"
VERSION = "0.22.0-preview.1"
ASSET = f"{addon.NAME}-{VERSION}.zip"
REVIEW = addon.ROOT / "docs" / "preview-37C.json"
NOTES = addon.ROOT / "docs" / "release-notes-37C.md"


def digest(data):
    return sha256(data).hexdigest()


def package():
    """Pin the field ZIP and fail closed even if a manifest marker fails to load."""
    field = addon.package(field=True)
    if digest(field) != FIELD_SHA:
        raise ValueError("the 37B diagnostic input changed, review a new candidate")
    changes = {
        # The shared adapter also serves full builds. This candidate may
        # never inherit their host observer or other commands on marker loss.
        "Adapters.lua": [("local addon, ns = ...\n", 'local addon, ns = ...\n'
                          'if ns.FieldReadOnly ~= "standard" and ns.FieldReadOnly ~= "Camelot" '
                          'then ns.blocked = true end\n')],
        "Diagnostics.lua": [('local VERSION = "0.22.0-dev"', f'local VERSION = "{VERSION}"'),
                            ("phase=37B", "phase=37C")],
        **{toc: [("## Version: 0.22.0-dev", f"## Version: {VERSION}"),
                 ("(Diagnostics only)", "(Developer Preview)")] for toc in addon.TOCS},
    }
    output = BytesIO()
    with ZipFile(BytesIO(field)) as source, ZipFile(output, "w") as archive:
        for info in source.infolist():
            data = source.read(info)
            for before, after in changes.pop(info.filename.removeprefix(addon.NAME + "/"), ()):
                if data.count(before.encode()) != 1:
                    raise ValueError(f"unexpected metadata in {info.filename}")
                data = data.replace(before.encode(), after.encode())
            archive.writestr(info, data)
    if changes:
        raise ValueError("missing candidate metadata")
    return output.getvalue()


def record(data):
    return {"bytes": len(data), "sha256": digest(data)}


def manifest(data):
    with ZipFile(BytesIO(data)) as archive:
        files = {entry.filename: record(archive.read(entry)) for entry in archive.infolist()}
    return {
        "schema": 1,
        "product": "Polestar Companion",
        "scope": "Private Developer Preview, read-only diagnostics",
        "version": VERSION,
        "source": {"repository": "https://github.com/Syntax555/PolestarCompanion",
                   "addonCommit": SOURCE, "fieldZipSha256": FIELD_SHA,
                   "recipe": "tools/preview.py", "recipeSha256": digest(Path(__file__).read_bytes())},
        "asset": {"name": ASSET, **record(data), "files": files},
        "notes": {"path": "docs/" + NOTES.name, **record(NOTES.read_bytes())},
        "referenceOnly": {"client": "1.60.1", "build": 70790, "interface": 16001,
                          "optionalHost": "Polestar 0.5.1",
                          "hostCommit": "79cbcf04f8bce5496ad9e2faecb8aca1255f2cab",
                          "hostZipSha256": "b0e25a8f6e8e354f6c16d5fda062148c34aa00df2f7819ff516dd3918150762b",
                          "questDBSchema": 2, "codexSchema": 1, "codexBuild": 70888},
        "supportedLiveBuilds": [],
        "proposedTag": "v" + VERSION,
        "release": {"prerelease": True, "latest": False, "url": None, "published": False,
                    "distributionApproved": False, "ownerApproved": False,
                    "playableAlpha": "BLOCKED", "developerPreview": "PENDING", "speed": False},
    }


def serialized(data):
    return (json.dumps(manifest(data), indent=2, sort_keys=True) + "\n").encode()


def reviewed():
    data = package()
    if serialized(data) != addon.plain(REVIEW).read_bytes():
        raise ValueError("candidate, recipe or notes differ from the review manifest")
    return data


def verify(path):
    """Compare bytes before parsing or extracting any external archive."""
    data = reviewed()
    if path.name != ASSET or not addon.plain(path).is_file() or path.stat().st_size != len(data):
        raise ValueError("unexpected Developer Preview asset name, type or size")
    with path.open("rb") as stream:
        if stream.read(len(data) + 1) != data:
            raise ValueError("candidate differs from the reviewed build")
    return data


def build():
    data = reviewed()
    folder = addon.plain(addon.DIST)
    folder.mkdir(exist_ok=True)
    target = folder / ASSET
    if not addon.plain(target).exists():
        with TemporaryDirectory(dir=folder) as temp:
            path = Path(temp) / ASSET
            path.write_bytes(data)
            # Exclusive creation also preserves a different existing candidate.
            target.hardlink_to(path)
    verify(target)
    return target


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="action", required=True)
    commands.add_parser("manifest", help="print a proposed review manifest to stdout only")
    commands.add_parser("build", help="stage only the exact reviewed archive in dist")
    commands.add_parser("verify", help="compare a local file with this candidate").add_argument("path", type=Path)
    args = parser.parse_args()
    if args.action == "manifest":
        sys.stdout.buffer.write(serialized(package()))
        return
    path = build() if args.action == "build" else args.path
    data = verify(path)
    print(f"PRIVATE / DISTRIBUTION BLOCKED  {path.name}  {len(data)} bytes  SHA-256 {digest(data)}")


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError) as error:
        sys.exit(f"Failed: {error}")
