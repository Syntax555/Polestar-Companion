"""With the game closed, validate one backed-up Phase 35 character and copy only on --apply."""
import argparse
from getpass import getpass
import os
from pathlib import Path
import re
import stat
import sys
import tempfile
import time

OLD = "PolestarCompletionist"
NEW = "PolestarCompanion"
LIMIT = 4 * 1024 * 1024
MAX_ID = 2147483647

# Only literals used by the companion. Allow the client's numbered array comments,
# never general Lua, expressions, escapes, block comments or extra assignments.
TOKEN = re.compile(rb'[ \r\n\t]+|--[ \t]*\[[0-9]{1,10}\][ \t]*(?=[\r\n]|$)|'
                   rb'[{}\[\]=,;]|[A-Za-z_][A-Za-z_0-9]{0,63}|"[A-Za-z0-9_-]{1,128}"|'
                   rb'[0-9]{1,16}(?:\.[0-9]{1,32})?(?:[eE][+-]?[0-9]{1,3})?')


def require(ok, message="Unsupported saved data"):
    if not ok:
        raise ValueError(message)


def tokens(raw):
    pos = 3 if raw.startswith(b"\xef\xbb\xbf") else 0
    while pos < len(raw):
        match = TOKEN.match(raw, pos)
        require(match)
        word = match[0]
        if not word.isspace() and not word.startswith(b"--"):
            yield word.decode("ascii")
        pos = match.end()


def parse(raw, global_name):
    """Read exactly one table assignment. Never execute the input, even during a dry run."""
    require(len(raw) <= LIMIT, "Save exceeds the review limit")
    stream = tokens(raw)
    token = next(stream, None)

    def take(expected=None):
        nonlocal token
        word = token
        require(word is not None and (expected is None or word == expected))
        token = next(stream, None)
        return word

    def table(depth):
        require(depth <= 3)
        take("{")
        result, seen, index = {}, set(), 0
        while token != "}":
            implicit = False
            if token == "[":
                take()
                field = take()
                require(field.isdigit() or field.startswith('"'))
                key = int(field) if field.isdigit() else field[1:-1]
                take("]")
                take("=")
            elif token and token.isidentifier() and token not in ("true", "false", "nil"):
                key = take()
                take("=")
            else:
                index += 1
                key, implicit = index, True
            require(key not in seen and len(seen) < 100000, "Duplicate or excessive fields")
            seen.add(key)
            if token == "{":
                result[key] = table(depth + 1)
            else:
                word = take()
                if word.startswith('"'):
                    result[key] = word[1:-1]
                elif word in ("true", "false"):
                    result[key] = word == "true"
                elif word[0].isdigit():
                    result[key] = int(word) if word.isdigit() else float(word)
                else:
                    require(implicit and word == "nil")  # Hole in a numeric array.
            if token != "}":
                require(take() in (",", ";"))
        take("}")
        return result

    take(global_name)
    take("=")
    data = table(1)
    if token == ";":
        take()
    require(token is None)
    return data


def integer(value, low=1, high=MAX_ID):
    return type(value) is int and low <= value <= high


def fields(record, required, optional=()):
    require(isinstance(record, dict) and required <= record.keys() <= required.union(optional))


def validate(data, owner):
    # Mirror Character.mount, Settings.validated and the travel request in Actions.lua.
    fields(data, {"version", "owner", "turnedIn", "bank"}, {"completedAt", "settings"})
    require(data["owner"] == owner and isinstance(owner, str) and owner, "Character owner mismatch")
    require(integer(data["version"], 2, 2), "Expected a version 2 character save")
    now = int(time.time())
    for history in (data["turnedIn"], data.get("completedAt", {})):
        require(isinstance(history, dict))
        for quest, at in history.items():
            require(integer(quest) and integer(at, 1, now), "Invalid quest history or clock")
    bank = data["bank"]
    require(isinstance(bank, dict) and len(bank) <= 128)
    for item, sample in bank.items():
        fields(sample, {"count", "at"})
        require(integer(item) and integer(sample["count"], 0, 9007199254740991)
                and integer(sample["at"], 1, now), "Invalid bank sample or clock")
    if "settings" not in data:
        return
    s = data["settings"]
    fields(s, {"version", "ah", "budget", "pvp", "group", "scope", "performance", "stability"}, {"destination"})
    require(integer(s["version"], 1, 1) and type(s["ah"]) is bool
            and (s["budget"] == "wallet" or integer(s["budget"], 0))
            and (s["scope"] == "world" or integer(s["scope"]))
            and all(s[k] in ("allow", "defer") for k in ("pvp", "group"))
            and s["performance"] in ("low", "normal")
            and s["stability"] in ("flexible", "balanced", "steady"), "Unsupported settings")
    if "destination" in s:
        point = s["destination"]
        fields(point, {"kind", "map", "x", "y"})
        require(point["kind"] == "travel" and integer(point["map"])
                and all(type(point[k]) in (int, float) and 0 <= point[k] <= 1 for k in ("x", "y")))


def read_save(path):
    info = path.lstat()
    require(stat.S_ISREG(info.st_mode) and not path.is_junction(), "Expected a regular save file")
    with path.open("rb") as stream:
        require(os.path.samestat(info, os.fstat(stream.fileno())), "Save changed during inspection")
        return stream.read(LIMIT + 1)


def migrate(folder, owner, *, apply=False):
    """Refuse ambiguity. Never replace, move or remove an existing save."""
    for directory in (folder, *folder.parents):
        require(not directory.is_symlink() and not directory.is_junction(), "Linked directory")
    source, target = folder / (OLD + ".lua"), folder / (NEW + ".lua")
    names = [p.name for p in folder.iterdir()]
    for path in (source, target):
        require(all(n == path.name or n.casefold() != path.name.casefold() for n in names),
                "Ambiguous filename capitalization")
    raw = read_save(source)
    old, new = OLD + "CharDB", NEW + "CharDB"
    validate(parse(raw, old), owner)
    # The validated grammar excludes global names in leading comments.
    output = raw.replace(old.encode(), new.encode(), 1)
    if target.name in names:
        require(read_save(target) == output, "Different destination exists. Keep both saves for review")
        return "Already migrated. Files unchanged"
    require(not any(n.casefold() == (target.name + ".bak").casefold() for n in names),
            "Destination backup exists. Review before migration")
    if not apply:
        return "Validated. No files written. Use --apply only with the game closed and a private backup"

    # Stage beside the target. An interruption leaves either no destination or
    # a complete one. Hard-link creation fails on conflict or unsupported volumes.
    with tempfile.NamedTemporaryFile(dir=folder, prefix=".polestar-", suffix=".tmp", delete_on_close=False) as tmp:
        tmp.write(output)
        tmp.flush()
        os.fsync(tmp.fileno())
        tmp.close()
        require(read_save(source) == raw, "Source changed during migration")
        os.link(tmp.name, target)
    return "Created PolestarCompanion.lua. Original files retained"


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    parser.add_argument("folder", type=Path, help="one character's SavedVariables directory")
    parser.add_argument("--owner", help="expected character GUID (default: private prompt)")
    parser.add_argument("--apply", action="store_true", help="create the new file without overwriting")
    args = parser.parse_args()
    if args.owner is None and not sys.stdin.isatty():
        parser.error("Use an interactive terminal for the private GUID prompt")
    try:
        owner = args.owner if args.owner is not None else getpass("Expected character GUID: ")
        print(migrate(args.folder, owner, apply=args.apply))
    except (ValueError, EOFError) as error:
        parser.exit(1, f"Migration stopped. {error}\n")
    except OSError as error:
        parser.exit(1, f"Migration stopped. Check files, permissions and hard-link support ({error.errno})\n")
