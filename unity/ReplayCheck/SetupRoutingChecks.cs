using System;
using System.Collections.Generic;
using System.Security.Cryptography;
using System.Text;
using CommonDream.Story;
using GameKit.Core;

namespace CommonDream.ReplayCheck
{
    /// <summary>
    /// Offline, deterministic checks for the Arrange Isa setup (IsaSetup) and story-to-stage routing
    /// (StageRouting / StageRouter). Runs after the 27,000 + 4,096 replays in run_replay_check.ps1.
    /// </summary>
    internal static class SetupRoutingChecks
    {
        private static int _failures;
        private static int _passes;

        public static int Run(string nightJson, string daysJson)
        {
            _failures = 0;
            _passes = 0;
            var rules = new NightElevenRules(nightJson);
            var days = new Days12To14Rules(nightJson, daysJson);

            DefaultsMatchStory(rules);
            PresetsAreValidAndExact(rules);
            ShuffleIsSeededAndValid(rules);
            SwapAndStrengthPicking(rules);
            RuleTogglesCycleAndReachNewState(rules);
            SetupStateMatchesReplayHarness(rules);
            SeededRunsAreDeterministicPerPresetAndRules(rules);
            RoutingTablesCoverRealNodes(rules, days);
            RouterTracksPlacesAndScenes();
            RoutingHoldsAlongReplayPaths(rules);

            Console.WriteLine(string.Format("{0} Setup + routing checks: {1} passed, {2} failed",
                _failures == 0 ? "PASS" : "FAIL", _passes, _failures));
            return _failures == 0 ? 0 : 1;
        }

        private static void Check(bool ok, string what)
        {
            if (ok) { _passes++; return; }
            _failures++;
            Console.Error.WriteLine("  SETUP/ROUTING FAIL: " + what);
        }

        private static string Json(object v)
        {
            return StoryJson.Stringify(v, false);
        }

        // ---------------------------------------------------------------- setup

        private static void DefaultsMatchStory(NightElevenRules rules)
        {
            var s = new IsaSetup(rules);
            Check(StoryJson.DeepEquals(s.Dice, rules.Data["default_dice"]), "default dice = story default_dice");
            Check(s.Strengths.Count == 2 && s.Strengths[0] == "Weather Eye" && s.Strengths[1] == "Steady Hands",
                "default strengths = Weather Eye, Steady Hands (Godot)");
            Check(StoryJson.DeepEquals(s.Settings, rules.Data["default_settings"]), "default rules = story default_settings");
            Check(s.CanBegin, "default arrangement can begin");
            Check(s.DreamDie("Grit") == 4 && s.DreamDie("Charm") == 20, "dream dice mirror (d20->d4, d4->d20)");
        }

        private static void PresetsAreValidAndExact(NightElevenRules rules)
        {
            var s = new IsaSetup(rules);
            var rng = new Mulberry32(1L);
            for (int i = 0; i < IsaSetup.PresetNames.Length; i++)
            {
                Check(s.ApplyPreset(IsaSetup.PresetNames[i], rng), "preset applies: " + IsaSetup.PresetNames[i]);
                Check(s.DiceAreValid(), "preset is a permutation of the sizes: " + IsaSetup.PresetNames[i]);
            }
            s.ApplyPreset(IsaSetup.Pilot, rng);
            Check(StoryJson.DeepEquals(s.Dice, rules.Data["default_dice"]), "The pilot = default dice");
            s.ApplyPreset(IsaSetup.Listener, rng);
            Check(s.AwakeDie("Charm") == 20 && s.AwakeDie("Brains") == 12 && s.AwakeDie("Grit") == 10 &&
                  s.AwakeDie("Brawn") == 8 && s.AwakeDie("Flight") == 6 && s.AwakeDie("Fight") == 4, "The listener dice");
            s.ApplyPreset(IsaSetup.Stubborn, rng);
            Check(s.AwakeDie("Fight") == 20 && s.AwakeDie("Grit") == 12 && s.AwakeDie("Brawn") == 10 &&
                  s.AwakeDie("Brains") == 8 && s.AwakeDie("Charm") == 6 && s.AwakeDie("Flight") == 4, "The stubborn one dice");
            Check(!s.ApplyPreset("No such preset", rng), "unknown preset is refused");
        }

        private static void ShuffleIsSeededAndValid(NightElevenRules rules)
        {
            var stats = (List<object>)rules.Data["stats"];
            bool allValid = true, allSame = true, allMatchHarness = true;
            var hands = new HashSet<string>();
            for (int seed = 0; seed < 2000; seed++)
            {
                var a = new IsaSetup(rules);
                var b = new IsaSetup(rules);
                a.ApplyPreset(IsaSetup.Shuffle, new Mulberry32((long)seed));
                b.ApplyPreset(IsaSetup.Shuffle, new Mulberry32((long)seed));
                allValid &= a.DiceAreValid();
                allSame &= StoryJson.DeepEquals(a.Dice, b.Dice);

                // Same Fisher-Yates draw order as the replay harness's random-policy setup.
                var arr = (List<object>)StoryJson.DeepCopy(rules.Data["sizes"]);
                var rp = new Mulberry32((long)seed);
                for (int k = arr.Count - 1; k > 0; k--)
                {
                    int j = (int)Math.Floor(rp.Next() * (k + 1));
                    object t = arr[k]; arr[k] = arr[j]; arr[j] = t;
                }
                for (int i = 0; i < stats.Count; i++)
                    allMatchHarness &= StoryJson.AsLong(a.Dice[(string)stats[i]]) == StoryJson.AsLong(arr[i]);
                hands.Add(Json(a.Dice));
            }
            Check(allValid, "2,000 shuffles are all valid permutations");
            Check(allSame, "shuffle is deterministic per seed");
            Check(allMatchHarness, "shuffle matches the replay harness's Fisher-Yates");
            Check(hands.Count > 300, "shuffle spreads (" + hands.Count + " distinct hands of 720)");
        }

        private static void SwapAndStrengthPicking(NightElevenRules rules)
        {
            var s = new IsaSetup(rules);
            long grit = s.AwakeDie("Grit"), charm = s.AwakeDie("Charm");
            Check(!s.Pick("Grit") && s.Picked == "Grit", "first pick holds the stat");
            Check(!s.Pick("Grit") && s.Picked == "", "picking it again drops it");
            s.Pick("Grit");
            Check(s.Pick("Charm"), "second stat swaps");
            Check(s.AwakeDie("Grit") == charm && s.AwakeDie("Charm") == grit && s.Picked == "", "dice swapped, pick cleared");
            Check(s.DiceAreValid(), "swap keeps a valid permutation");
            Check(!s.Pick("Nonsense"), "unknown stat is ignored");

            s.ToggleStrength("Weather Eye");
            Check(s.Strengths.Count == 1 && !s.CanBegin, "untick leaves one strength; cannot begin");
            s.ToggleStrength("Night Watch");
            Check(s.Strengths.Count == 2 && s.CanBegin, "two strengths can begin");
            s.ToggleStrength("Soft Voice");
            Check(s.Strengths.Count == 2 && s.Strengths[0] == "Night Watch" && s.Strengths[1] == "Soft Voice",
                "a third pick drops the oldest");
            s.ToggleStrength("Not a strength");
            Check(s.Strengths.Count == 2, "unknown strength is ignored");
        }

        private static void RuleTogglesCycleAndReachNewState(NightElevenRules rules)
        {
            var s = new IsaSetup(rules);
            Check(s.RuleLabel("ties") == "Ties: challenge die wins", "ties label");
            s.CycleRule("ties", 1);
            Check(StoryJson.FormatValue(s.Settings["ties"]) == "player" && s.RuleLabel("ties") == "Ties: you win", "ties -> player");
            s.CycleRule("ties", 1);
            Check(StoryJson.FormatValue(s.Settings["ties"]) == "challenge", "ties wraps");
            s.CycleRule("explode", -1);
            Check(StoryJson.FormatValue(s.Settings["explode"]) == "once", "explode back -> once");
            s.CycleRule("cap", -1);
            Check(StoryJson.AsLong(s.Settings["cap"]) == 99 && s.RuleLabel("cap") == "No token cap", "cap back from 5 -> none");
            s.CycleRule("cap", 1);
            Check(StoryJson.AsLong(s.Settings["cap"]) == 5, "cap wraps to 5");
            s.SetRule("cap", 1);
            Check(StoryJson.AsLong(s.Settings["cap"]) == 3, "cap set to 3");

            s.ApplyPreset(IsaSetup.Listener, null);
            var st = s.NewState();
            var cfg = (Dictionary<string, object>)st["settings"];
            Check(StoryJson.FormatValue(cfg["explode"]) == "once" && StoryJson.AsLong(cfg["cap"]) == 3 &&
                  StoryJson.FormatValue(cfg["ties"]) == "challenge", "rules reach NewState settings");
            var wake = (Dictionary<string, object>)st["wake"];
            var dream = (Dictionary<string, object>)st["dream"];
            Check(StoryJson.AsLong(wake["Charm"]) == 20 && StoryJson.AsLong(dream["Charm"]) == 4, "preset dice reach wake/dream");
            Check(Json(st["strengths"]) == Json(new List<object> { "Weather Eye", "Steady Hands" }), "strengths reach NewState");
            s.Settings["cap"] = 5L;
            Check(StoryJson.AsLong(cfg["cap"]) == 3, "NewState copies settings (later edits don't leak)");
        }

        private static readonly Dictionary<string, object>[] HarnessSettings =
        {
            new Dictionary<string, object> { { "ties", "challenge" }, { "explode", "chain" }, { "cap", 5L } },
            new Dictionary<string, object> { { "ties", "player" }, { "explode", "chain" }, { "cap", 5L } },
            new Dictionary<string, object> { { "ties", "challenge" }, { "explode", "once" }, { "cap", 3L } }
        };

        /// <summary>The setup screen builds exactly the state the 27,000-run baseline harness builds.</summary>
        private static void SetupStateMatchesReplayHarness(NightElevenRules rules)
        {
            for (int k = 0; k < HarnessSettings.Length; k++)
            {
                var s = new IsaSetup(rules);
                s.ApplyPreset(IsaSetup.Pilot, null);
                s.Strengths.Clear();
                foreach (var kv in HarnessSettings[k])
                {
                    var opt = IsaSetup.FindRule(kv.Key);
                    int idx = -1;
                    for (int i = 0; i < opt.Values.Length; i++)
                        if (StoryJson.FormatValue(opt.Values[i]) == StoryJson.FormatValue(kv.Value)) idx = i;
                    s.SetRule(kv.Key, idx);
                }
                var mine = s.NewState();
                var theirs = rules.NewState(
                    (Dictionary<string, object>)StoryJson.DeepCopy(rules.Data["default_dice"]),
                    new List<object>(), HarnessSettings[k]);
                Check(Json(mine) == Json(theirs), "setup state == harness state for settings row " + k);
            }
        }

        /// <summary>Every preset x every rule combination plays to an ending, twice, with identical transcripts.</summary>
        private static void SeededRunsAreDeterministicPerPresetAndRules(NightElevenRules rules)
        {
            int combos = 0;
            using (var sha = SHA256.Create())
            {
                for (int p = 0; p < IsaSetup.PresetNames.Length; p++)
                    for (int t = 0; t < 2; t++)
                        for (int e = 0; e < 2; e++)
                            for (int c = 0; c < 3; c++)
                            {
                                string h1 = null;
                                bool ended = true;
                                for (int rep = 0; rep < 2; rep++)
                                {
                                    var s = new IsaSetup(rules);
                                    s.ApplyPreset(IsaSetup.PresetNames[p], new Mulberry32(1140L + p));
                                    s.SetRule("ties", t);
                                    s.SetRule("explode", e);
                                    s.SetRule("cap", c);
                                    int errs = rules.Errors.Count;
                                    var st = s.NewState();
                                    rules.Start(st);
                                    var rng = new Mulberry32(7000L + combos);
                                    int steps = 0;
                                    while (st["ending"] == null && steps++ < 400)
                                    {
                                        var v = (Dictionary<string, object>)st["view"];
                                        string kind = StoryJson.FormatValue(v["kind"]);
                                        if (kind == "choices")
                                            rules.Choose(st, (int)Math.Floor(rng.Next() * ((List<object>)v["choices"]).Count));
                                        else if (kind == "check")
                                        {
                                            var opts = (List<object>)((Dictionary<string, object>)v["check"])["options"];
                                            rules.Accept(st, rules.Roll(st, (int)Math.Floor(rng.Next() * opts.Count), rng));
                                        }
                                        else if (kind == "progress")
                                            rules.AcceptProgress(st, rules.ProgressRoll(st, rng));
                                        else break;
                                    }
                                    ended &= st["ending"] != null && rules.Errors.Count == errs;
                                    string h = Hex(sha.ComputeHash(Encoding.UTF8.GetBytes(Json(st["transcript"]))));
                                    if (rep == 0) h1 = h;
                                    else Check(h == h1, "deterministic transcript: " + IsaSetup.PresetNames[p] + " t" + t + " e" + e + " c" + c);
                                }
                                Check(ended, "reaches an ending without errors: " + IsaSetup.PresetNames[p] + " t" + t + " e" + e + " c" + c);
                                combos++;
                            }
            }
            Check(combos == 48, "48 preset x rule combinations covered");
        }

        private static string Hex(byte[] b)
        {
            var sb = new StringBuilder(b.Length * 2);
            for (int i = 0; i < b.Length; i++) sb.Append(b[i].ToString("x2"));
            return sb.ToString();
        }

        // ---------------------------------------------------------------- routing

        private static void RoutingTablesCoverRealNodes(NightElevenRules rules, Days12To14Rules days)
        {
            foreach (var kv in StageRouting.Locations)
            {
                Check(rules.Nodes.ContainsKey(kv.Key), "Night Eleven node exists: " + kv.Key);
                Check(StageRouting.Walks.ContainsKey(kv.Value) && StageRouting.Places.ContainsKey(kv.Value),
                    "place has a walk prompt and title: " + kv.Value);
            }
            foreach (var kv in StageRouting.ArcPlaces)
            {
                Check(days.Nodes.ContainsKey(kv.Key), "Days 12-14 node exists: " + kv.Key);
                Check(StageRouting.Walks.ContainsKey(kv.Value) && StageRouting.Places.ContainsKey(kv.Value),
                    "arc place has a walk prompt and title: " + kv.Value);
            }
            foreach (var k in StageRouting.NodeFocus.Keys) Check(rules.Nodes.ContainsKey(k), "focus node exists: " + k);
            foreach (var k in StageRouting.ArcFocus.Keys) Check(days.Nodes.ContainsKey(k), "arc focus node exists: " + k);
            foreach (var k in StageRouting.AutoArriveNodes) Check(rules.Nodes.ContainsKey(k), "auto-arrive node exists: " + k);

            var bakery = StageRouting.Route("bakery", false, null, false);
            Check(bakery.Scene == StageRouting.BakeryScene && bakery.Focus == "Tomas" && bakery.Prompt == "Walk to Tomas",
                "bakery -> Bakery scene, walk to Tomas");
            var choice = StageRouting.Route("tomasChoice", false, null, false);
            Check(choice.Location == "bakery" && choice.AutoArrive, "tomasChoice stays in the bakery, no walk");
            var quay = StageRouting.Route("quay", false, null, false);
            Check(quay.Scene == StageRouting.QuayScene && quay.Focus == "Ilse" && quay.Prompt == "Look for Ilse", "quay -> Ilse");
            var shed = StageRouting.Route("shedTalk", false, null, false);
            Check(shed.Focus == "Delphine" && shed.Shot == "interior", "shed -> Delphine, interior shot");
            Check(StageRouting.Route("teaSteal", false, null, false).Prompt == "Go to the apron", "teaSteal prompt");
            Check(StageRouting.Route("teaAsk", false, null, false).Shot == "tea", "tea shot");
            Check(StageRouting.Route("hand", false, "June", false).Focus == "June", "hand -> the caller");
            Check(StageRouting.Route("juneAsk", false, null, false).Focus == "June", "juneAsk -> June at the fire");
            Check(StageRouting.Route("linnet", false, null, false).Anchor == "TheLinnet", "linnet walks to the boat");
            Check(StageRouting.Route("watch", true, null, false).Prompt == "Check on Pim", "arc watch prompt");
            Check(StageRouting.Route("watch", false, null, false).Prompt == "Take watch", "night watch prompt");
            Check(StageRouting.Route("broadcast", true, null, false).Location == "leanto", "arc broadcast -> lean-to");
            Check(!StageRouting.Route("aloud", false, null, true).HasLocation, "endings have no place");
            Check(StageRouting.Route("fire", false, null, true).AutoArrive, "an ending skips the walk");
        }

        private static void RouterTracksPlacesAndScenes()
        {
            var r = new StageRouter(StageRouting.QuayScene);
            var a = r.Advance("seven", false, null, false);
            Check(a.NewPlace && !a.ChangeScene && a.Route.Location == "fire", "seven: new place (fire), same scene");
            var b = r.Advance("juneAsk", false, null, false);
            Check(!b.NewPlace && !b.ChangeScene, "juneAsk: same place, no walk");
            var c = r.Advance("bakery", false, null, false);
            Check(c.NewPlace && c.ChangeScene && c.Route.Scene == StageRouting.BakeryScene, "bakery: change to Bakery scene");
            var d = r.Advance("tomasChoice", false, null, false);
            Check(!d.NewPlace && !d.ChangeScene, "tomasChoice: stays in bakery");
            var e = r.Advance("dawn", false, null, false);
            Check(e.NewPlace && e.ChangeScene && e.Route.Scene == StageRouting.QuayScene, "dawn: back to the Quay scene");
            var f = r.Advance("aloud", false, null, true);
            Check(!f.ChangeScene && !f.Route.HasLocation && r.CurrentScene == StageRouting.QuayScene, "ending keeps the scene");

            // A fresh stage in the Bakery (after a carried scene change) walks up again rather than reloading.
            var g = new StageRouter(StageRouting.BakeryScene).Advance("bakery", false, null, false);
            Check(g.NewPlace && !g.ChangeScene, "carried into Bakery: walk to Tomas, no second load");
        }

        /// <summary>Routes every node along 600 seeded baseline-style runs: no unknown places, no ping-pong loads.</summary>
        private static void RoutingHoldsAlongReplayPaths(NightElevenRules rules)
        {
            int routed = 0, loads = 0, runs = 0;
            bool promptsOk = true;
            for (int i = 0; i < 600; i++)
            {
                var s = new IsaSetup(rules);
                s.ApplyPreset(IsaSetup.Shuffle, new Mulberry32((long)i));
                var st = s.NewState();
                rules.Start(st);
                var rng = new Mulberry32((long)i * 31L + 5L);
                var router = new StageRouter(StageRouting.QuayScene);
                int steps = 0;
                while (steps++ < 400)
                {
                    var step = router.Advance(StoryJson.FormatValue(st["node"]), false,
                        st["caller"] == null ? null : StoryJson.FormatValue(st["caller"]), st["ending"] != null);
                    if (step.Route.HasLocation)
                    {
                        routed++;
                        promptsOk &= step.Route.Prompt.Length > 0 && step.Route.Place.Length > 0;
                    }
                    if (step.ChangeScene) loads++;
                    if (st["ending"] != null) break;
                    var v = (Dictionary<string, object>)st["view"];
                    string kind = StoryJson.FormatValue(v["kind"]);
                    if (kind == "choices")
                        rules.Choose(st, (int)Math.Floor(rng.Next() * ((List<object>)v["choices"]).Count));
                    else if (kind == "check")
                    {
                        var opts = (List<object>)((Dictionary<string, object>)v["check"])["options"];
                        rules.Accept(st, rules.Roll(st, (int)Math.Floor(rng.Next() * opts.Count), rng));
                    }
                    else if (kind == "progress")
                        rules.AcceptProgress(st, rules.ProgressRoll(st, rng));
                    else break;
                }
                runs++;
            }
            Check(promptsOk, "every routed node along 600 runs has a prompt and place title");
            Check(loads <= runs * 2, "scene loads stay at most 2 per run (bakery and back): " + loads + " in " + runs + " runs");
            Check(routed > runs, "nodes were routed (" + routed + ")");
        }
    }
}
