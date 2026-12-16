using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Security.Cryptography;
using System.Text;
using CommonDream.Story;
using GameKit.Core;

namespace CommonDream.ReplayCheck
{
    /// <summary>
    /// Verifies C# NightElevenRules against all 27,000 recorded browser/Godot v0.5 runs
    /// (ending, steps, spends, state summary, and verbatim transcript SHA-256)
    /// AND verifies all 4,096 Days 12-14 continuation replays.
    /// </summary>
    internal static class Program
    {
        private static readonly string[] Policies = { "random", "honest", "hider" };
        private static readonly Dictionary<string, object>[] Settings =
        {
            new Dictionary<string, object> { { "ties", "challenge" }, { "explode", "chain" }, { "cap", 5L } },
            new Dictionary<string, object> { { "ties", "player" }, { "explode", "chain" }, { "cap", 5L } },
            new Dictionary<string, object> { { "ties", "challenge" }, { "explode", "once" }, { "cap", 3L } }
        };
        private const int RunsPerCell = 3000;
        private static readonly UTF8Encoding Utf8NoBom = new UTF8Encoding(false);

        private static int Main(string[] args)
        {
            string repoRoot = args.Length > 0 ? args[0] : Directory.GetCurrentDirectory();
            string nightJson = Path.Combine(repoRoot, "godot", "data", "night_eleven.json");
            string daysJson = Path.Combine(repoRoot, "godot", "data", "days_12_14.json");
            string baselineCsv = Path.Combine(repoRoot, "godot", "tests", "baseline", "night_eleven_v0.5_runs.csv");

            int limit = 27000;
            if (args.Length > 1) int.TryParse(args[1], out limit);

            var rules = new NightElevenRules(nightJson);
            var refProblems = rules.CheckRefs();
            Console.WriteLine("CheckRefs(night_eleven.json): " + refProblems.Count + " problems");
            if (refProblems.Count > 0)
            {
                for (int i = 0; i < Math.Min(10, refProblems.Count); i++)
                    Console.Error.WriteLine("  REF: " + refProblems[i]);
                return 1;
            }

            int rc1 = RunNightElevenReplay(rules, baselineCsv, limit);
            int rc2 = RunDays12To14(nightJson, daysJson);
            int rc3 = SetupRoutingChecks.Run(nightJson, daysJson);
            return (rc1 == 0 && rc2 == 0 && rc3 == 0) ? 0 : 1;
        }

        private static int RunNightElevenReplay(NightElevenRules rules, string baselineCsv, int limit)
        {
            var sw = Stopwatch.StartNew();
            var baseline = new Dictionary<int, string[]>();
            foreach (string raw in File.ReadAllLines(baselineCsv, Utf8NoBom))
            {
                if (string.IsNullOrEmpty(raw) || raw.StartsWith("#", StringComparison.Ordinal) || raw.StartsWith("run,", StringComparison.Ordinal))
                    continue;
                string[] cols = raw.Split(',');
                baseline[int.Parse(cols[0])] = cols;
            }

            int total = Math.Min(limit, baseline.Count);
            int ok = 0;
            int errRuns = 0;
            var mismatches = new List<string>();
            var reached = new Dictionary<string, int>();
            foreach (var k in rules.Nodes.Keys) reached[k] = 0;

            using (var sha = SHA256.Create())
            {
                for (int i = 0; i < total; i++)
                {
                    int errsBefore = rules.Errors.Count;
                    string policy;
                    int setting, steps, spends;
                    List<string> path;
                    var st = RunOne(rules, i, out policy, out setting, out path, out steps, out spends);
                    if (rules.Errors.Count > errsBefore) errRuns++;

                    var seen = new HashSet<string>(path);
                    foreach (var id in seen)
                    {
                        if (reached.ContainsKey(id)) reached[id]++;
                    }

                    var transcript = (List<object>)st["transcript"];
                    var sb = new StringBuilder();
                    for (int t = 0; t < transcript.Count; t++)
                    {
                        if (t > 0) sb.Append('\n');
                        sb.Append(StoryJson.FormatValue(transcript[t]));
                    }
                    string hash = Sha256Hex(sha, sb.ToString());
                    string[] got =
                    {
                        i.ToString(), policy, setting.ToString(), StoryJson.FormatValue(st["ending"]),
                        steps.ToString(), spends.ToString(), Summary(rules, st), hash
                    };
                    string[] want = baseline[i];

                    var diffs = new List<string>();
                    string[] names = { "run", "policy", "setting", "ending", "steps", "spends", "summary", "sha256" };
                    for (int c = 0; c < names.Length; c++)
                    {
                        if (got[c] != want[c]) diffs.Add(names[c]);
                    }
                    if (diffs.Count == 0)
                    {
                        ok++;
                    }
                    else if (mismatches.Count < 15)
                    {
                        mismatches.Add("run " + i + " (" + policy + ", setting " + setting + "): " + string.Join(", ", diffs) +
                            " | want=" + string.Join(",", want, 3, 4) + " got=" + string.Join(",", got, 3, 4));
                    }
                }
            }

            sw.Stop();
            Console.WriteLine(string.Format("Night Eleven C# Replay: {0}/{1} IDENTICAL in {2:F2}s (mismatched={3}, errRuns={4}, errors={5})",
                ok, total, sw.Elapsed.TotalSeconds, total - ok, errRuns, rules.Errors.Count));

            for (int i = 0; i < mismatches.Count; i++)
                Console.Error.WriteLine("  MISMATCH: " + mismatches[i]);
            for (int i = 0; i < Math.Min(10, rules.Errors.Count); i++)
                Console.Error.WriteLine("  ERROR: " + rules.Errors[i]);

            return (ok == total && rules.Errors.Count == 0) ? 0 : 1;
        }

        private static Dictionary<string, object> RunOne(
            NightElevenRules rules, int i,
            out string policy, out int setting, out List<string> path, out int steps, out int spends)
        {
            setting = i / (RunsPerCell * Policies.Length);
            policy = Policies[(i / RunsPerCell) % Policies.Length];
            var rd = new Mulberry32((long)i * 7919L + 17L);
            var rp = new Mulberry32((long)i * 104729L + 3L);

            Dictionary<string, object> dice;
            List<object> strengths;
            Setup(rules, policy, rp, out dice, out strengths);

            var st = rules.NewState(dice, strengths, Settings[setting]);
            rules.Start(st);
            path = new List<string> { (string)st["node"] };
            steps = 0;
            spends = 0;

            while (st["ending"] == null)
            {
                steps++;
                if (steps > 400) break;
                var v = (Dictionary<string, object>)st["view"];
                string kind = StoryJson.FormatValue(v["kind"]);
                if (kind == "choices")
                {
                    int idx = PolChoose(policy, rp, (List<object>)v["choices"]);
                    rules.Choose(st, idx);
                }
                else if (kind == "check")
                {
                    var chk = (Dictionary<string, object>)v["check"];
                    if (chk["secretOpt"] != null && PolSecretOpt(policy, rp))
                    {
                        rules.ChooseSecret(st);
                    }
                    else
                    {
                        int idx = PolOption(policy, rp, (List<object>)chk["options"]);
                        var r = rules.Roll(st, idx, rd);
                        for (int g = 0; g < 12; g++)
                        {
                            string k = PolSpend(policy, rp, NightElevenRules.Result(st, r), rules.SpendOptions(st, r));
                            if (k == null) break;
                            rules.Spend(st, r, k, rd);
                            spends++;
                        }
                        rules.Accept(st, r);
                    }
                }
                else if (kind == "progress")
                {
                    rules.AcceptProgress(st, rules.ProgressRoll(st, rd));
                }
                else
                {
                    break;
                }
                path.Add((string)st["node"]);
            }
            return st;
        }

        private static void Setup(NightElevenRules rules, string policy, Mulberry32 rp, out Dictionary<string, object> dice, out List<object> strengths)
        {
            if (policy != "random")
            {
                dice = (Dictionary<string, object>)StoryJson.DeepCopy(rules.Data["default_dice"]);
                strengths = new List<object>();
                return;
            }
            var arr = (List<object>)StoryJson.DeepCopy(rules.Data["sizes"]);
            for (int k = arr.Count - 1; k > 0; k--)
            {
                int j = (int)Math.Floor(rp.Next() * (k + 1));
                object t = arr[k];
                arr[k] = arr[j];
                arr[j] = t;
            }
            var stats = (List<object>)rules.Data["stats"];
            dice = new Dictionary<string, object>();
            for (int i = 0; i < stats.Count; i++)
                dice[(string)stats[i]] = arr[i];

            var pool = new List<string>(((Dictionary<string, object>)rules.Data["strengths"]).Keys);
            int n = (int)Math.Floor(rp.Next() * 3);
            strengths = new List<object>();
            for (int k = 0; k < n; k++)
            {
                int pick = (int)Math.Floor(rp.Next() * pool.Count);
                strengths.Add(pool[pick]);
                pool.RemoveAt(pick);
            }
        }

        private static int PolChoose(string policy, Mulberry32 rp, List<object> choices)
        {
            int n = choices.Count;
            if (policy == "random") return (int)Math.Floor(rp.Next() * n);
            var idx = new List<int>();
            for (int i = 0; i < n; i++)
            {
                var c = (Dictionary<string, object>)choices[i];
                if (policy == "honest" && c["secret"] == null) idx.Add(i);
                else if (policy == "hider" && c["secret"] != null && (bool)c["held"]) idx.Add(i);
            }
            if (idx.Count > 0) return idx[(int)Math.Floor(rp.Next() * idx.Count)];
            return (int)Math.Floor(rp.Next() * n);
        }

        private static int PolOption(string policy, Mulberry32 rp, List<object> opts)
        {
            if (policy == "random") return (int)Math.Floor(rp.Next() * opts.Count);
            int best = 0;
            long bv = -1000000000L;
            for (int i = 0; i < opts.Count; i++)
            {
                var o = (Dictionary<string, object>)opts[i];
                var add = (Dictionary<string, object>)o["add"];
                long v = StoryJson.AsLong(o["die"]) + StoryJson.AsLong(add["adds"]) - StoryJson.AsLong(o["ch"]);
                if (v > bv) { bv = v; best = i; }
            }
            return best;
        }

        private static bool PolSecretOpt(string policy, Mulberry32 rp)
        {
            if (policy == "random") return rp.Next() < 0.5;
            return policy == "hider";
        }

        private static string PolSpend(string policy, Mulberry32 rp, string res, List<Dictionary<string, object>> opts)
        {
            if (res == "strong" || opts.Count == 0) return null;
            if (policy == "random")
            {
                // Match GDScript's: opts[int(floor(rp.next() * opts.size()))].k if rp.next() < 0.5 else null
                // IMPORTANT: In GDScript ternary `A if COND else B`, COND is evaluated FIRST!
                if (rp.Next() < 0.5)
                    return (string)opts[(int)Math.Floor(rp.Next() * opts.Count)]["k"];
                return null;
            }
            return (string)opts[0]["k"];
        }

        private static string Summary(NightElevenRules rules, Dictionary<string, object> st)
        {
            var people = (Dictionary<string, object>)rules.Data["people"];
            var bonds = (Dictionary<string, object>)st["bonds"];
            var b = new List<string>();
            foreach (var k in people.Keys)
                b.Add(StoryJson.AsLong(bonds[k]).ToString());

            var toldDict = (Dictionary<string, object>)st["told"];
            var told = new List<string>();
            foreach (var kv in toldDict)
                if (rules.Truthy(kv.Value)) told.Add(kv.Key);
            told.Sort(StringComparer.Ordinal);

            var fragsList = (List<object>)st["frags"];
            var fragsStrs = new string[fragsList.Count];
            for (int i = 0; i < fragsList.Count; i++) fragsStrs[i] = StoryJson.FormatValue(fragsList[i]);
            string frags = string.Join("+", fragsStrs);

            return string.Join(" ", new[]
            {
                StoryJson.AsLong(st["spirit"]).ToString(),
                StoryJson.AsLong(st["vow"]).ToString(),
                StoryJson.AsLong(st["momentum"]).ToString(),
                StoryJson.AsLong(st["tokens"]).ToString(),
                StoryJson.AsLong(st["bennies"]).ToString(),
                string.Join("/", b),
                told.Count > 0 ? string.Join("+", told) : "-",
                frags.Length > 0 ? frags : "-",
                ((List<object>)st["rolls"]).Count.ToString()
            });
        }

        private static int RunDays12To14(string nightJson, string daysJson)
        {
            var night = new NightElevenRules(nightJson);
            var arc = new Days12To14Rules(nightJson, daysJson);
            var samples = new Dictionary<string, Dictionary<string, object>>();

            for (int i = 0; i < 1000 && samples.Count < 5; i++)
            {
                var rng = new Mulberry32((long)i * 7919L + 17L);
                var st = night.NewState((Dictionary<string, object>)night.Data["default_dice"], new List<object>(), new Dictionary<string, object>());
                night.Start(st);
                for (int step = 0; step < 100; step++)
                {
                    var v = (Dictionary<string, object>)st["view"];
                    string kind = StoryJson.FormatValue(v["kind"]);
                    if (kind == "choices")
                    {
                        var ch = (List<object>)v["choices"];
                        night.Choose(st, (int)(rng.Next() * ch.Count));
                    }
                    else if (kind == "check")
                    {
                        var opts = (List<object>)((Dictionary<string, object>)v["check"])["options"];
                        night.Accept(st, night.Roll(st, (int)(rng.Next() * opts.Count), rng));
                    }
                    else if (kind == "progress")
                    {
                        night.AcceptProgress(st, night.ProgressRoll(st, rng));
                    }
                    else if (kind == "ending")
                    {
                        samples[(string)st["ending"]] = st;
                        break;
                    }
                }
            }

            if (samples.Count < 5 || night.Errors.Count > 0)
            {
                Console.Error.WriteLine("FAIL days_12_14: missing Night Eleven samples (" + samples.Count + ")");
                return 1;
            }

            var seen = new HashSet<string>();
            var endings = new Dictionary<string, int>();
            var outcomes = new HashSet<string>();
            bool juneRescued = false;
            bool juneAsleep = false;
            int bramQuiet = 0;

            string[] entries = { "aloud", "whatsaid", "asked", "turning" };
            for (int e = 0; e < entries.Length; e++)
            {
                string entry = entries[e];
                var prior = (Dictionary<string, object>)StoryJson.DeepCopy(samples[entry]);
                long origSpirit = StoryJson.AsLong(samples[entry]["spirit"]);
                long[] spiritChoices = { 1L, 5L, origSpirit, origSpirit };

                for (int route = 0; route < 1024; route++)
                {
                    prior["spirit"] = spiritChoices[route >> 8];
                    var state = arc.ContinueFrom(prior);
                    if (state.Count == 0)
                    {
                        Console.Error.WriteLine("FAIL days_12_14: bad handoff from " + entry);
                        return 1;
                    }
                    var rng = new Mulberry32((long)route * 7919L + 17L);
                    long bits = (long)route * 7919L + 17L;
                    int nights = 0;
                    bool watched = false;

                    for (int step = 0; step < 20; step++)
                    {
                        var view = (Dictionary<string, object>)state["view"];
                        string nodeId = (string)state["node"];
                        seen.Add(nodeId);
                        if (nodeId == "watch") watched = true;
                        if (view.ContainsKey("flip")) nights++;
                        string kind = StoryJson.FormatValue(view["kind"]);
                        if (kind == "ending")
                        {
                            string endId = (string)state["ending"];
                            if (!watched || nights != 2 || arc.Truthy(state["dreaming"]) || (endId == "broken_vote") != (StoryJson.AsLong(state["spirit"]) == 0L))
                            {
                                Console.Error.WriteLine("FAIL days_12_14: invalid vote on route " + route);
                                return 1;
                            }
                            if (entry == "asked")
                            {
                                var woke = (List<object>)state["woke"];
                                bool hasJune = false;
                                for (int w = 0; w < woke.Count; w++)
                                    if (StoryJson.FormatValue(woke[w]) == "June") { hasJune = true; break; }
                                if (hasJune) juneRescued = true;
                                else juneAsleep = true;
                            }
                            int cnt;
                            endings.TryGetValue(endId, out cnt);
                            endings[endId] = cnt + 1;
                            var flags = (Dictionary<string, object>)state["flags"];
                            object bqObj;
                            if (flags.TryGetValue("bram_quiet", out bqObj) && arc.Truthy(bqObj))
                            {
                                bramQuiet++;
                                var tr = (List<object>)state["transcript"];
                                string joined = arc.Join(tr, "\n");
                                if (!joined.Contains("tide times") || !joined.Contains("Low water at six"))
                                {
                                    Console.Error.WriteLine("FAIL days_12_14: Bram payoff missing on route " + route);
                                    return 1;
                                }
                            }
                            break;
                        }
                        if (kind == "check")
                        {
                            var roll = arc.Roll(state, (int)(bits % 2), rng);
                            arc.Accept(state, roll);
                            outcomes.Add((string)roll["final"]);
                        }
                        else if (kind == "choices")
                        {
                            var ch = (List<object>)view["choices"];
                            int count = ch.Count;
                            arc.Choose(state, (int)(bits % count));
                            if (count == 1) continue;
                            bits = bits / count;
                            continue;
                        }
                        else
                        {
                            Console.Error.WriteLine("FAIL days_12_14: blocked at " + nodeId);
                            return 1;
                        }
                        bits >>= 1;
                    }
                    if (state["ending"] == null || arc.Errors.Count > 0)
                    {
                        Console.Error.WriteLine("FAIL days_12_14: errors " + string.Join("; ", arc.Errors));
                        return 1;
                    }
                }
            }

            if (!juneRescued || !juneAsleep || bramQuiet == 0 || seen.Count != arc.Nodes.Count || endings.Count != 3 || outcomes.Count != 3)
            {
                Console.Error.WriteLine("FAIL days_12_14: coverage check failed");
                return 1;
            }
            Console.WriteLine("PASS Days 12-14 C# Replay: 4096/4096 continuation replays (endings=" + endings.Count + ", outcomes=" + outcomes.Count + ", bram_quiet=" + bramQuiet + ")");
            return 0;
        }

        private static string Sha256Hex(SHA256 sha, string input)
        {
            byte[] hash = sha.ComputeHash(Utf8NoBom.GetBytes(input));
            var sb = new StringBuilder(hash.Length * 2);
            for (int i = 0; i < hash.Length; i++)
                sb.Append(hash[i].ToString("x2"));
            return sb.ToString();
        }
    }
}
