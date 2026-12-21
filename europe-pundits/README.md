# European pundit test

Install both `ODU_Champions_Pundits_Test.zip` and
`ODU_Europa_Pundits_Videos.zip` as described in
`INSTALL_EUROPE_PUNDITS.txt`. The configuration is based on the user's
supplied IntroServer and score modules; it does not replace a renderer.

Champions League uses three combined half-time clips and two combined
full-time clips. Europa League uses three looped half-time clips and two
combined full-time clips. The videos are silent and chosen randomly.
The score overlay and video playback need in-game verification.

Run the score-flow regression tests from this directory with
`lua test_scores.lua`.
