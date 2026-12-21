# European pundit test

The first test missed some competition IDs; the ID fix corrected them.
A separate crash was reported after an EPL video, but its cause was not
established. `ODU_Europa_Original_Intros_Test.zip` restores the supplied
Europa half-time and full-time intros before the pundit clips. It is not
a crash fix and requires in-game verification.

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
