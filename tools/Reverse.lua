-- Local Lua 5.1 evaluation of verified Phase 12 triples. Not loaded by the addon.
-- A reader owns one immutable generation. Callbacks receive numbers only.
local function unpackID(s, at)
    local a, b, c = string.byte(s, at, at + 2)
    return (a * 256 + b) * 256 + c
end

local function reader(data, slots)
    local packed = type(data) == "string"
    assert(packed or type(data) == "table")
    local stride = packed and 7 or 3
    assert(#data % stride == 0 and #data <= 128 * stride)
    assert(slots == 0 or slots == 8)
    local size, cache = #data / stride, {}
    local function member(i)
        local at = i * stride + 1
        if packed then return unpackID(data, at) end
        return data[at]
    end
    local function query(id, emit)
        assert(type(id) == "number" and id > 0 and id <= 2147483647 and id % 1 == 0)
        local slot = slots > 0 and id % slots + 1
        local hit = slot and cache[slot]
        if hit and hit[1] == id then
            for i = 2, #hit, 2 do emit(hit[i], hit[i + 1]) end
            return (#hit - 1) / 2
        end
        local lo, hi = 0, size
        while lo < hi do
            local mid = math.floor((lo + hi) / 2)
            if member(mid) < id then lo = mid + 1 else hi = mid end
        end
        local count, entry = 0, slot and { id }
        while lo < size and member(lo) == id do
            local at = lo * stride
            local dependent, tag
            if packed then
                dependent, tag = unpackID(data, at + 4), string.byte(data, at + 7)
            else
                dependent, tag = data[at + 2], data[at + 3]
            end
            if entry then entry[#entry + 1], entry[#entry + 2] = dependent, tag end
            emit(dependent, tag)
            count, lo = count + 1, lo + 1
        end
        if entry then cache[slot] = entry end
        return count
    end
    return query
end

return reader
