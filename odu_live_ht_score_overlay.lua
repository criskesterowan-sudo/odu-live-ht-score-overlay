local m = { version = "0.1" }

local root, renderer, kernel
local match_signature
local half_seen, snapshot, shown, shortened = false, nil, false, false
local shown_at
local status = "Waiting for half-time"
local show_duration_ms = 20000

local function say(message)
    log("[ODU LIVE HT SCORE] " .. message)
end

local function reset_match()
    half_seen, snapshot, shown, shortened = false, nil, false, false
    shown_at = nil
    status = "Waiting for half-time"
end

local function file_exists(path)
    local file = io.open(path, "rb")
    if not file then return false end
    file:close()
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

local function second_half_started()
    if not match or not match.stats then return false end
    local stats = match.stats()
    if not stats then return false end
    local period = tonumber(stats.period)
    local minutes = tonumber(stats.clock_minutes)
    local seconds = tonumber(stats.clock_seconds)
    if not period or not minutes or not seconds then return false end
    return period >= 2 and (minutes > 45 or (minutes == 45 and seconds > 0))
end

local function show_score(ctx)
    if not ctx.goalrush_multi_match then
        status = "Goal Rush team identities unavailable"
        say(status)
        half_seen = false
        return
    end

    local league, home, away = ctx.goalrush_multi_match()
    if not league or league.key ~= "LALIGA" or not home or not away
        or not valid_name(home.name) or not valid_name(away.name) then
        status = "La Liga club names unavailable; score card skipped"
        say(status)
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
        say("club badges unavailable; rendering names and score without badges")
    end

    local logo = root .. "content\\odu_story\\logos\\LALIGA.rgba"
    if not file_exists(logo) then logo = "" end

    local ok = renderer.odu_ht_score_set(
        1,
        "LA LIGA | HALF-TIME",
        home.name,
        away.name,
        "FORM BUILDING",
        "FORM BUILDING",
        string.format("HALF-TIME SCORE: %d - %d", home_score, away_score),
        "",
        logo)
    if ok ~= 1 then
        status = "Match Story renderer rejected the live score"
        say(status)
        half_seen = false
        return
    end

    if renderer.odu_ht_score_show(show_duration_ms) ~= 1 then
        status = "Match Story renderer could not show the live score"
        say(status)
        half_seen = false
        return
    end

    shown = true
    shown_at = tonumber(kernel.odu_ht_score_GetTickCount64())
    status = string.format("%s %d-%d %s; score card requested",
        home.name, home_score, away_score, away.name)
    say(status .. " for 20 seconds")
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
    if path == "common\\script\\flow\\match\\matchprehalftime.json" then
        half_seen = true
    end
end

function m.display_frame(ctx)
    if shown then
        if not shortened and shown_at and second_half_started() then
            local now = tonumber(kernel.odu_ht_score_GetTickCount64())
            if now and now - shown_at < show_duration_ms then
                if renderer.odu_ht_score_show(1000) ~= 1 then
                    say("could not shorten score card after second half started")
                end
            end
            shortened = true
            status = "Second half started; score card will clear"
            say(status)
        end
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
        snapshot = ctx.odu_flow_consume("half", "odu-live-ht-score-overlay")
        if not snapshot then return end
    end

    if second_half_started() then
        status = "Second half started before score card was ready"
        say(status)
        half_seen = false
        return
    end

    show_score(ctx)
end

function m.overlay_on()
    return "ODU LIVE HALF-TIME SCORE\n" .. status
end

function m.init(ctx)
    if not ffi then
        say("LuaJIT FFI unavailable; score overlay disabled")
        return
    end
    if not ffi.__odu_live_ht_score_cdef then
        ffi.cdef[[
            unsigned long long odu_ht_score_GetTickCount64(void) __asm__("GetTickCount64");
            int odu_ht_score_set(int theme, const char* league, const char* home,
                const char* away, const char* home_form, const char* away_form,
                const char* meeting, const char* headline, const char* logo_path)
                __asm__("story_card_set");
            int odu_ht_score_show(int duration_ms) __asm__("story_card_show");
            int odu_ht_score_badges(const char* home, const char* away)
                __asm__("story_card_badges");
        ]]
        ffi.__odu_live_ht_score_cdef = true
    end

    root = ctx.sider_dir
    local path = root .. "content\\odu_story\\story_card_dx.dll"
    if not file_exists(path) then
        say("existing Match Story renderer missing: " .. path)
        return
    end
    renderer = ffi.load(path)
    kernel = ffi.load("kernel32")

    ctx.register("set_teams", m.set_teams)
    ctx.register("context_reset", m.context_reset)
    ctx.register("livecpk_make_key", m.make_key)
    ctx.register("display_frame", m.display_frame)
    ctx.register("overlay_on", m.overlay_on)
    say("loaded; reuses the existing Match Story renderer without installing a graphics hook")
end

return m
