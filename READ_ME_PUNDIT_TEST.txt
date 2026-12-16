ODU PUNDIT VIDEOS + SCORE + MANAGERS
STANDALONE TEST - NO LEAGUE TABLES

This test is for someone who already has the SAME IntroServer V2 and
ODU Goal Rush setup as the creator. It has not yet been tested in-game
as a clean standalone installation.

It adds:
- Half-time and full-time pundit videos for Premier League, La Liga,
  Serie A, Bundesliga and Ligue 1.
- Live score cards over supported videos.
- Half-time and full-time manager cards for the five leagues.
- NO ODU simulated league table module.

The existing Goal Rush simulated-match popups remain separate and continue
using their existing setup. The manager cards depend on the ODU Goal Rush
renderer. If the existing Goal Rush is a different version, the manager
cards or other popups may not work correctly. Do not install a second Goal
Rush bridge or replace a different DLL without checking compatibility.

EXHIBITION: Some recognised same-league matches can show the half-time
video. The game did not request the full-time video in the tested
exhibition. EPL/Ligue 1 exhibition score cards are not included in this
test. Club recognition depends on the installed database.

BEFORE YOU START

1. Close the game and Sider.
2. Back up sider.ini and any file you will replace. In particular back up:
   modules\IntroServer\Replay_V2.lua
   modules\IntroServer\ReplayEnd_V2.lua
   content\IntroServer\matchmovie.json
   content\goalrush\goalrush_dx.dll
3. Keep your existing IntroServer, Goal Rush, other videos, saves and
   settings. Never replace your whole sider.ini.

FILES TO COPY

Merge the following into your SiderAddons folder. Back up matching files
before replacing them.

SiderAddons\modules\
  odu_match_flow_test.lua
  odu_pundit_managers_only.lua
  halftime_manager_auto_v2_1_period_grace.lua
  fulltime_manager_auto_v1_9_five_second_grace.lua
  odu_live_ht_score_overlay.lua
  odu_live_ft_score_overlay.lua

SiderAddons\modules\IntroServer\
  Replay_V2.lua
  ReplayEnd_V2.lua

ReplayEnd_V2.lua must be this supplied version: it notifies the score
module when a full-time video is requested. Keep the compatible existing
IntroServer\competition_coverage.lua and the rest of IntroServer.

SiderAddons\content\odu_story\
  odu_pundit_score_dx.dll

SiderAddons\content\odu_goal_scorer\
  club_badges\          (badge PNGs)

SiderAddons\content\goalrush\
  goalrush_dx.dll       (the compatible ODU version)
  config.ini
  halftime\cards\
  halftime\pairs\
  halftime\fulltime_pairs\
  halftime\league_cards\
  logos\
  league_badges\
  epl_badges\

Use the creator's current artwork, not backup folders. Missing club
badges can result in a score card without that badge. Do not send personal
Goal Rush *_slot_*.txt files or Chronicle matches.txt.

SiderAddons\livecpk\IntroServer\movie\intro\
  Copy the 22 pundit USM video files listed below. This test ZIP contains
  modules and this guide, NOT the large videos or artwork.

YOUR SIDER.INI

Keep the existing IntroServer and ODU Goal Rush entries. Verify that:

  livecpk.enabled = 1
  lua.enabled = 1
  luajit.ext.enabled = 1
  match-stats.enabled = 1
  cpk.root = ".\livecpk\IntroServer"

Add missing module lines only, in this relative order:

  lua.module = "odu_match_flow_test.lua"
  lua.module = "lib\CommonLib.lua"
  lua.module = "IntroServer\competition_coverage.lua"
  lua.module = "IntroServer\Replay_V2.lua"
  lua.module = "IntroServer\ReplayEnd_V2.lua"
  lua.module = "odu_pundit_managers_only.lua"
  lua.module = "goal_rush_broadcast_v6_1_bridge.lua"
  lua.module = "halftime_manager_auto_v2_1_period_grace.lua"
  lua.module = "fulltime_manager_auto_v1_9_five_second_grace.lua"
  lua.module = "odu_live_ht_score_overlay.lua"
  lua.module = "odu_live_ft_score_overlay.lua"

The Goal Rush bridge line above means the ALREADY INSTALLED matching ODU
bridge. Do not install or activate another copy just for this test.
If it has a different filename or you are unsure it is the same version,
stop and check before continuing.

Keep other existing module lines. Add each line only once. The match-flow
module must be before the manager and score modules. The competition
coverage module must be before both Replay modules.

Do not enable goal_rush_multileague.lua with
odu_pundit_managers_only.lua: they provide the same league identities and
the original can show tables. Do not enable the ODU table modules
goal_rush_table_engine.lua or goal_rush_epl_table_bridge.lua for this
no-table setup. If you already use them, back up your setup first.
Do not enable Replay.lua with Replay_V2.lua or ReplayEnd.lua with
ReplayEnd_V2.lua.

PUNDIT VIDEO FILES

Premier League:
  epl_ht_1.usm, epl_ht_2.usm, epl_ht_3.usm
  epl_ft_1.usm, epl_ft_2.usm, epl_ft_3.usm
Serie A:
  serie_a_ht_1.usm, serie_a_ht_2.usm
  serie_a_ft_1.usm, serie_a_ft_2.usm
La Liga:
  la_liga_ht_1_rebuilt.usm, la_liga_ht_2.usm
  la_liga_ft_1.usm, la_liga_ft_2.usm
Ligue 1:
  ligue_1_ht_1.usm, ligue_1_ht_2.usm
  ligue_1_ft_1.usm, ligue_1_ft_2.usm
Bundesliga:
  bundesliga_ht_1.usm, bundesliga_ht_2.usm
  bundesliga_ft_1.usm, bundesliga_ft_2.usm

EDIT YOUR VIDEO SETTINGS

Open content\IntroServer\matchmovie.json in Notepad. Under MatchMovie,
by_competition, find each numbered league. KEEP its existing "pm" value.
Replace only that league's existing "ht" and "outro" values with these.
Do not add duplicate keys or remove other competitions.

Premier League ("17"):
  "ht": ["epl_ht_1.usm", "epl_ht_2.usm", "epl_ht_3.usm"],
  "outro": ["epl_ft_1.usm", "epl_ft_2.usm", "epl_ft_3.usm"]

Serie A ("18"):
  "ht": ["serie_a_ht_1.usm", "serie_a_ht_2.usm"],
  "outro": ["serie_a_ft_1.usm", "serie_a_ft_2.usm"]

La Liga ("19"):
  "ht": ["la_liga_ht_1_rebuilt.usm", "la_liga_ht_2.usm"],
  "outro": ["la_liga_ft_1.usm", "la_liga_ft_2.usm"]

Ligue 1 ("20"):
  "ht": ["ligue_1_ht_1.usm", "ligue_1_ht_2.usm"],
  "outro": ["ligue_1_ft_1.usm", "ligue_1_ft_2.usm"]

Bundesliga ("50"):
  "ht": ["bundesliga_ht_1.usm", "bundesliga_ht_2.usm"],
  "outro": ["bundesliga_ft_1.usm", "bundesliga_ft_2.usm"]

Keep the existing braces. The "pm" value before "ht" needs a comma, and
the "ht" line needs a comma. The last setting inside a league entry has
no comma; if another setting follows "outro", add a comma after it.
Keep the comma separating one league entry from the next. Save as
matchmovie.json, not matchmovie.json.txt.

TEST AND REMOVE

Restart Sider and the game. Test a normal league match through half-time
and full-time. Check the manager cards, pundits and correct score; then
check the existing Goal Rush popups and repeat for the other leagues.
The same randomly selected video can appear again.

If anything is missing or conflicts, close Sider and the game, restore
your backed-up files and sider.ini, and send the creator your sider.log.
Remove only files added by this test. Never delete existing folders or
save files.
