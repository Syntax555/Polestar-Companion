"""Rebuild or check the Phase 02 reference matrix. Uses local files only."""
from collections import defaultdict
from hashlib import sha256
import json
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
PROBE = ROOT / "tools/PolestarCompletionistProbe"
MATRIX = ROOT / "docs/research/forever-api.md"
PIN = "3ac333828e758b56643d405c38959cd01a49f655"
DIGESTS = {
    "docs/api.json": "7eddf516c84021f5904723960075f0f184c70751c009e3ae8962c208518a15f2",
    "types/WowForeverAPI.lua": "88ce8922fb368c0264a8957bdc49e586700af93a7b0ac0b138ee2f0866d733ba",
    "types/luacheck-globals.lua": "96e05c3e93b99a3279901b64d49dad037fd3058f97b4810a9baefe7f5cd1d66c",
}


def targets():
    text = (PROBE / "Targets.lua").read_text()
    groups = re.findall(r'\{\s*"(\w+)",\s*"([\w. ]+)",\s*"([\w ]*)"\s*\}', text)
    if not groups or len(groups) != text.count("{") - 1:
        raise ValueError("unrecognized target row")
    return [(label, names.split(), events.split()) for label, names, events in groups]


def fields(items):
    def describe(v):
        kind = v["innerType"] + "[]" if v.get("innerType") else v["type"]
        suffix = "?" if v.get("nilable") else ""
        if "default" in v:
            suffix += "=" + json.dumps(v["default"])
        return v["name"] + ":" + kind + suffix
    return ", ".join(map(describe, items))


def inventory(raw, path):
    key, dot, member = path.partition(".")
    entry = raw.get(key)
    return (isinstance(entry, list) and member in entry) if dot else entry == "function"


def index(api, lua, lint):
    names = set(api["globals"]) | {"Enum"}
    named, events = defaultdict(list), {}
    # Generated declarations follow system order. Preserve context for homonyms.
    decls = iter((i, m[1]) for i, line in enumerate(lua.split('\n'), 1)
                 if (m := re.match(r"function ([^(]+)\(", line)))
    for system in api["systems"]:
        ns = system.get("namespace")
        if ns:
            names.add(ns)
        for f in system["functions"]:
            path = (ns + "." if ns else "") + f["name"]
            line, declared = next(decls, ("end of file", None))
            if path != declared:
                raise ValueError(f"{path} differs from definition at {line}")
            named[path].append((system["name"], f, line))
        for event in system["events"]:
            name = event["literalName"]
            if name in events and events[name] != event["payload"]:
                raise ValueError(f"ambiguous payload for {name}")
            events[name] = event["payload"]
    valid = {n for n in names if re.fullmatch(r"[a-zA-Z_]\w*", n, re.ASCII)}
    if next(decls, None) or valid != set(re.findall(r'"(\w+)"', lint)):
        raise ValueError("generated globals or declaration count changed")
    return named, events


def check_scheduler(globals_, named, events):
    """Verify scheduler inputs independently of the unchanged Phase 02 probe list."""
    for path, inputs, outputs in (
            ("debugprofilestop", "", "elapsedMilliseconds:number"),
            ("UnitAffectingCombat", "unit:UnitToken", "result:bool"),
            ("issecretvalue", "value:LuaValueReference", "isSecret:bool")):
        signatures = [(fields(f["arguments"]), fields(f["returns"])) for _, f, _ in named.get(path, ())]
        if not inventory(globals_, path) or signatures != [(inputs, outputs)]:
            raise ValueError(f"unverified scheduler API {path}")
    expected = dict.fromkeys(("QUEST_LOG_UPDATE", "BAG_UPDATE_DELAYED", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS",
                              "ZONE_CHANGED_NEW_AREA", "PLAYER_STARTED_MOVING", "PLAYER_STOPPED_MOVING",
                              "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_DEAD", "PLAYER_ALIVE",
                              "PLAYER_UNGHOST", "PARTY_INVITE_CANCEL", "CANCEL_SUMMON", "GROUP_ROSTER_UPDATE",
                              "PLAYER_LEAVING_WORLD", "PLAYER_LOGOUT", "PLAYER_CONTROL_GAINED", "PLAYER_CONTROL_LOST",
                              "CALENDAR_UPDATE_EVENT_LIST", "UPDATE_FACTION"), "")
    expected.update(QUEST_ACCEPTED="questId:number", QUEST_REMOVED="questID:number, wasReplayQuest:bool",
                    QUEST_TURNED_IN="questID:number, xpReward:number, moneyReward:number",
                    QUEST_WATCH_UPDATE="questID:number", PARTY_KILL="attackerGUID:WOWGUID, targetGUID:WOWGUID",
                    PLAYER_ENTERING_WORLD="isInitialLogin:bool, isReloadingUi:bool",
                    PLAYER_MAP_CHANGED="oldMapID:number, newMapID:number", PLAYER_PVP_FLAG_CHANGED="isPvpFlagged:bool",
                    UNIT_CONNECTION="unitTarget:UnitTokenVariant, isConnected:bool",
                    PARTY_INVITE_REQUEST="name:cstring, isTank:bool, isHealer:bool, isDamage:bool, isNativeRealm:bool, "
                                         "allowMultipleRoles:bool, inviterGUID:WOWGUID, questSessionActive:bool",
                    GROUP_JOINED="category:number, partyGUID:WOWGUID", GROUP_LEFT="category:number, partyGUID:WOWGUID",
                    FACTION_STANDING_CHANGED="factionID:number, updatedStanding:number",
                    CONFIRM_SUMMON="summonReason:number, skippingStartExperience:bool")
    source = (ROOT / "addon/PolestarCompanion/Scheduler.lua").read_text()
    listeners = source.split("local events = {")[1].split("}")[0]
    names = re.findall(r"\b([A-Z][A-Z_]+)\s*=", listeners)
    if len(set(names)) != len(names) or set(names) != set(expected):
        raise ValueError(f"scheduler event coverage mismatch {set(names) ^ set(expected)}")
    for event, signature in expected.items():
        if event not in events or fields(events[event]) != signature:
            raise ValueError(f"unverified scheduler event {event}")


def check_character(globals_, named, events):
    """Audit the shipped listener and reads beyond the Phase 02 matrix."""
    for path, inputs, outputs in (
            ("C_AddOns.DoesAddOnExist", "name:uiAddon", "exists:bool"),
            ("C_AddOns.IsAddOnLoaded", "name:uiAddon", "loadedOrLoading:bool, loaded:bool"),
            ("C_Timer.After", "seconds:number, callback:TimerCallback", ""),
            ("C_Container.GetContainerNumFreeSlots", "bagIndex:BagIndex", "numFreeSlots:number, bagFamily:number?"),
            ("GetMoney", "", "result:number"),
            ("C_GossipInfo.GetAvailableQuests", "", "info:GossipQuestUIInfo[]"),
            ("C_QuestLog.IsQuestDisabledForSession", "questID:number", "isDisabled:bool"),
            ("C_QuestLog.GetTimeAllowed", "questID:number", "totalTime:number, elapsedTime:number"),
            ("UnitIsConnected", "unit:UnitToken", "isConnected:bool"),
            ("UnitIsDeadOrGhost", "unit:UnitToken", "result:bool"),
            ("UnitIsPVP", "unit:UnitToken", "result:bool"),
            ("GetBindLocation", "", "result:cstring"),
            ("UnitOnTaxi", "unit:UnitToken", "result:bool"),
            ("C_TaxiMap.GetTaxiNodesForMap", "uiMapID:number", "mapTaxiNodes:MapTaxiNodeInfo[]"),
            ("C_Item.GetItemCooldown", "itemInfo:ItemInfo",
             "startTimeSeconds:number, durationSeconds:number, enableCooldownTimer:bool"),
            ("C_MountJournal.GetMountInfoByID", "mountID:number",
             "name:cstring, spellID:number, icon:fileID, isActive:bool, isUsable:bool, sourceType:number, "
             "isFavorite:bool, isFactionSpecific:bool, faction:PvPFaction?, shouldHideOnChar:bool, "
             "isCollected:bool, mountID:number, isSteadyFlight:bool"),
            ("C_Spell.IsSpellUsable", "spellIdentifier:SpellIdentifier", "isUsable:bool, insufficientPower:bool"),
            ("C_SpellBook.IsSpellKnown", 'spellID:number, spellBank:SpellBookSpellBank="Player"', "isKnown:bool")):
        signatures = [(fields(f["arguments"]), fields(f["returns"])) for _, f, _ in named.get(path, ())]
        if not inventory(globals_, path) or signatures != [(inputs, outputs)]:
            raise ValueError(f"unverified character API {path}")
    source = (ROOT / "addon/PolestarCompanion/Character.lua").read_text()
    listeners = source.split("local signals = {")[1].split("local questEvents")[0]
    names = re.findall(r"\b([A-Z][A-Z_]+)\s*=", listeners)
    if not names or len(set(names)) != len(names) or set(names) - events.keys():
        raise ValueError(f"unverified character events {set(names) - events.keys()}")
    # Other handlers use the event name alone. Quest payloads are checked above.
    for event, signature in (("ADDON_LOADED", "addOnName:cstring, containsBindings:bool"),
                             ("FACTION_STANDING_CHANGED", "factionID:number, updatedStanding:number"),
                             ("QUEST_DATA_LOAD_RESULT", "questID:number, success:bool")):
        if fields(events[event]) != signature:
            raise ValueError(f"unverified character payload {event}")
    for method, signature in (("SetMultiLine", "multiline:bool=false"), ("SetText", "text:cstring"),
                              ("SetAutoFocus", "autoFocus:bool=false"), ("SetFontObject", "font:SimpleFont"),
                              ("SetFocus", ""), ("ClearFocus", ""), ("HighlightText", "start:number=0, stop:number=-1")):
        actual = [(fields(f["arguments"]), fields(f["returns"])) for system, f, _ in named[method]
                  if system == "SimpleEditBoxAPI"]
        if actual != [(signature, "")]:
            raise ValueError(f"unverified copy box API {method}")
    print(f"PASS: {len(names)} character events, additional native reads and seven copy box methods")


def render(folder):
    files = {}
    for path, digest in DIGESTS.items():
        data = (folder / path).read_bytes()
        if sha256(data).hexdigest() != digest:
            raise ValueError(f"unreviewed input {path}")
        files[path] = data.decode("utf-8-sig")
    api = json.loads(files["docs/api.json"])
    named, events = index(api, files["types/WowForeverAPI.lua"], files["types/luacheck-globals.lua"])
    check_scheduler(api["globals"], named, events)
    check_character(api["globals"], named, events)
    meta = api["meta"]
    out = [
        f"# Forever {meta['version']} • build {meta['build']} • interface {meta['interface']}", "",
        f"[Atraeau snapshot](https://github.com/Atraeau/WoW-Addons/tree/{PIN}) • matrix v1 • "
        "generated by `tests/verify_client.py` from the probe targets. **Live state unknown throughout.**",
        "", "The system and signature come from `docs/api.json`. Line refers to `types/WowForeverAPI.lua`. "
        "Inventory records the exporter's separate global lookup. A name alone gives no contract. "
        "A dash means absent from that source. `?` permits nil and `=` gives a default. "
        "See [tooling](forever-tooling.md) and [capture instructions](../probe.md).",
    ]
    systems = {"GetTime": "SystemTime", "GetLocale": "Locale"}
    for topic, calls, signals in targets():
        out += ["", "## " + topic, "", "| Call and returns | System | Line | Inventory |",
                "|---|---|---:|---|"]
        for path in calls:
            options = named.get(path, [])
            if path in systems:
                options = [x for x in options if x[0] == systems[path]]
            seen = "yes" if inventory(api["globals"], path) else "—"
            if options:
                (system, f, line), = options
                sig = path + "(" + fields(f["arguments"]) + ")"
                if f["returns"]:
                    sig += " → " + fields(f["returns"])
            else:
                sig, system, line = path, "—", "—"
            out.append(f"| `{sig}` | {system} | {line} | {seen} |")
        if signals:
            out += ["", "Documented events and payloads", ""]
            for event in signals:
                out.append(f"- `{event}({fields(events[event])})`")
    return "\n".join(out) + "\n"


if __name__ == "__main__":
    result = render(Path(sys.argv[1]))
    if sys.argv[2:] == ["--write"]:
        MATRIX.write_text(result)
    elif MATRIX.read_text() != result:
        sys.exit("Matrix differs from export. Review inputs before regenerating.")
    print("PASS: verified inputs, Lua declarations, lint globals, matrix and scheduler calls and events")
