# review-lab

Generic Guideline 2.1 screen-recording lab for the Godot iOS games.

`sim-record.yml` checks out any game repo, injects a hook-free autopilot at build time
(`review_autopilot_generic.gd`), builds it for the iOS simulator, records a walkthrough and
uploads `review-sim-recording` as an artifact. Nothing is committed to the game repo.

Dispatch:

- `game_repo`: e.g. `lm203688/shadowplay`
- `bundle_id`: e.g. `com.lixing.shadowplay`
- `export_preset`: usually `iOS`

The autopilot is armed only when `APP_REVIEW_AUTOPILOT=1`, so production builds stay inert.
