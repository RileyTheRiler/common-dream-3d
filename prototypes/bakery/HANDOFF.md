# Common Dream 3D playtest handoff

## 2026-12-11 · Bakery ending pacing

Tomas takes the existing beat before answering. His final line stays readable until Continue, then the scene fades to Replay.

Verified in windowed Godot 4.8 with physical keyboard scan codes. PID 18564 took the direct island route, chose Stay with Enter, waited over four seconds on Tomas's final line, then continued and replayed. PID 20684 boarded at the island landing, crossed to the bow, read the weather observation, returned to the stern and disembarked at the landing. Isa then walked to the fire and met Tomas. Space advanced dialogue and the Down arrow selected Leave. The final reply was still visible after four seconds and Space reached Replay. Both engine logs were clean. Window captures use the cd-p1 prefix in the Windows temporary directory.

Next priority is carrying the world interaction key E through the dialogue so the first conversation stays playable with the same hand position.

## 2026-12-11 · Consistent dialogue controls

E activates the focused Continue, reply, or Replay button. The interface shows the keyboard controls. The arrow keys select replies, and Enter and Space still activate buttons.

Verified in windowed Godot 4.8. PID 25832 took the direct route. Holding E opened dialogue on line one, moved just one line per press, and left Tomas's final reply on screen after the reaction pause. Down and E selected Leave, and E reached and activated Replay. PID 10108 took the full Linnet route, including the weather observation and disembark, before choosing Stay with arrow keys and Enter. Space advanced and ended the dialogue, and Enter activated Replay. Both logs were clean. Captures use the cd-p2 prefix in the Windows temporary directory.

Next priority is letting the player linger over the weather observation while standing at the bow.

## 2026-12-11 · Time at the bow

Isa turns toward open water when reading the weather. The caption stays until she steps away from the fitting, and walking back brings back the Look out prompt.

Verified in windowed Godot 4.8. PID 22100 boarded, read the line, lingered 4.5 seconds, walked away, and returned and read it again. Isa walked back to the stern, disembarked at the original landing, used the fire, and opened the bakery dialogue. PID 17500 took the direct route and opened dialogue. Both logs were clean. Captures use the cd-p3 prefix in the Windows temporary directory.

Next priority is letting Tomas pause his work when Isa speaks.

## 2026-12-11 · Tomas at the workbench

Tomas works the dough during the approach and eases his hands to rest as Isa begins the conversation.

Verified in windowed Godot 4.8. The earlier build in PID 17500 showed arm motion during dialogue. In PID 21248, two captures of the same arm region 330 ms apart matched pixel for pixel once Tomas settled, and captures taken before speaking showed movement. PID 21248 took the direct route, chose Stay, and used Replay. PID 21356 took the Linnet route with the bow observation and returned to the fire, chose Leave, and continued to Replay. Both logs were clean. Captures use the cd-p4 prefix in the Windows temporary directory.

Next priority is making Isa sit briefly at the fire before the dream fade.

## 2026-12-11 · Campfire seating

Isa settles onto the existing bench and faces the flame for a short beat before the dream fade.

Verified in windowed Godot 4.8. PID 17972 confirmed E at spawn does not activate the fire, then took the direct route, showed the seated pose before the fade, and played Stay. PID 17280 boarded, read the bow observation, returned to the landing, sat at the fire, and played Leave through Replay. Both logs were clean. Captures use the cd-p5 prefix in the Windows temporary directory.

Next priority is preserving more detail on Tomas's loaves under the workbench lamp.

## 2026-12-11 · Workbench light

Softened the workbench lamp and warmed the dough tones so the loaves keep their shape and scoring under the lamp.

Verified in windowed Godot 4.8. The first tuning was too subtle. Final captures of the same workbench region showed 263 pixels with red and green both at least 250, down from 598 in the earlier build. The workbench remained the brightest area of the room and the Talk prompt read clearly. Final build PID 2556 took the direct route, chose Stay, and replayed. Final build PID 5792 took the Linnet route with the bow observation before choosing Leave and reaching Replay. Both logs were clean. Captures use the cd-p6-final prefix in the Windows temporary directory.

Next priority is a small amber cue for the stern return point, in the same visual language as the island landing.

## 2026-12-11 · Stern return cue

Added a small amber stroke to the existing tiller handle while Disembark is available. The deck layout and colliders are as established.

Verified in windowed Godot 4.8. PID 24188 boarded and disembarked immediately, reboarded, stepped out of range, and confirmed that E did not disembark and the prompt and cue were gone. Isa walked to the bow, read the weather, walked back to the reappearing cue, and disembarked at the same landing. The run continued through the campfire, Leave, and Replay. PID 6324 took the direct route through Stay and used Replay. Both logs were clean. Compared the in-range capture against the earlier stern frame to confirm the amber stroke. Captures use the cd-p7 prefix.

Resume from the main scene in bakery/project.godot. Highest priority is a default-window-size first-play check of the walk from the bakery entrance to Tomas from both sides of the workbench. Check whether the floor ring and prompt lead a player toward the accessible front edge when approaching along the pantry wall. The current changes are verified at 760x408.

The windowed keyboard harness and captures are in the Windows temporary directory. Run cd-launch.ps1 with a log label to open the project and print its PID, then cd-play.ps1 with that PID and comma-separated physical key steps. The player harness checks foreground ownership before each step. Baseline processes were 15960, 18520, 6836, and 2556. Intermediate lighting trials used 18808 and 7120. Windows reused PID 2556 for the final direct lighting test after the baseline process exited. The two pre-existing game processes (6828 and 12756) were left alone.

## 2026-12-11 · Bakery approach

Widened and warmed the existing floor ring. The Talk prompt and E now work across the accessible front edge of the workbench.

Verified from the normal main scene at the default 1152×648 client size with physical scan codes. Baseline PID 10292 checked the pantry and oven approaches. Changed-build PID 23928 took the direct route, tried E at the entry mat, talked from the oven end of the front edge, chose Stay, and used Replay. PID 23460 boarded the Linnet, read the bow observation, returned to the stern and the same landing, sat by the fire, and talked from the pantry end of the front edge. Both Stay and Leave were checked in that process across Replay. Logs were clean. An additional route-finding run used PID 17392. Captures use cd-p8.

Next priority is the bakery reply beat. PID 23460 reproduced the blank text under Tomas's portrait during the pause after Isa's chosen line. Keep Isa's line readable through the beat and check that an extra keypress cannot skip Tomas's reply.

## 2026-12-11 · Isa's line during Tomas's pause

Isa's selected portrait and line hold through Tomas's reaction beat. His reply then appears with Continue focused.

Verified in Godot 4.8 at the default window size. Baseline PID 23460 reproduced the blank pause. PID 1868 took the direct route and played Stay with Enter and E. An extra Space during the beat did not skip Tomas. PID 17204 boarded the Linnet, read the weather, returned to the same landing, and entered the bakery through the campfire. Down and E chose Leave. An extra E during the beat did not skip Tomas. Both endings reached Replay and returned to the first dialogue line. Both logs were clean. Captures use cd-p9.

Next priority is letting W and S select bakery replies alongside the arrow keys, so players who walked with WASD can choose and confirm with the same hand.

## 2026-12-11 · Reply navigation with W and S

W and S select the upper and lower bakery replies. The menu shows both movement-key options.

Verified at the default size in Godot 4.8. Baseline PID 1868 ignored W and S at the choice menu. Changed-build PID 17592 took the direct route, checked that W and S did not advance regular dialogue, moved focus with W/S and both arrows, and played Stay through Replay. PID 10928 took the Linnet route with the bow observation and disembarked at the original landing. E did nothing at the pantry side outside the Talk zone. Isa then stepped to the front, chose Leave with S and E, advanced Tomas's beat with Space, and used Replay. Both logs were clean. Captures use cd-p10.

Next priority is softening Isa's snap toward open water when she reads the weather. Check that she can walk away during the turn and repeat the observation on returning to the bow.

## 2026-12-11 · Turn toward open water

Isa turns toward open water over a short beat while she reads the weather. Walking takes over as soon as she moves.

Verified at the default size in Godot 4.8. Baseline PID 12232 showed the snap to the final pose. In changed-build PID 26424, captures showed an intermediate pose and the settled pose with the caption up. Isa walked out of range, returned to the Look out prompt, started a second reading, and walked away during the turn. She reached the stern, disembarked at the same landing, entered the bakery, and played Leave through Replay. PID 15640 took the direct route through Stay and Replay. All three logs were clean. Captures use cd-p11.

Next priority is the landing cue. Check that the post reads as an optional destination from the island spawn and carries a small amber edge when approached.

## 2026-12-11 · Mooring post cue

The post carries a muted amber edge from the island spawn and brightens when the boarding prompt appears. The campfire still dominates the view.

Verified at the default size in Godot 4.8. Baseline PID 24160 had no amber at the post from spawn. The changed capture had six warm pixels in the same post crop, growing to eleven with the prompt up and returning to six after backing out. PID 2536 checked E at spawn and took the direct route through Stay and Replay. PID 22284 backed out of boarding range, checked E, reapproached, boarded, observed the weather, and returned to the original landing with the bright cue. The run continued through the fire, Leave, and Replay. Logs were clean. Captures use cd-p12.

Next priority is Tomas acknowledging Isa when she speaks from either end of the workbench. Check his gaze and working pose from the two approaches.

## 2026-12-11 · Tomas looks up

As his hands settle, Tomas turns his head slightly toward Isa, including when she speaks from either end of the workbench.

Verified at the default size in Godot 4.8. Baseline PID 19832 showed the forward pose during dialogue. Changed-build captures showed matching working poses and different listening orientations from each side. PID 14124 took the direct route, spoke at the oven end, and played Stay and Replay. PID 15172 read the weather, returned to the same landing, spoke from the pantry half of the workbench, and played Leave and Replay. All logs were clean. Captures use cd-p13.

Next priority is the bow prompt. When Isa stands against the rail, Look out can overlap her head. Check placement throughout the reachable bow area.

## 2026-12-11 · Bow prompt clearance

Raised Look out above Isa's head while keeping it anchored over the bow fitting.

Verified at the default size in Godot 4.8. Baseline PID 18472 showed the overlap. PID 16564 checked the prompt outside range, on approach, and at the rail, then read the weather, returned to the stern, and disembarked at the original landing. Isa continued through the campfire, Leave, and Replay. PID 11296 took the direct route through Stay and Replay. Logs were clean. Captures use cd-p14.

Next priority is keyboard movement across the campfire fade. Hold W while using E at the seat and check whether Isa walks off the bakery entry mat while the room is still dark.

## 2026-12-11 · Bakery arrival during the fade

Isa stays on the bakery entry mat until the room is visible. Movement held past the reveal takes effect immediately afterward.

Verified at the default size with physical scan codes in Godot 4.8. In baseline PID 10260, holding W and E for 1.57 seconds at the island seat carried Isa off the entry mat during the fade. In PID 23044 the same input left her on the mat. E at the mat did not start dialogue, and the direct run reached Stay and Replay. PID 18788 completed the Linnet route including the weather and return to the same landing. After holding W through the end of the fade, Isa began walking once the room was visible, then played Leave through Replay. Logs were clean. Captures use cd-p15.

Next priority is a 760×408 first-play check of the changed bakery UI. Check that both keyboard hints and the two reply choices are readable and that held Enter or Space advances a single turn per press.

## 2026-12-11 · Dialogue controls at smaller window sizes

Increased the type size for the choice hint and dialogue buttons. Widened Replay to keep its larger label centered.

Verified in Godot 4.8 with physical keyboard input. At 760×408, baseline PID 18840 showed the small hint and advanced one turn per held Enter or Space. Changed-build PID 20900 repeated both holds, checked the larger hint and both choices with no clipping, and took the direct route through Stay and Replay. PID 9984 took the Linnet route, used Look out, disembarked at the same landing, and reached Leave and Replay. At 1152×648, PID 22352 checked the choice panel, selected Leave with arrows and Enter, and used Replay. Logs were clean. An unused hidden launch was PID 24964. Captures use cd-p16.

Next priority is Isa's visibility along the north tree line. Reproduce with the normal island camera, then find the smallest correction that preserves the tree silhouettes and leaves the fire and landing approaches intact.

### North tree line baseline

Started the visibility check on the last verified build. PID 5920 reproduced branches hiding Isa's torso. From spawn, use W for 1750 ms, A for 450 ms, S for 420 ms, then W for 1400 ms. The cd-p17-under-canopy capture shows the overlap when Isa stops. A for 330 ms and S for 800 ms bring her back into view. The Godot log was clean.

No tree changes are pending. Next, distinguish walk-through overlap from camera-only occlusion at the marked tree, then test the smallest local correction against this sequence and replay both main routes.

## 2026-12-11 · North tree line clearance

The island foliage tiers use their visible geometry for collision. The tree silhouettes and fixed camera are preserved. Baseline PID 4792 reproduced the overlap using the sequence above. A temporary position probe in PID 10604 located Isa 0.43 m from the trunk at (-1.32, 0, -3.46), inside the lowest tier at torso height. Probe PID 16072 recorded the same stopping position.

Verified in Godot 4.8 at 1152×648 with physical scan codes. PID 15748 repeated the same approach, stayed visibly outside the branches, and could walk sideways and back into the clearing. Compare cd-p17-under-canopy with cd-p17-solid-contact, cd-p17-solid-lateral and cd-p17-solid-clear. PID 14680 took the direct route through Stay and activated Replay. PID 13764 boarded at the landing, walked from stern to bow, read the weather, returned to the stern and disembarked at the original landing, then reached the bakery and played Stay through Replay. Verified-build logs were clean. Intermediate PID 22312 caught an inferred-type parse error that was corrected before the successful launches.

Next priority is Talk prompt clearance over Tomas. The cd-p17-direct-talk capture from PID 14680 shows the text crossing his face from the pantry half of the accessible front edge. Check the opposite approach and test lifting the prompt while keeping it clearly anchored at the workbench.

## 2026-12-11 · Talk prompt clearance

Moved Talk forward and up over the accessible edge of the workbench. Its text clears Tomas's head and the lamp from either end of the approach.

Verified in Godot 4.8 at 1152×648 with physical scan codes. Baseline PID 26208 reproduced the overlap from the oven side, and PID 14680 showed it from the pantry half. Changed-build PID 23764 checked E at the entry mat, talked from the oven side, played Stay and replayed into the first line. PID 15272 boarded, crossed to the bow, read the weather, walked back and disembarked at the original landing, then talked from the pantry half. That run checked Stay and Leave across Replay. Logs were clean. Compare cd-p18-baseline-oven, cd-p18-oven and cd-p18-pantry.

Next priority is Isa's walking pose when input presses into the island shoreline. Hold S from spawn until her position stops changing and compare two held-input frames. Check that she can still walk along the shore and step away before trying a local stride correction.
