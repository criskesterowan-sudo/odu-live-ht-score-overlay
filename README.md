# ODU La Liga Half-Time Score Overlay (Test)

This test add-on reuses the installed Match Story renderer to request a card with the actual La Liga club names and half-time score. It does not replace the halftime video or install another graphics hook. **The overlay has not yet been verified in-game.**

## Install and test

1. Close the game and Sider. Copy [`odu_live_ht_score_overlay.lua`](odu_live_ht_score_overlay.lua) to `SiderAddons\\modules`.
2. In `sider.ini`, add `lua.module = "odu_live_ht_score_overlay.lua"` after `odu_match_story.lua`.
3. Leave `odu_story_video_probe.lua` disabled. Keep `odu_match_flow_test.lua` and the Goal Rush multi-league bridge enabled. The Match Story renderer must already have been initialized by a card earlier in the match.
4. Play a La Liga match to halftime. Don't press F10. Record through the pundits and second-half kickoff, then share the recording and Sider log.

The score card may appear before the pundits and retains the renderer's `MATCH STORY` / `FORM BUILDING` labels. Check that the displayed clubs and score match the game. The existing bottom ODU box in the video is unchanged.

For rollback, remove only the `odu_live_ht_score_overlay.lua` line from `sider.ini`. More details: [`INSTALL.txt`](INSTALL.txt).
