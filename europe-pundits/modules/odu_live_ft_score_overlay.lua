local m = { version = "0.8.2-europa-intro-test" }

local root, renderer, kernel
local signature, final_at, video_at, snapshot, video_clip, video_delay
local finished, shown = false, false
local duration_ms, timeout_ms, video_window_ms = 8000, 180000, 8000
local status = "Waiting for full-time"

local function say(message)
    log("[ODU LIVE FT SCORE] " .. message)
end

local function reset_match()
    if shown and renderer then renderer.odu_ft_score_hide() end
    final_at, video_at, snapshot, video_clip, video_delay = nil, nil, nil, nil, nil
    finished, shown = false, false
    status = "Waiting for full-time"
end

local function file_exists(path)
    local file = io.open(path, "rb")
    if not file then return false end
    file:close()
    return true
end

local function now()
    return tonumber(kernel.odu_ft_GetTickCount64())
end

local function init_renderer()
    local file, err = io.open(root .. "sider.log", "r")
    if not file then
        say("cannot read Sider log for swap chain: " .. tostring(err))
        return false
    end
    local address
    for line in file:lines() do
        address = line:match("^==> swap chain: (%x+)") or address
    end
    file:close()
    if not address then
        say("game swap chain unavailable")
        return false
    end
    if renderer.odu_ft_score_init(tonumber("0x" .. address)) ~= 1 then
        say("score renderer initialization failed")
        return false
    end
    return true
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
        or tournament_id == 2 or tournament_id == 3 or tournament_id == 4
        or tournament_id == 5 or tournament_id == 6
        or tournament_id == 1026 or tournament_id == 1027 or tournament_id == 1029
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
        say(string.format("Supported league club names unavailable; score skipped (tid=%s league=%s home=%s away=%s)",
            tostring(ctx.tournament_id), tostring(league and league.key),
            tostring(home and home.name), tostring(away and away.name)))
        return
    end
    local home_score = valid_score(snapshot.home_score)
    local away_score = valid_score(snapshot.away_score)
    if not home_score or not away_score then
        say("valid full-time score unavailable; score skipped")
        return
    end
    if not init_renderer() then return end
    if renderer.odu_ft_score_badges(badge_path(ctx, home), badge_path(ctx, away)) ~= 0 then
        say("one or both club badges unavailable")
    end
    if renderer.odu_ft_score_set(home.name, away.name,
        string.format("%d - %d", home_score, away_score)) ~= 1 then
        say("score renderer rejected full-time score")
        return
    end
    if renderer.odu_ft_score_show(duration_ms) ~= 1 then
        say("score renderer could not show full-time score")
        return
    end
    shown = true
    status = string.format("%s %d-%d %s", home.name, home_score, away_score, away.name)
    say(status .. string.format("; score-only card requested %d ms after video request (%s) for %d ms",
        elapsed, video_clip, duration_ms))
end

function m.set_teams(ctx, home, away)
    local key = table.concat({tostring(ctx.tournament_id), tostring(home), tostring(away)}, ":")
    if key ~= signature then
        reset_match()
        signature = key
    end
end

function m.context_reset()
    signature = nil
    reset_match()
end

function m.make_key(ctx, filename)
    if type(filename) ~= "string" then return end
    local path = filename:lower():gsub("/", "\\")
    if path == "common\\script\\flow\\match\\matchstatsresult.json"
        and not final_at and not finished then
        final_at = now()
        say("final flow received; waiting for a supported league video request")
    end
end

function m.display_frame(ctx)
    if not final_at or finished then return end
    local elapsed = now() - final_at
    if elapsed > timeout_ms then
        status = "Full-time video request or snapshot timed out"
        say(status)
        finished = true
        return
    end
    if not snapshot then
        if not ctx.odu_flow_consume then
            status = "Full-time snapshot provider unavailable"
            say(status)
            finished = true
            return
        end
        snapshot = ctx.odu_flow_consume("final", "odu-live-ft-score-overlay-v1")
    end
    if video_at and now() - video_at > video_delay + video_window_ms then
        status = "Full-time video request expired before score was ready"
        say(status)
        finished = true
        return
    end
    if snapshot and video_at and now() - video_at >= video_delay then
        finished = true
        show_score(ctx, now() - video_at)
    end
end

function m.overlay_on()
    return "ODU LIVE FULL-TIME SCORE\n" .. status
end

function m.init(ctx)
    if not ffi then
        say("LuaJIT FFI unavailable; full-time score disabled")
        return
    end
    if not ffi.__odu_live_ft_score_v1_cdef then
        ffi.cdef[[
            unsigned long long odu_ft_GetTickCount64(void) __asm__("GetTickCount64");
            void* odu_ft_GetModuleHandleA(const char* name) __asm__("GetModuleHandleA");
            void* odu_ft_GetProcAddress(void* module, const char* name) __asm__("GetProcAddress");
            int odu_ft_score_init(unsigned long long swap_chain) __asm__("story_score_init");
            int odu_ft_score_set(const char* home, const char* away, const char* score)
                __asm__("story_score_set");
            int odu_ft_score_badges(const char* home, const char* away)
                __asm__("story_card_badges");
            int odu_ft_score_show(int duration_ms) __asm__("story_score_show");
            void odu_ft_score_hide(void) __asm__("story_score_hide");
        ]]
        ffi.__odu_live_ft_score_v1_cdef = true
    end
    root = ctx.sider_dir
    local path = root .. "content\\odu_story\\odu_pundit_score_dx.dll"
    if not file_exists(path) then
        say("pundit score renderer missing: " .. path)
        return
    end
    renderer = ffi.load(path)
    kernel = ffi.load("kernel32")
    local handle = kernel.odu_ft_GetModuleHandleA("odu_pundit_score_dx.dll")
    if handle == nil then
        say("could not locate loaded pundit score renderer")
        renderer = nil
        return
    end
    for _, symbol in ipairs({"story_score_init", "story_score_set", "story_score_show",
        "story_score_hide", "story_card_badges"}) do
        if kernel.odu_ft_GetProcAddress(handle, symbol) == nil then
            say("pundit renderer export missing: " .. symbol)
            renderer = nil
            return
        end
    end
    ctx.odu_ft_video_request = function(clip, count)
        if not final_at or finished or video_at or type(clip) ~= "string" then return end
        local normalized = clip:lower():gsub("/", "\\")
        local tid = tonumber(ctx.tournament_id)
        local europa_intro = (tid == 5 or tid == 6 or tid == 1029)
            and normalized:match("^movie\\intro\\odu_uel_ft_[12]_intro$")
        local supported_clip = normalized == "movie\\intro\\la_liga_ft_1"
            or normalized == "movie\\intro\\la_liga_ft_2"
            or normalized == "movie\\intro\\epl_ft_1"
            or normalized == "movie\\intro\\epl_ft_2"
            or normalized == "movie\\intro\\epl_ft_3"
            or normalized == "movie\\intro\\serie_a_ft_1"
            or normalized == "movie\\intro\\serie_a_ft_2"
            or normalized == "movie\\intro\\bundesliga_ft_1"
            or normalized == "movie\\intro\\bundesliga_ft_2"
            or normalized == "movie\\intro\\ligue_1_ft_1"
            or normalized == "movie\\intro\\ligue_1_ft_2"
            or ((tid == 2 or tid == 3 or tid == 4 or tid == 1026 or tid == 1027)
                and normalized:match("^movie\\intro\\odu_ucl_ft_[12]$"))
            or ((tid == 5 or tid == 6 or tid == 1029)
                and normalized:match("^movie\\intro\\odu_uel_ft_[12]$"))
            or europa_intro
        if not supported_clip then return end
        video_at, video_clip = now(), normalized
        video_delay = europa_intro and 6500 or 0
        say(string.format("video request #%d for %s at %d ms after final flow",
            count, video_clip, video_at - final_at))
    end
    ctx.register("set_teams", m.set_teams)
    ctx.register("context_reset", m.context_reset)
    ctx.register("livecpk_make_key", m.make_key)
    ctx.register("display_frame", m.display_frame)
    ctx.register("overlay_on", m.overlay_on)
    say("loaded v" .. m.version .. "; waiting for full-time flow")
end

return m
