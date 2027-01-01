-- Private planning contract. Providers receive scalars and a read-only
-- observation function. They never receive the book, rows or client handles.
local _, ns = ...
local policies = {}
ns.Policies = policies

---@alias Observation fun():integer?,integer?,integer?,string?,integer?,integer? serial, at, level, side, classBit, raceBit
---@class PlanningPolicy
---@field id string
---@field version integer Includes the mode's settings and comparison semantics.
---@field rescueAfter integer Acknowledged suggestions before age rescue.
---@field comparePairs boolean Compare independently verified two-task quotes.
---@field Terminal fun(read:Observation,total:integer,credit:integer):boolean
---@field Guard fun(read:Observation,q:integer,pickupOnly:boolean,keep:integer?):boolean Additional veto only.
---@field Evaluate fun(read:Observation,q:integer,urgent:boolean,ever:boolean,seconds:number,unlocks:integer):number? Nil defers without credit.
---@field Forecast fun(read:Observation,q:integer,ever:boolean,seconds:number):number? Lowest key wins, nil excludes a preview.
---@field Retain fun(t:number,s:number,u:integer,otherT:number,otherS:number,otherU:integer):boolean?
---@field Rescue fun(t:number,since:integer,otherT:number,otherSince:integer):boolean?
---@field Lookahead fun(seconds:number,after:number?):number
---@field Prefer fun(t:number,age:integer?,mean:number,u:integer,s:number,otherT:number,otherAge:integer?,otherMean:number,otherU:integer,otherS:number):boolean?
---@field Tie fun(q:integer,other:integer):boolean
---@field Explain fun(t:number,overdue:boolean,preview:boolean):string
---@type PlanningPolicy
local completionist = { id = "completionist", version = 1, rescueAfter = 4, comparePairs = true }

-- Repeats can remain useful after all known targets have credit.
function completionist.Terminal() return false end
function completionist.Guard(_, _, pickupOnly, keep) return not keep or pickupOnly end

function completionist.Evaluate(_, _, urgent, ever)
    return ever and 3 or urgent and 1 or 2
end

function completionist.Forecast(_, _, ever, seconds)
    if not ever then return seconds end
end

-- Return nil on equality. The same stable tie applies at every heap depth,
-- to forecasts and rescue, and in the final bounded comparison.
function completionist.Tie(q, other) return q < other end

function completionist.Retain(t, s, u, otherT, otherS, otherU)
    if t ~= otherT then return t < otherT end
    if s ~= otherS then return s < otherS end
    if u ~= otherU then return u > otherU end
end

function completionist.Rescue(t, since, otherT, otherSince)
    if (t == 3) ~= (otherT == 3) then return t ~= 3 end
    if since ~= otherSince then return since < otherSince end
end

function completionist.Lookahead(seconds, after)
    return after and seconds / 2 + after / 2 or seconds
end

function completionist.Prefer(t, age, mean, u, s, otherT, otherAge, otherMean, otherU, otherS)
    if (t == 3) ~= (otherT == 3) then return t ~= 3 end
    if age ~= otherAge then return (age or 0) > (otherAge or 0) end
    if age then return nil end
    if t ~= otherT then return t < otherT end
    if mean ~= otherMean then return mean < otherMean end
    if u ~= otherU then return u > otherU end
    if s ~= otherS then return s < otherS end
end

function completionist.Explain(t, overdue, preview)
    return overdue and "age" or t == 1 and "protect" or t == 3 and "repeat" or preview and "unlock" or "coverage"
end

-- No selectable Speed provider, registry or optional data load. The offline
-- fixture substitutes a resolver in its own namespace only.
---@return PlanningPolicy, string?
function policies.Resolve(requested)
    if requested == nil or requested == completionist.id then return completionist end
    return completionist, "unavailable"
end
