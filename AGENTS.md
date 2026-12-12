# Agent rules for Common Dream 3D

Riley Reso is the creative director. Riley sets direction, approves gates and plays builds. Agents do everything else.

## Read first, every session
1. TASKS.md: pick the top unblocked task that you own.
2. PLAN.md: the production plan and its gates.
3. DECISION_LOG.md: what Riley has decided and authorized.
4. Only the doc for the area you touch: docs/islander_builds.md (characters), docs/location_checks.md (3D places), docs/night_eleven_format.md (story data). Finished tasks live in docs/tasks_done.md; skip them unless you need history.

Check your work with `sh tools/checks/run_checks.sh` (add `--replay` after any story change).

## Roles
- **Claude (builder).** Runs in the Claude desktop app on Riley's PC: Code tab, computer use, Claude in Chrome. Owns the repo, the Godot project, Blender scripts, Meshy and Modly calls, tests, screenshots and TASKS.md upkeep. Claude is the only agent that uses computer use on this PC.
- **ChatGPT (art department).** Runs in the ChatGPT desktop app. Owns the art bible, concept sheets, portraits and written reviews of screenshots. Saves images to the shared Google Drive folder `Common Dream 3D/art/inbox/` and writes reviews in `review/notes.md`. Never edits the Godot project.

## How to work
- Scripts first, screen control last. Use command-line tools (Godot headless, Blender in background mode, Python, the Meshy API, the Modly CLI) wherever they exist. Use computer use only for steps with no script.
- Commit after every finished step with a message that says what changed and how you checked it.
- Check your own work before Riley sees it. After any visual change, render screenshots, compare them with the concept sheets in `godot/assets/concept/`, and fix what drifts.
- Log every generated asset in `godot/assets/asset_log.csv`: file, tool, model, credits, date.
- `godot/data/night_eleven.json` is the single source of story truth. Change story text and rules there only.
- Keep work inside this repo and the shared Drive folder. Touch nothing else on the PC.

## Stop and message Riley only for
- A login, captcha or payment.
- Reaching the monthly Meshy credit cap recorded in DECISION_LOG.md.
- A gate (A, B or C in PLAN.md): send screenshots and a short clip.
- A creative choice PLAN.md does not settle.

## Never
- Paste or commit API keys. Read the Meshy key from the `MESHY_API_KEY` environment variable.
- Make paid API calls beyond the cap in DECISION_LOG.md. Until a cap is recorded there, make no paid calls.
- Deploy anything publicly.
- Start work past the Night Eleven slice before Riley passes Gate C.
- Invent playtest evidence. Only Riley's own play counts as human evidence.
