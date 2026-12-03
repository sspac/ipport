-- json: the library the PC game ships for mods (require("json"): json.encode, json.decode).
-- Written for the port; same two functions, same behaviour for the data mods save:
-- tables with 1..n keys are arrays, other tables objects; nil holes end an array.

local json = {}
local P = __PORT

local escapes = { ['"'] = '\\"', ['\\'] = '\\\\', ['\b'] = '\\b', ['\f'] = '\\f',
                  ['\n'] = '\\n', ['\r'] = '\\r', ['\t'] = '\\t' }

local function is_array(t)
    local n = 0
    for k in pairs(t) do
        if type(k) ~= "number" or k <= 0 or k % 1 ~= 0 then return false end
        if k > n then n = k end
    end
    for i = 1, n do if t[i] == nil then return false end end
    return true, n
end

local encode
local function encode_string(s)
    return '"' .. s:gsub('[%c"\\]', function(c)
        return escapes[c] or string.format("\\u%04x", c:byte())
    end) .. '"'
end

encode = function(v, seen)
    local t = type(v)
    if t == "nil" then return "null"
    elseif t == "boolean" then return tostring(v)
    elseif t == "number" then
        if v ~= v or v == math.huge or v == -math.huge then error("json: cannot encode " .. tostring(v)) end
        if v % 1 == 0 and v > -1e15 and v < 1e15 then return string.format("%d", v) end
        return string.format("%.14g", v)
    elseif t == "string" then return encode_string(v)
    elseif t == "table" then
        seen = seen or {}
        if seen[v] then error("json: circular reference") end
        seen[v] = true
        local out = {}
        local arr, n = is_array(v)
        if arr and n > 0 then
            for i = 1, n do out[i] = encode(v[i], seen) end
            seen[v] = nil
            return "[" .. table.concat(out, ",") .. "]"
        end
        for k, val in pairs(v) do
            if type(k) ~= "string" and type(k) ~= "number" then error("json: key of type " .. type(k)) end
            out[#out + 1] = encode_string(tostring(k)) .. ":" .. encode(val, seen)
        end
        seen[v] = nil
        if #out == 0 and arr then return "[]" end
        return "{" .. table.concat(out, ",") .. "}"
    end
    error("json: cannot encode a " .. t)
end

function json.encode(v) return encode(v) end

-- decoder
local function decode_error(s, i, what) error(string.format("json: %s at character %d", what, i)) end

local function skip(s, i)
    local _, e = s:find("^[ \n\r\t]*", i)
    return e + 1
end

local decode_value

local function utf8_char(n)
    if n < 0x80 then return string.char(n)
    elseif n < 0x800 then return string.char(0xc0 + math.floor(n / 64), 0x80 + n % 64)
    elseif n < 0x10000 then
        return string.char(0xe0 + math.floor(n / 4096), 0x80 + math.floor(n / 64) % 64, 0x80 + n % 64)
    end
    return string.char(0xf0 + math.floor(n / 262144), 0x80 + math.floor(n / 4096) % 64,
        0x80 + math.floor(n / 64) % 64, 0x80 + n % 64)
end

local unescape = { b = "\b", f = "\f", n = "\n", r = "\r", t = "\t", ['"'] = '"', ["\\"] = "\\", ["/"] = "/" }

local function decode_string(s, i)
    local out, j = {}, i + 1
    while true do
        local c = s:sub(j, j)
        if c == "" then decode_error(s, j, "unterminated string") end
        if c == '"' then return table.concat(out), j + 1 end
        if c == "\\" then
            local e = s:sub(j + 1, j + 1)
            if e == "u" then
                local hex = s:sub(j + 2, j + 5)
                local n = tonumber(hex, 16)
                if not n or #hex < 4 then decode_error(s, j, "bad \\u escape") end
                j = j + 6
                if n >= 0xd800 and n <= 0xdbff and s:sub(j, j + 1) == "\\u" then      -- surrogate pair
                    local lo = tonumber(s:sub(j + 2, j + 5), 16)
                    if lo and lo >= 0xdc00 and lo <= 0xdfff then
                        n = 0x10000 + (n - 0xd800) * 0x400 + (lo - 0xdc00); j = j + 6
                    end
                end
                out[#out + 1] = utf8_char(n)
            else
                local r = unescape[e]
                if not r then decode_error(s, j, "bad escape") end
                out[#out + 1] = r; j = j + 2
            end
        else
            local k = s:find('["\\]', j)
            if not k then decode_error(s, j, "unterminated string") end
            out[#out + 1] = s:sub(j, k - 1); j = k
        end
    end
end

decode_value = function(s, i)
    i = skip(s, i)
    local c = s:sub(i, i)
    if c == "{" then
        local obj = {}
        i = skip(s, i + 1)
        if s:sub(i, i) == "}" then return obj, i + 1 end
        while true do
            i = skip(s, i)
            if s:sub(i, i) ~= '"' then decode_error(s, i, "expected a key") end
            local k; k, i = decode_string(s, i)
            i = skip(s, i)
            if s:sub(i, i) ~= ":" then decode_error(s, i, "expected ':'") end
            local v; v, i = decode_value(s, i + 1)
            obj[k] = v
            i = skip(s, i)
            local d = s:sub(i, i)
            if d == "}" then return obj, i + 1 end
            if d ~= "," then decode_error(s, i, "expected ',' or '}'") end
            i = i + 1
        end
    elseif c == "[" then
        local arr, n = {}, 0
        i = skip(s, i + 1)
        if s:sub(i, i) == "]" then return arr, i + 1 end
        while true do
            local v; v, i = decode_value(s, i)
            n = n + 1; arr[n] = v
            i = skip(s, i)
            local d = s:sub(i, i)
            if d == "]" then return arr, i + 1 end
            if d ~= "," then decode_error(s, i, "expected ',' or ']'") end
            i = i + 1
        end
    elseif c == '"' then return decode_string(s, i)
    elseif s:sub(i, i + 3) == "true" then return true, i + 4
    elseif s:sub(i, i + 4) == "false" then return false, i + 5
    elseif s:sub(i, i + 3) == "null" then return nil, i + 4
    else
        local num = s:match("^-?%d+%.?%d*[eE]?[-+]?%d*", i)
        if num and #num > 0 then
            local v = tonumber(num)
            if v then return v, i + #num end
        end
    end
    decode_error(s, i, "unexpected '" .. c .. "'")
end

function json.decode(s)
    if type(s) ~= "string" then error("json: expected a string, got " .. type(s)) end
    local v, i = decode_value(s, 1)
    i = skip(s, i)
    if i <= #s then decode_error(s, i, "trailing characters") end
    return v
end

package.preload["json"] = function() return json end
P.json = json
