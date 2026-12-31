-- Run from the repository root against an extracted ZIP. Output only decisions.
local suffix = assert(({ standard = "", camelot = "_Camelot" })[arg[2]], "select standard or camelot")
local function emit(case, step, detail)
    for _, field in ipairs({ case, step, detail }) do assert(field:match("^[ -~]+$")) end
    io.write(case, "\t", step, "\t", detail, "\n")
end

io.write("scenario\tstep\tdecision\n")
dofile("tests/fixtures/baseline_character.lua")(suffix, emit)
for _, path in ipairs({ "tests/objectives.lua", "tests/travel.lua", "tests/dungeons.lua" }) do
    local replay = assert(loadfile(path))("baseline")
    replay(suffix, emit)
end
