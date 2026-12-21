local m = { version = "0.4.2-europa-intro-test" }

local root, renderer, kernel
local match_signature
local half_seen, snapshot, half_at, shown = false, nil, nil, false
local status = "Waiting for half-time"
local delay_ms, duration_ms = 22000, 8000
local hook_initialized, hook_failed, waiting_logged = false, false, false
local last_video_probe_at
local europe_video_at, europe_video_delay

local function european_competition(tid)
    return tid == 2 or tid == 3 or tid == 4 or tid == 5 or tid == 6
        or tid == 1026 or tid == 1027 or tid == 1029
end

local function say(message)
    log("[ODU LIVE HT SCORE] " .. message)
end

local function reset_match()
    if shown and renderer then renderer.odu_ht_score_hide() end
    half_seen, snapshot, half_at, shown = false, nil, nil, false
    last_video_probe_at = nil
    europe_video_at, europe_video_delay = nil, nil
    status = "Waiting for half-time"
end

local function file_exists(path)
    local file = io.open(path, "rb")
    if not file then return false end
    file:close()
    return true
end

local function swap_chain_address()
    local file, err = io.open(root .. "sider.log", "r")
    if not file then
        say("cannot read Sider log for the game swap chain: " .. tostring(err))
        return nil
    end
    local address
    for line in file:lines() do
        address = line:match("^==> swap chain: (%x+)") or address
    end
    file:close()
    return address
end

local function ensure_renderer()
    if hook_initialized then return true end
    if hook_failed then return false end
    local address = swap_chain_address()
    if not address then
        if not waiting_logged then
            say("waiting for Sider to record the game swap chain")
            waiting_logged = true
        end
        return false
    end
    if renderer.odu_ht_score_init(tonumber("0x" .. address)) ~= 1 then
        status = "Dedicated pundit renderer hook initialization failed"
        say(status)
        hook_failed = true
        renderer = nil
        return false
    end
    hook_initialized = true
    say("dedicated pundit renderer hook initialized")
    return true
end

local function now()
    return tonumber(kernel.odu_ht_score_GetTickCount64())
end

local function valid_score(value)
    local score = tonumber(value)
    if not score or score < 0 or score > 99 or score % 1 ~= 0 then return nil end
    return score
end

local function valid_name(value)
    return type(value) == "string" and value:match("%S") ~= nil
end

local function match_data_teams(ctx)
    if not (ffi and memory and ctx.mis) then
        say("match team names unavailable: game match data not ready")
        return nil, nil
    end
    local p = ffi.cast("char*", ctx.mis)
    local h = memory.read(p + 0x13c, 0x46)
    local a = memory.read(p + 0x690 + 0x13c, 0x46)
    h = h and h:match("^[^%z]*")
    a = a and a:match("^[^%z]*")
    if not valid_name(h) or not valid_name(a)
        or h:upper() == "HOME" or a:upper() == "AWAY" then
        say("match team names unavailable in game match data")
        return nil, nil
    end
    return {name = h, id = ctx.home_team}, {name = a, id = ctx.away_team}
end

local function badge_path(ctx, team)
    local id = tonumber(team.id)
    if ctx.odu_scorer_club_id then
        id = tonumber(ctx.odu_scorer_club_id(team.name)) or id
    end
    if not id or id < 1 or id % 1 ~= 0 then return "" end
    local path = root .. "content\\odu_goal_scorer\\club_badges\\" .. id .. ".png"
    if file_exists(path) then return path end
    return ""
end

local function show_score(ctx, elapsed)
    local league, home, away
    local tournament_id = tonumber(ctx.tournament_id)
    local uses_match_data = tournament_id == 17 or tournament_id == 20
        or european_competition(tournament_id)
    if uses_match_data then
        home, away = match_data_teams(ctx)
    elseif ctx.goalrush_multi_match then
        league, home, away = ctx.goalrush_multi_match()
    end
    local supported = uses_match_data or (league and
        (league.key == "LALIGA" or league.key == "SERIEA"
            or league.key == "BUNDESLIGA"))
    if not supported or not home or not away
        or not valid_name(home.name) or not valid_name(away.name) then
        status = "Supported league club names unavailable; score card skipped"
        say(string.format("%s (tid=%s league=%s home=%s away=%s)",
            status, tostring(ctx.tournament_id),
            tostring(league and league.key),
            tostring(home and home.name), tostring(away and away.name)))
        half_seen = false
        return
    end
    local home_score = valid_score(snapshot.home_score)
    local away_score = valid_score(snapshot.away_score)
    if not home_score or not away_score then
        status = "Valid half-time score unavailable; score card skipped"
        say(status)
        half_seen = false
        return
    end
    local badges = renderer.odu_ht_score_badges(
        badge_path(ctx, home), badge_path(ctx, away))
    if badges ~= 0 then
        say("one or both club badges unavailable; showing available badge(s) and names")
    end
    local ok = renderer.odu_ht_score_set(home.name, away.name,
        string.format("%d - %d", home_score, away_score))
    if ok ~= 1 then
        status = "Score renderer rejected the live score"
        say(status)
        half_seen = false
        return
    end
    if renderer.odu_ht_score_show(duration_ms) ~= 1 then
        status = "Score renderer could not show the live score"
        say(status)
        half_seen = false
        return
    end
    shown = true
    status = string.format("%s %d-%d %s; score-only card requested",
        home.name, home_score, away_score, away.name)
    local timing = european_competition(tonumber(ctx.tournament_id))
        and "video request" or "halftime flow"
    say(status .. string.format(" at %d ms after %s for %d ms", elapsed, timing, duration_ms))
end

function m.set_teams(ctx, home, away)
    local signature = table.concat({
        tostring(ctx.tournament_id), tostring(home), tostring(away)
    }, ":")
    if signature ~= match_signature then
        reset_match()
        match_signature = signature
    end
end

function m.context_reset()
    match_signature = nil
    reset_match()
end

function m.make_key(ctx, filename)
    if type(filename) ~= "string" then return end
    local path = filename:lower():gsub("/", "\\")
    if path == "common\\script\\flow\\match\\matchprehalftime.json" and not half_seen then
        half_seen = true
        half_at = now()
        say("halftime flow received; score-only card scheduled in 22 seconds")
    end
end

function m.display_frame(ctx)
    if not ensure_renderer() then return end
    if shown then
        return
    end
    if not half_seen then return end
    if not snapshot then
        if not ctx.odu_flow_consume then
            status = "Half-time flow snapshot provider unavailable"
            say(status)
            half_seen = false
            return
        end
        snapshot = ctx.odu_flow_consume("half", "odu-live-ht-score-overlay-v2")
    end
    if not half_at then return end
    local elapsed = now() - half_at
    if european_competition(tonumber(ctx.tournament_id)) then
        if elapsed > 180000 then
            status = "European half-time video or snapshot timed out"
            say(status)
            half_seen = false
        elseif europe_video_at and now() - europe_video_at >
            (europe_video_delay == 6500 and 14500 or 8000) then
            status = "European half-time video request expired before score was ready"
            say(status)
            half_seen = false
        elseif snapshot and europe_video_at and now() - europe_video_at >= europe_video_delay then
            show_score(ctx, now() - europe_video_at)
        end
    elseif snapshot and elapsed >= delay_ms then
        show_score(ctx, elapsed)
    end
end

function m.overlay_on()
    return "ODU LIVE HALF-TIME SCORE\n" .. status
end

function m.init(ctx)
    if not ffi then
        say("LuaJIT FFI unavailable; score overlay disabled")
        return
    end
    if not ffi.__odu_live_ht_score_v3_cdef then
        ffi.cdef[[
            unsigned long long odu_ht_score_GetTickCount64(void) __asm__("GetTickCount64");
            void* odu_ht_score_GetModuleHandleA(const char* name) __asm__("GetModuleHandleA");
            void* odu_ht_score_GetProcAddress(void* module, const char* name) __asm__("GetProcAddress");
            int odu_ht_score_init(unsigned long long swap_chain) __asm__("story_score_init");
            int odu_ht_score_set(const char* home, const char* away, const char* score)
                __asm__("story_score_set");
            int odu_ht_score_badges(const char* home, const char* away)
                __asm__("story_card_badges");
            int odu_ht_score_show(int duration_ms) __asm__("story_score_show");
            void odu_ht_score_hide(void) __asm__("story_score_hide");
        ]]
        ffi.__odu_live_ht_score_v3_cdef = true
    end
    root = ctx.sider_dir
    local path = root .. "content\\odu_story\\odu_pundit_score_dx.dll"
    if not file_exists(path) then
        say("pundit score renderer missing: " .. path)
        return
    end
    renderer = ffi.load(path)
    kernel = ffi.load("kernel32")
    ctx.odu_ht_video_request_probe = function(clip, count)
        if not half_seen or not half_at or type(clip) ~= "string" then return end
        local normalized = clip:lower():gsub("/", "\\")
        local tid = tonumber(ctx.tournament_id)
        local europa_intro = (tid == 5 or tid == 6 or tid == 1029)
            and normalized:match("^movie\\intro\\odu_uel_ht_[123]_intro$")
        if ((tid == 2 or tid == 3 or tid == 4 or tid == 1026 or tid == 1027)
                and normalized:match("^movie\\intro\\odu_ucl_ht_[123]$")
            or (tid == 5 or tid == 6 or tid == 1029)
                and normalized:match("^movie\\intro\\odu_uel_ht_[123]$")
            or europa_intro)
            and not europe_video_at then
            europe_video_at = now()
            europe_video_delay = europa_intro and 6500 or 1000
            say(string.format("European video request #%d for %s", count, normalized))
            return
        end
        if normalized ~= "movie\\intro\\odu_laliga_ht_live_test" then return end
        local elapsed = now() - half_at
        if not last_video_probe_at or elapsed - last_video_probe_at >= 2000 then
            say(string.format("VIDEO REQUEST PROBE #%d at %d ms after halftime flow",
                count, elapsed))
            last_video_probe_at = elapsed
        end
    end
    local handle = kernel.odu_ht_score_GetModuleHandleA("odu_pundit_score_dx.dll")
    if handle == nil then
        say("could not locate loaded pundit score renderer; score overlay disabled")
        renderer = nil
        return
    end
    for _, symbol in ipairs({"story_score_init", "story_score_set",
        "story_score_show", "story_score_hide", "story_card_badges"}) do
        if kernel.odu_ht_score_GetProcAddress(handle, symbol) == nil then
            say("pundit renderer export missing: " .. symbol .. "; score overlay disabled")
            renderer = nil
            return
        end
    end
    ctx.register("set_teams", m.set_teams)
    ctx.register("context_reset", m.context_reset)
    ctx.register("livecpk_make_key", m.make_key)
    ctx.register("display_frame", m.display_frame)
    ctx.register("overlay_on", m.overlay_on)
    say("loaded v" .. m.version .. "; waiting for the halftime flow event")
end

return m
