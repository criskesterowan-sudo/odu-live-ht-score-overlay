# European pundit test

**Hold testing:** the first test missed competition IDs used in the user's
installation, and a crash was reported after an EPL video. The cause of
the crash is not established. Restore the backed-up configuration and
score modules while investigating; do not assume the ID correction fixes
the crash. The original ZIPs still contain the initial version. The
separate `ODU_Europe_Pundits_ID_Fix.zip` contains the ID correction and
its installation instructions.

The original test required both `ODU_Champions_Pundits_Test.zip` and
`ODU_Europa_Pundits_Videos.zip` as described in
`INSTALL_EUROPE_PUNDITS.txt`. The configuration is based on the user's
supplied IntroServer and score modules; it does not replace a renderer.

Champions League uses three combined half-time clips and two combined
full-time clips. Europa League uses three looped half-time clips and two
combined full-time clips. The videos are silent and chosen randomly.
The score overlay and video playback need in-game verification.

Run the score-flow regression tests from this directory with
`lua test_scores.lua`.
