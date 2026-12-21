local tick, shown, last_score, snapshot_ready
local logs = {}
log = function(message) logs[#logs + 1] = message end
memory = {read = function(address)
    if address == 0x13c then return "Home Club\0" end
    if address == 0x690 + 0x13c then return "Away Club\0" end
end}

local renderer = {}
for _, prefix in ipairs({"odu_ht_score_", "odu_ft_score_"}) do
    renderer[prefix .. "init"] = function() return 1 end
    renderer[prefix .. "badges"] = function() return 0 end
    renderer[prefix .. "set"] = function(home, away, score)
        last_score = {home, away, score}
        return 1
    end
    renderer[prefix .. "show"] = function(duration)
        shown = shown + 1
        assert(duration == 8000)
        return 1
    end
    renderer[prefix .. "hide"] = function() end
end
local kernel = {
    odu_ht_score_GetTickCount64 = function() return tick end,
    odu_ft_GetTickCount64 = function() return tick end,
    odu_ht_score_GetModuleHandleA = function() return 1 end,
    odu_ft_GetModuleHandleA = function() return 1 end,
    odu_ht_score_GetProcAddress = function() return 1 end,
    odu_ft_GetProcAddress = function() return 1 end,
}
ffi = {
    cdef = function() end,
    cast = function() return 0 end,
    load = function(path) return path == "kernel32" and kernel or renderer end,
}
io.open = function(path)
    if path:match("sider%.log$") then
        return {lines = function()
            local emitted = false
            return function()
                if not emitted then emitted = true; return "==> swap chain: 1234" end
            end
        end, close = function() end}
    end
    return {close = function() end}
end

local function setup(which, tid)
    tick, shown, last_score, snapshot_ready = 0, 0, nil, true
    local ctx = {
        sider_dir = "root\\", tournament_id = tid, home_team = 1, away_team = 2,
        mis = 1, register = function() end,
        odu_flow_consume = function()
            if snapshot_ready then return {home_score = 2, away_score = 1} end
        end,
    }
    local m = dofile("modules/odu_live_" .. which .. "_score_overlay.lua")
    m.init(ctx)
    m.set_teams(ctx, 1, 2)
    return m, ctx
end

for _, tid in ipairs({2, 3, 4, 5, 6, 1026, 1027, 1029}) do
    local competition = (tid <= 4 or tid == 1026 or tid == 1027) and "ucl" or "uel"
    local m, ctx = setup("ht", tid)
    m.make_key(ctx, "common\\script\\flow\\match\\matchprehalftime.json")
    tick = 23000
    m.display_frame(ctx)
    assert(shown == 0, "European half-time score must wait for its video")
    ctx.odu_ht_video_request_probe("movie\\intro\\odu_" .. competition .. "_ht_3", 1)
    tick = tick + 1000
    m.display_frame(ctx)
    assert(shown == 1 and last_score[1] == "Home Club" and last_score[3] == "2 - 1")
    m.display_frame(ctx)
    assert(shown == 1, "half-time score must only show once")

    m, ctx = setup("ft", tid)
    m.make_key(ctx, "common\\script\\flow\\match\\matchstatsresult.json")
    ctx.odu_ft_video_request("movie\\intro\\odu_" .. competition .. "_ft_2", 1)
    m.display_frame(ctx)
    assert(shown == 1 and last_score[2] == "Away Club" and last_score[3] == "2 - 1")
    m.display_frame(ctx)
    assert(shown == 1, "full-time score must only show once")
end

local m, ctx = setup("ht", 2)
m.make_key(ctx, "common\\script\\flow\\match\\matchprehalftime.json")
ctx.odu_ht_video_request_probe("movie\\intro\\odu_uel_ht_1", 1)
tick = 23000
m.display_frame(ctx)
assert(shown == 0, "wrong competition video must not trigger the score")
ctx.odu_ht_video_request_probe("movie\\intro\\odu_ucl_ht_1", 2)
tick = tick + 1000
m.display_frame(ctx)
assert(shown == 1)

m, ctx = setup("ht", 17)
m.make_key(ctx, "common\\script\\flow\\match\\matchprehalftime.json")
tick = 21999
m.display_frame(ctx)
assert(shown == 0)
tick = 22000
m.display_frame(ctx)
assert(shown == 1, "domestic half-time timing must remain unchanged")

m, ctx = setup("ft", 5)
m.make_key(ctx, "common\\script\\flow\\match\\matchstatsresult.json")
ctx.odu_ft_video_request("movie\\intro\\odu_ucl_ft_1", 1)
m.display_frame(ctx)
assert(shown == 0, "wrong competition full-time video must not trigger the score")
ctx.odu_ft_video_request("movie\\intro\\odu_uel_ft_1", 2)
m.display_frame(ctx)
assert(shown == 1)

m, ctx = setup("ht", 2)
m.make_key(ctx, "common\\script\\flow\\match\\matchprehalftime.json")
snapshot_ready = false
ctx.odu_ht_video_request_probe("movie\\intro\\odu_ucl_ht_1", 1)
tick = 8001
m.display_frame(ctx)
snapshot_ready = true
m.display_frame(ctx)
assert(shown == 0, "expired video request must not show a late score")

for _, tid in ipairs({5, 6, 1029}) do
    for _, phase in ipairs({"ht", "ft"}) do
        m, ctx = setup(phase, tid)
        local event = phase == "ht" and "matchprehalftime.json" or "matchstatsresult.json"
        m.make_key(ctx, "common\\script\\flow\\match\\" .. event)
        local callback = phase == "ht" and ctx.odu_ht_video_request_probe or ctx.odu_ft_video_request
        callback("movie\\intro\\odu_uel_" .. phase .. "_1_intro", 1)
        tick = 6499
        m.display_frame(ctx)
        assert(shown == 0, "score must not cover the Europa intro")
        tick = 6500
        m.display_frame(ctx)
        assert(shown == 1 and last_score[3] == "2 - 1")
        m.display_frame(ctx)
        assert(shown == 1, "score must only show once")
    end
end

for _, phase in ipairs({"ht", "ft"}) do
    m, ctx = setup(phase, 1029)
    local event = phase == "ht" and "matchprehalftime.json" or "matchstatsresult.json"
    m.make_key(ctx, "common\\script\\flow\\match\\" .. event)
    snapshot_ready = false
    local callback = phase == "ht" and ctx.odu_ht_video_request_probe or ctx.odu_ft_video_request
    callback("movie\\intro\\odu_uel_" .. phase .. "_1_intro", 1)
    tick = 14501
    m.display_frame(ctx)
    snapshot_ready = true
    m.display_frame(ctx)
    assert(shown == 0, "expired Europa intro request must not show a late score")
end

print("European score flow tests passed")
