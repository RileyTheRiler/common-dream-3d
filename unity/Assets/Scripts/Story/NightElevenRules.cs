using System;
using System.Collections.Generic;
using GameKit.Core;

namespace CommonDream.Story
{
    /// <summary>
    /// Night Eleven rules engine for Unity / .NET, extending GameKit.Core.StoryRunner.
    /// Exact behavioral parity port of godot/scripts/story/night_eleven_rules.gd
    /// (verified against all 27,000 recorded browser baseline runs).
    /// </summary>
    public class NightElevenRules : StoryRunner
    {
        public Dictionary<string, object> Rules = new Dictionary<string, object>();
        private bool _wasDreaming;

        public NightElevenRules(string storyJsonPath = null)
        {
            StoryName = "night_eleven";
            StateInputs = new List<string>
            {
                "spirit", "momentum", "tokens", "bennies", "vow", "tea", "hasTea", "hour",
                "caller", "follow", "dreaming", "visited", "dreamVisits", "woke", "lastLabel"
            };
            if (!string.IsNullOrEmpty(storyJsonPath))
                LoadNightElevenFile(storyJsonPath);
        }

        public bool LoadNightElevenFile(string path)
        {
            if (!LoadStory(path)) return false;
            Rules = (Dictionary<string, object>)Data["rules"];
            return true;
        }

        public bool LoadNightElevenText(string jsonText, string sourceLabel = "night_eleven.json")
        {
            if (!LoadStoryText(jsonText, sourceLabel)) return false;
            Rules = (Dictionary<string, object>)Data["rules"];
            return true;
        }

        // ---------- State ----------

        public Dictionary<string, object> NewState(
            Dictionary<string, object> dice,
            List<object> strengths,
            Dictionary<string, object> settings)
        {
            var statsList = (List<object>)Data["stats"];
            var mirror = (Dictionary<string, object>)Data["mirror"];
            var wake = new Dictionary<string, object>();
            var dream = new Dictionary<string, object>();
            for (int i = 0; i < statsList.Count; i++)
            {
                string k = (string)statsList[i];
                long w = StoryJson.AsLong(dice[k]);
                wake[k] = w;
                dream[k] = StoryJson.AsLong(mirror[w.ToString()]);
            }

            var people = (Dictionary<string, object>)Data["people"];
            var bonds = new Dictionary<string, object>();
            foreach (var kv in people)
            {
                var p = (Dictionary<string, object>)kv.Value;
                bonds[kv.Key] = StoryJson.AsLong(p["start"]);
            }

            var cfg = (Dictionary<string, object>)StoryJson.DeepCopy(Data["default_settings"]);
            if (settings != null)
            {
                foreach (var kv in settings)
                    cfg[kv.Key] = StoryJson.DeepCopy(kv.Value);
            }

            var s = new Dictionary<string, object>
            {
                { "wake", wake },
                { "dream", dream },
                { "dreaming", false },
                { "strengths", strengths != null ? StoryJson.DeepCopy(strengths) : new List<object>() },
                { "settings", cfg },
                { "bonds", bonds },
                { "lent", new Dictionary<string, object>() },
                { "with", new List<object>() },
                { "secrets", StoryJson.DeepCopy(Rules["start_secrets"]) },
                { "told", new Dictionary<string, object>() },
                { "paid", new Dictionary<string, object>() },
                { "revealed", false },
                { "watchUsed", false },
                { "frags", new List<object>() },
                { "flags", new Dictionary<string, object>() },
                { "visited", new List<object>() },
                { "dreamVisits", new List<object>() },
                { "woke", new List<object>() },
                { "caller", null },
                { "promises", new List<object>() },
                { "follow", null },
                {
                    "stats", new Dictionary<string, object>
                    {
                        { "secretChoices", 0L },
                        { "benniesEarned", 0L },
                        { "benniesSpent", 0L },
                        { "benniesLost", 0L },
                        { "tokensEarned", 0L },
                        { "tokensSpent", 0L },
                        { "burns", 0L },
                        { "lent", 0L }
                    }
                },
                { "node", null },
                { "ending", null },
                { "rolls", new List<object>() },
                { "transcript", new List<object>() },
                { "lastLabel", "" },
                { "view", null }
            };

            var paid = (Dictionary<string, object>)s["paid"];
            var secrets = (Dictionary<string, object>)Data["secrets"];
            foreach (var kv in secrets)
                paid[kv.Key] = 0L;

            var startVals = (Dictionary<string, object>)Rules["start"];
            foreach (var kv in startVals)
                s[kv.Key] = StoryJson.DeepCopy(kv.Value);

            return s;
        }

        public Dictionary<string, object> DiceNow()
        {
            return Truthy(State["dreaming"])
                ? (Dictionary<string, object>)State["dream"]
                : (Dictionary<string, object>)State["wake"];
        }

        public string Loudest()
        {
            var statsList = (List<object>)Data["stats"];
            var wake = (Dictionary<string, object>)State["wake"];
            for (int i = 0; i < statsList.Count; i++)
            {
                string k = (string)statsList[i];
                if (StoryJson.AsLong(wake[k]) == 20L) return k;
            }
            return "";
        }

        // ---------- Story expression helpers ----------

        public long Bond(object who)
        {
            if (who == null) return 0L;
            var bonds = (Dictionary<string, object>)State["bonds"];
            object val;
            return bonds.TryGetValue(StoryJson.FormatValue(who), out val) ? StoryJson.AsLong(val) : 0L;
        }

        public bool Held(string k)
        {
            var secrets = (Dictionary<string, object>)State["secrets"];
            object val;
            return secrets.TryGetValue(k, out val) && val is bool && (bool)val;
        }

        public bool Told(string k)
        {
            var told = (Dictionary<string, object>)State["told"];
            object val;
            return told.TryGetValue(k, out val) && val is bool && (bool)val;
        }

        public bool Frag(string id)
        {
            var frags = (List<object>)State["frags"];
            for (int i = 0; i < frags.Count; i++)
                if (StoryJson.FormatValue(frags[i]) == id) return true;
            return false;
        }

        public string DifficultyName(long idx)
        {
            var order = (List<object>)Data["difficulty_order"];
            return (string)order[(int)idx];
        }

        public long HeldCount()
        {
            long n = 0;
            var secrets = (Dictionary<string, object>)State["secrets"];
            foreach (var kv in secrets)
                if (Truthy(kv.Value)) n++;
            return n;
        }

        protected override bool TryCallCustomMethod(string name, object[] args, out object result, out string error)
        {
            error = null;
            result = null;
            switch (name)
            {
                case "bond": result = Bond(args.Length > 0 ? args[0] : null); return true;
                case "held": result = Held(StoryJson.FormatValue(args[0])); return true;
                case "told": result = Told(StoryJson.FormatValue(args[0])); return true;
                case "frag": result = Frag(StoryJson.FormatValue(args[0])); return true;
                case "difficulty_name": result = DifficultyName(StoryJson.AsLong(args[0])); return true;
                case "held_count": result = HeldCount(); return true;
                case "loudest": result = Loudest(); return true;
                case "dice_now": result = DiceNow(); return true;
            }
            return false;
        }

        // ---------- Effects ----------

        protected override bool OnEffect(List<object> op, object it)
        {
            string kind = StoryJson.FormatValue(op[0]);
            switch (kind)
            {
                case "spirit": FxSpirit(StoryJson.AsLong(Arg(op, 1, it))); return true;
                case "bond": FxBond(StoryJson.FormatValue(Arg(op, 1, it)), StoryJson.AsLong(Arg(op, 2, it))); return true;
                case "mom": FxMom(StoryJson.AsLong(Arg(op, 1, it))); return true;
                case "mark": FxMark(op.Count > 1 ? StoryJson.AsLong(Arg(op, 1, it)) : 1L); return true;
                case "frag": FxFrag(StoryJson.FormatValue(Arg(op, 1, it))); return true;
                case "token": FxToken(); return true;
                case "take": ((Dictionary<string, object>)State["secrets"])[StoryJson.FormatValue(Arg(op, 1, it))] = true; return true;
                case "tell": FxTell(StoryJson.FormatValue(Arg(op, 1, it))); return true;
                case "promise": Promise(StoryJson.FormatValue(Arg(op, 1, it)), StoryJson.FormatValue(Arg(op, 2, it))); return true;
                case "settle": Settle(StoryJson.FormatValue(Arg(op, 1, it)), Truthy(Arg(op, 2, it))); return true;
                default: return false;
            }
        }

        public void FxSpirit(long n)
        {
            long lo = Truthy(State["dreaming"])
                ? StoryJson.AsLong(Rules["spirit_floor_dreaming"])
                : StoryJson.AsLong(Rules["spirit_floor_awake"]);
            long hi = StoryJson.AsLong(Rules["spirit_max"]);
            State["spirit"] = Math.Max(lo, Math.Min(hi, StoryJson.AsLong(State["spirit"]) + n));
        }

        public void FxBond(string who, long n)
        {
            var bonds = (Dictionary<string, object>)State["bonds"];
            long lo = StoryJson.AsLong(Rules["bond_min"]);
            long hi = StoryJson.AsLong(Rules["bond_max"]);
            bonds[who] = Math.Max(lo, Math.Min(hi, StoryJson.AsLong(bonds[who]) + n));
        }

        public void FxMom(long n)
        {
            long lo = StoryJson.AsLong(Rules["momentum_min"]);
            long hi = StoryJson.AsLong(Rules["momentum_max"]);
            State["momentum"] = Math.Max(lo, Math.Min(hi, StoryJson.AsLong(State["momentum"]) + n));
        }

        public void FxMark(long n)
        {
            long maxVow = StoryJson.AsLong(Rules["vow_max"]);
            long perMark = StoryJson.AsLong(Rules["vow_boxes_per_mark"]);
            State["vow"] = Math.Min(maxVow, StoryJson.AsLong(State["vow"]) + perMark * (n != 0 ? n : 1L));
        }

        public void FxFrag(string id)
        {
            if (Frag(id)) return;
            ((List<object>)State["frags"]).Add(id);
            FxMark(1L);
        }

        public void FxToken()
        {
            var settings = (Dictionary<string, object>)State["settings"];
            long cap = StoryJson.AsLong(settings["cap"]);
            long cur = StoryJson.AsLong(State["tokens"]);
            if (cur < cap)
            {
                State["tokens"] = cur + 1L;
                var stats = (Dictionary<string, object>)State["stats"];
                stats["tokensEarned"] = StoryJson.AsLong(stats["tokensEarned"]) + 1L;
            }
        }

        public void FxKeep(string key)
        {
            var stats = (Dictionary<string, object>)State["stats"];
            stats["secretChoices"] = StoryJson.AsLong(stats["secretChoices"]) + 1L;
            var secrets = (Dictionary<string, object>)State["secrets"];
            long bennies = StoryJson.AsLong(State["bennies"]);
            long benniesMax = StoryJson.AsLong(Rules["bennies_max"]);
            if (Truthy(secrets[key]) && bennies < benniesMax)
            {
                State["bennies"] = bennies + 1L;
                var paid = (Dictionary<string, object>)State["paid"];
                paid[key] = StoryJson.AsLong(paid[key]) + 1L;
                stats["benniesEarned"] = StoryJson.AsLong(stats["benniesEarned"]) + 1L;
            }
        }

        public void FxTell(string key)
        {
            var secrets = (Dictionary<string, object>)State["secrets"];
            if (!Truthy(secrets[key])) return;
            secrets[key] = false;
            ((Dictionary<string, object>)State["told"])[key] = true;
            var paid = (Dictionary<string, object>)State["paid"];
            long bennies = StoryJson.AsLong(State["bennies"]);
            long lose = Math.Min(bennies, StoryJson.AsLong(paid[key]));
            State["bennies"] = bennies - lose;
            var stats = (Dictionary<string, object>)State["stats"];
            stats["benniesLost"] = StoryJson.AsLong(stats["benniesLost"]) + lose;
            paid[key] = 0L;
        }

        public void Promise(string to, string what)
        {
            var list = (List<object>)State["promises"];
            for (int i = 0; i < list.Count; i++)
            {
                var p = (Dictionary<string, object>)list[i];
                if (StoryJson.FormatValue(p["to"]) == to && StoryJson.FormatValue(p["what"]) == what)
                    return;
            }
            list.Add(new Dictionary<string, object> { { "to", to }, { "what", what }, { "kept", null } });
        }

        public void Settle(string to, bool kept)
        {
            var list = (List<object>)State["promises"];
            for (int i = 0; i < list.Count; i++)
            {
                var p = (Dictionary<string, object>)list[i];
                if (StoryJson.FormatValue(p["to"]) == to && p["kept"] == null)
                    p["kept"] = kept;
            }
        }

        // ---------- Flow ----------

        public Dictionary<string, object> Start(Dictionary<string, object> s)
        {
            State = s;
            return Enter(StoryJson.FormatValue(Rules["start_node"]));
        }

        protected override string OnRedirect(string id)
        {
            var col = (Dictionary<string, object>)Rules["collapse"];
            var n = (Dictionary<string, object>)Nodes[id];
            object endObj;
            bool isEnding = n.TryGetValue("ending", out endObj) && Truthy(endObj);
            if (!isEnding && StoryJson.AsLong(State["spirit"]) <= StoryJson.AsLong(col["at_or_below"]))
            {
                var exempt = (List<object>)col["exempt"];
                bool isExempt = false;
                for (int i = 0; i < exempt.Count; i++)
                    if (StoryJson.FormatValue(exempt[i]) == id) { isExempt = true; break; }
                if (!isExempt)
                    return Truthy(State["dreaming"]) ? (string)col["dreaming"] : (string)col["awake"];
            }
            return "";
        }

        protected override void OnEntering(Dictionary<string, object> n)
        {
            _wasDreaming = Truthy(State["dreaming"]);
        }

        protected override void OnViewOpen(Dictionary<string, object> n, Dictionary<string, object> v)
        {
            v["voices"] = new List<object>();
            v["quiet"] = null;
            v["dreaming"] = State["dreaming"];
            object flipObj;
            if (n.TryGetValue("flip", out flipObj) && Truthy(flipObj) && !_wasDreaming)
            {
                var statsList = (List<object>)Data["stats"];
                var wake = (Dictionary<string, object>)State["wake"];
                var dream = (Dictionary<string, object>)State["dream"];
                var flips = new List<object>(statsList.Count);
                for (int i = 0; i < statsList.Count; i++)
                {
                    string k = (string)statsList[i];
                    flips.Add(new Dictionary<string, object>
                    {
                        { "stat", k },
                        { "from", wake[k] },
                        { "to", dream[k] }
                    });
                }
                v["flip"] = flips;
            }
        }

        protected override void OnViewBody(Dictionary<string, object> n, Dictionary<string, object> v)
        {
            object flipObj;
            if (v.TryGetValue("flip", out flipObj))
            {
                var flips = (List<object>)flipObj;
                var parts = new string[flips.Count];
                for (int i = 0; i < flips.Count; i++)
                {
                    var f = (Dictionary<string, object>)flips[i];
                    parts[i] = StoryJson.FormatValue(f["stat"]) + " d" + StoryJson.AsLong(f["from"]) + ">d" + StoryJson.AsLong(f["to"]);
                }
                LogLine("[DREAM ARRANGEMENT: " + string.Join(", ", parts) + "]");
            }

            var d = DiceNow();
            var voicesOut = (List<object>)v["voices"];
            object voicesSpecObj;
            if (n.TryGetValue("voices", out voicesSpecObj))
            {
                var voicesSpec = (List<object>)voicesSpecObj;
                for (int i = 0; i < voicesSpec.Count; i++)
                {
                    var x = (Dictionary<string, object>)voicesSpec[i];
                    object secObj;
                    if (x.TryGetValue("secret", out secObj))
                    {
                        string secKey = StoryJson.FormatValue(secObj);
                        if (!Held(secKey)) continue;
                        var sv = SecretVoice(secKey);
                        voicesOut.Add(new Dictionary<string, object>
                        {
                            { "stat", sv["stat"] },
                            { "label", sv["label"] },
                            { "die", sv["die"] },
                            { "secret", true },
                            { "disguised", sv["disguised"] },
                            { "t", x["t"] }
                        });
                    }
                    else
                    {
                        string stat = (string)x["stat"];
                        long dieVal = StoryJson.AsLong(d[stat]);
                        if (dieVal >= StoryJson.AsLong(x["min"]))
                        {
                            voicesOut.Add(new Dictionary<string, object>
                            {
                                { "stat", stat },
                                { "label", stat.ToUpperInvariant() },
                                { "die", dieVal },
                                { "t", x["t"] }
                            });
                        }
                    }
                }
            }

            string q = "";
            var statsList = (List<object>)Data["stats"];
            for (int i = 0; i < statsList.Count; i++)
            {
                string k = (string)statsList[i];
                if (StoryJson.AsLong(d[k]) == 4L) { q = k; break; }
            }
            object quietObj;
            if (q != "" && n.TryGetValue("quiet", out quietObj))
            {
                var quietDict = quietObj as Dictionary<string, object>;
                if (quietDict != null && quietDict.ContainsKey(q))
                {
                    v["quiet"] = new Dictionary<string, object>
                    {
                        { "stat", q },
                        { "label", q.ToUpperInvariant() },
                        { "die", 4L },
                        { "t", quietDict[q] }
                    };
                }
            }

            for (int i = 0; i < voicesOut.Count; i++)
            {
                var x = (Dictionary<string, object>)voicesOut[i];
                object dieObj = x["die"];
                string diePart = Truthy(dieObj) ? (" (d" + StoryJson.AsLong(dieObj) + ")") : "";
                LogLine(StoryJson.FormatValue(x["label"]) + diePart + ": " + StoryJson.FormatValue(x["t"]));
            }
            var qView = v["quiet"] as Dictionary<string, object>;
            if (qView != null)
                LogLine(StoryJson.FormatValue(qView["label"]) + " (d4, quiet): " + StoryJson.FormatValue(qView["t"]));

            if (Truthy(State["dreaming"]) && !_wasDreaming)
            {
                var note = Paras(new List<object> { Rules["dream_entry_note"] });
                for (int i = 0; i < note.Count; i++)
                    LogLine(StoryJson.FormatValue(note[i]));
            }
            object argueObj;
            if (n.TryGetValue("argue", out argueObj))
                v["argue"] = argueObj;
        }

        protected override Dictionary<string, object> OnChoiceView(Dictionary<string, object> c)
        {
            var item = (Dictionary<string, object>)c["item"];
            object secObj = null;
            bool hasSec = item.TryGetValue("secret", out secObj);
            return new Dictionary<string, object>
            {
                { "t", c["t"] },
                { "secret", hasSec ? secObj : null },
                { "held", hasSec && secObj != null ? Held(StoryJson.FormatValue(secObj)) : false }
            };
        }

        protected override void OnViewKind(Dictionary<string, object> n, Dictionary<string, object> v)
        {
            object checkObj;
            if (n.TryGetValue("check", out checkObj))
            {
                var c = (Dictionary<string, object>)checkObj;
                v["kind"] = "check";
                var builtOpts = BuildOptions(c);
                var opts = new List<object>(builtOpts.Count);
                var diffMap = (Dictionary<string, object>)Data["difficulty"];
                for (int i = 0; i < builtOpts.Count; i++)
                {
                    var o = builtOpts[i];
                    string diff = StoryJson.FormatValue(Value(o["diff"]));
                    object whoObj = null;
                    o.TryGetValue("who", out whoObj);
                    object handsObj, sleeperObj;
                    opts.Add(new Dictionary<string, object>
                    {
                        { "stat", o["stat"] },
                        { "who", whoObj },
                        { "label", Render((string)o["label"]) },
                        { "diff", diff },
                        { "die", DieFor(o) },
                        { "ch", StoryJson.AsLong(diffMap[diff]) },
                        { "add", AddsFor(o) },
                        { "hands", o.TryGetValue("hands", out handsObj) && Truthy(handsObj) },
                        { "sleeper", o.TryGetValue("sleeper", out sleeperObj) && Truthy(sleeperObj) }
                    });
                }
                object so = null;
                object soObj;
                if (c.TryGetValue("secret_opt", out soObj))
                {
                    var soDict = (Dictionary<string, object>)soObj;
                    string secKey = StoryJson.FormatValue(soDict["secret"]);
                    if (Held(secKey))
                    {
                        so = new Dictionary<string, object>
                        {
                            { "t", Render((string)soDict["t"]) },
                            { "secret", secKey }
                        };
                    }
                }
                object closedObj;
                v["check"] = new Dictionary<string, object>
                {
                    { "name", c["name"] },
                    { "closed", c.TryGetValue("closed", out closedObj) && Truthy(closedObj) },
                    { "options", opts },
                    { "secretOpt", so }
                };
                return;
            }
            object progObj;
            if (n.TryGetValue("progress", out progObj))
            {
                var p = (Dictionary<string, object>)progObj;
                v["kind"] = "progress";
                v["progress"] = new Dictionary<string, object>
                {
                    { "name", p["name"] },
                    { "boxes", State["vow"] }
                };
            }
        }

        public Dictionary<string, object> SecretVoice(string key)
        {
            var secDef = (Dictionary<string, object>)((Dictionary<string, object>)Data["secrets"])[key];
            if (Truthy(State["revealed"]) || Truthy(State["dreaming"]))
            {
                return new Dictionary<string, object>
                {
                    { "stat", "Secret" },
                    { "label", ((string)secDef["name"]).ToUpperInvariant() },
                    { "die", null },
                    { "disguised", false }
                };
            }
            string how = (string)secDef["disguise"];
            string k = how == "loudest" ? Loudest() : how;
            var wake = (Dictionary<string, object>)State["wake"];
            return new Dictionary<string, object>
            {
                { "stat", k },
                { "label", k.ToUpperInvariant() },
                { "die", wake[k] },
                { "disguised", true }
            };
        }

        private void ApplyFx(object fx, object it, List<object> reply)
        {
            var before = new List<object>((List<object>)State["frags"]);
            var secBefore = new Dictionary<string, object>((Dictionary<string, object>)State["secrets"]);
            RunFx(fx, it);
            if (reply != null)
            {
                for (int i = 0; i < reply.Count; i++)
                    LogLine(StoryJson.FormatValue(reply[i]));
            }
            var fragsAfter = (List<object>)State["frags"];
            var fragsData = (Dictionary<string, object>)Data["frags"];
            for (int i = 0; i < fragsAfter.Count; i++)
            {
                string f = StoryJson.FormatValue(fragsAfter[i]);
                bool had = false;
                for (int j = 0; j < before.Count; j++)
                    if (StoryJson.FormatValue(before[j]) == f) { had = true; break; }
                if (!had)
                {
                    var fd = (Dictionary<string, object>)fragsData[f];
                    LogLine("[Memory: " + fd["title"] + "] " + fd["t"]);
                }
            }
            var secAfter = (Dictionary<string, object>)State["secrets"];
            var secData = (Dictionary<string, object>)Data["secrets"];
            foreach (var kv in secBefore)
            {
                if (Truthy(kv.Value) && !Truthy(secAfter[kv.Key]))
                {
                    var sd = (Dictionary<string, object>)secData[kv.Key];
                    LogLine("[SECRET TOLD: " + sd["name"] + ". Outgrown; its Bennies are gone and it no longer pulls.]");
                }
            }
            foreach (var kv in secBefore)
            {
                if (!Truthy(kv.Value) && Truthy(secAfter[kv.Key]))
                {
                    var sd = (Dictionary<string, object>)secData[kv.Key];
                    LogLine("[SECRET TAKEN ON: " + sd["name"] + ". Keeping it pays Bennies. It pulls in the dream.]");
                }
            }
        }

        public override Dictionary<string, object> Choose(Dictionary<string, object> s, int i)
        {
            State = s;
            var c = BuildChoices((Dictionary<string, object>)Nodes[(string)State["node"]])[i];
            var item = (Dictionary<string, object>)c["item"];
            object secObj = null;
            item.TryGetValue("secret", out secObj);
            var secData = (Dictionary<string, object>)Data["secrets"];
            string suffix = secObj != null ? (" [" + ((Dictionary<string, object>)secData[StoryJson.FormatValue(secObj)])["name"] + "]") : "";
            LogLine("> " + StoryJson.FormatValue(c["t"]) + suffix);
            if (secObj != null && Held(StoryJson.FormatValue(secObj)))
                FxKeep(StoryJson.FormatValue(secObj));
            object fxObj = null;
            item.TryGetValue("fx", out fxObj);
            ApplyFx(fxObj, c["it"], new List<object>());
            object replyObj;
            if (item.TryGetValue("reply", out replyObj))
            {
                var rep = Paras(replyObj, c["it"]);
                for (int r = 0; r < rep.Count; r++)
                    LogLine(StoryJson.FormatValue(rep[r]));
            }
            return Enter(StoryJson.FormatValue(Value(item["next"], c["it"])));
        }

        public Dictionary<string, object> ChooseSecret(Dictionary<string, object> s)
        {
            State = s;
            var c = (Dictionary<string, object>)((Dictionary<string, object>)Nodes[(string)State["node"]])["check"];
            var f = (Dictionary<string, object>)c["secret_opt"];
            string secKey = StoryJson.FormatValue(f["secret"]);
            var secDef = (Dictionary<string, object>)((Dictionary<string, object>)Data["secrets"])[secKey];
            LogLine("> " + Render((string)f["t"]) + " [" + secDef["name"] + "]");
            FxKeep(secKey);
            object fxObj = null, repObj = null;
            f.TryGetValue("fx", out fxObj);
            f.TryGetValue("reply", out repObj);
            ApplyFx(fxObj, null, Paras(repObj));
            State["follow"] = null;
            ((List<object>)State["rolls"]).Add(new Dictionary<string, object>
            {
                { "check", c["name"] },
                { "stat", secDef["name"] },
                { "die", null },
                { "skipped", true }
            });
            return Enter(StoryJson.FormatValue(Value(c["next"])));
        }

        // ---------- Dice ----------

        public List<Dictionary<string, object>> BuildOptions(Dictionary<string, object> c)
        {
            var raw = (List<object>)c["options"];
            var outList = new List<Dictionary<string, object>>();
            for (int i = 0; i < raw.Count; i++)
            {
                var o = (Dictionary<string, object>)raw[i];
                if (!o.ContainsKey("if") || Truthy(Ev(StoryJson.FormatValue(o["if"]))))
                    outList.Add(o);
            }
            return outList;
        }

        public long DieFor(Dictionary<string, object> o)
        {
            object whoObj;
            if (o.TryGetValue("who", out whoObj) && whoObj != null)
            {
                var people = (Dictionary<string, object>)Data["people"];
                var lend = (Dictionary<string, object>)((Dictionary<string, object>)people[StoryJson.FormatValue(whoObj)])["lend"];
                return StoryJson.AsLong(lend["die"]);
            }
            return StoryJson.AsLong(DiceNow()[(string)o["stat"]]);
        }

        public Dictionary<string, object> AddsFor(Dictionary<string, object> o)
        {
            long a = 0;
            var why = new List<object>();
            bool own = !o.ContainsKey("who") || o["who"] == null;
            string stat = (string)o["stat"];
            if (State["follow"] != null && StoryJson.FormatValue(State["follow"]) == stat && own)
            {
                a += StoryJson.AsLong(Rules["follow_bonus"]);
                why.Add("you listened to " + stat + " +1");
            }
            var strengths = (List<object>)State["strengths"];
            var sData = (Dictionary<string, object>)Data["strengths"];
            var we = (Dictionary<string, object>)sData["Weather Eye"];
            if (ListHasString(strengths, "Weather Eye") && stat == (string)we["stat"] && !Truthy(State["dreaming"]) && own)
            {
                a += StoryJson.AsLong(we["add"]);
                why.Add("Weather Eye +1");
            }
            object handsObj;
            if (ListHasString(strengths, "Steady Hands") && o.TryGetValue("hands", out handsObj) && Truthy(handsObj) && own)
            {
                a += StoryJson.AsLong(((Dictionary<string, object>)sData["Steady Hands"])["add"]);
                why.Add("Steady Hands +2");
            }
            object extraObj;
            if (o.TryGetValue("extra", out extraObj))
            {
                var extra = (Dictionary<string, object>)extraObj;
                if (Truthy(Ev(StoryJson.FormatValue(extra["if"]))))
                {
                    a += StoryJson.AsLong(extra["n"]);
                    why.Add(Render((string)extra["why"]));
                }
            }
            return new Dictionary<string, object>
            {
                { "adds", Math.Min(a, StoryJson.AsLong(Rules["adds_max"])) },
                { "why", why }
            };
        }

        public Dictionary<string, object> RollDie(long n, Mulberry32 rng, string explode)
        {
            long total = 0;
            long k = 0;
            var faces = new List<object>();
            var blows = (Dictionary<string, object>)Rules["explode_max_blows"];
            long maxBlow = explode == "chain" ? StoryJson.AsLong(blows["chain"]) : StoryJson.AsLong(blows["other"]);
            while (true)
            {
                long v = 1L + (long)Math.Floor(rng.Next() * n);
                faces.Add(v);
                total += v;
                if (v == n && k < maxBlow)
                {
                    k++;
                    continue;
                }
                break;
            }
            return new Dictionary<string, object> { { "total", total }, { "faces", faces } };
        }

        public static bool Beats(long a, long c, string ties) { return ties == "player" ? a >= c : a > c; }

        public static string Judge(long sc, long c1, long c2, string ties)
        {
            int n = (Beats(sc, c1, ties) ? 1 : 0) + (Beats(sc, c2, ties) ? 1 : 0);
            return n == 2 ? "strong" : (n == 1 ? "weak" : "miss");
        }

        public static long Score(Dictionary<string, object> r)
        {
            long core = r["burned"] != null
                ? StoryJson.AsLong(r["burned"])
                : StoryJson.AsLong(r["base"]) + StoryJson.AsLong(r["adds"]);
            return core + StoryJson.AsLong(r["bonus"]);
        }

        public static string Result(Dictionary<string, object> s, Dictionary<string, object> r)
        {
            var settings = (Dictionary<string, object>)s["settings"];
            return Judge(Score(r), StoryJson.AsLong(r["c1"]), StoryJson.AsLong(r["c2"]), (string)settings["ties"]);
        }

        public Dictionary<string, object> Roll(Dictionary<string, object> s, int oi, Mulberry32 rng)
        {
            State = s;
            var c = (Dictionary<string, object>)((Dictionary<string, object>)Nodes[(string)State["node"]])["check"];
            var o = BuildOptions(c)[oi];
            var a = AddsFor(o);
            long die = DieFor(o);
            var settings = (Dictionary<string, object>)State["settings"];
            var d = RollDie(die, rng, (string)settings["explode"]);
            string diff = StoryJson.FormatValue(Value(o["diff"]));
            long ch = StoryJson.AsLong(((Dictionary<string, object>)Data["difficulty"])[diff]);
            long c1 = 1L + (long)Math.Floor(rng.Next() * ch);
            long c2 = 1L + (long)Math.Floor(rng.Next() * ch);
            object whoObj = null, sleeperObj = null, closedObj = null;
            o.TryGetValue("who", out whoObj);
            o.TryGetValue("sleeper", out sleeperObj);
            c.TryGetValue("closed", out closedObj);
            string label = Render((string)o["label"]);

            var r = new Dictionary<string, object>
            {
                { "stat", o["stat"] },
                { "who", whoObj },
                { "label", label },
                { "diff", diff },
                { "die", die },
                { "faces", d["faces"] },
                { "base", d["total"] },
                { "adds", a["adds"] },
                { "why", a["why"] },
                { "ch", ch },
                { "c1", c1 },
                { "c2", c2 },
                { "bonus", 0L },
                { "burned", null },
                { "spends", new List<object>() },
                { "sleeper", Truthy(sleeperObj) },
                { "closed", Truthy(closedObj) },
                { "oi", (long)oi }
            };
            State["lastLabel"] = label;
            if (whoObj != null)
            {
                var stats = (Dictionary<string, object>)State["stats"];
                stats["lent"] = StoryJson.AsLong(stats["lent"]) + 1L;
            }
            r["initial"] = Result(State, r);
            return r;
        }

        public List<Dictionary<string, object>> SpendOptions(Dictionary<string, object> s, Dictionary<string, object> r)
        {
            State = s;
            var o = new List<Dictionary<string, object>>();
            long tokens = StoryJson.AsLong(State["tokens"]);
            if (tokens > 0)
                o.Add(new Dictionary<string, object> { { "k", "token" }, { "t", "Spend an Adversity Token (+1)" }, { "n", tokens } });

            var withList = (List<object>)State["with"];
            var people = (Dictionary<string, object>)Data["people"];
            var bonds = (Dictionary<string, object>)State["bonds"];
            var lent = (Dictionary<string, object>)State["lent"];
            long minBond = StoryJson.AsLong(Rules["lend_min_bond"]);
            for (int i = 0; i < withList.Count; i++)
            {
                string w = StoryJson.FormatValue(withList[i]);
                object lentObj;
                if (people.ContainsKey(w) && StoryJson.AsLong(bonds[w]) >= minBond && !(lent.TryGetValue(w, out lentObj) && Truthy(lentObj)))
                    o.Add(new Dictionary<string, object> { { "k", "lend:" + w }, { "t", "Take " + w + "'s token (+1, bond " + bonds[w] + ")" } });
            }

            if (ListHasString((List<object>)State["strengths"], "Night Watch") && !Truthy(State["watchUsed"]))
                o.Add(new Dictionary<string, object> { { "k", "watch" }, { "t", "Night Watch (+2, once per night)" } });

            long mom = StoryJson.AsLong(State["momentum"]);
            if (r["burned"] == null && mom > StoryJson.AsLong(r["base"]) + StoryJson.AsLong(r["adds"]) + StoryJson.AsLong(r["bonus"]))
                o.Add(new Dictionary<string, object> { { "k", "burn" }, { "t", "Burn momentum (score becomes " + mom + ")" } });

            long bennies = StoryJson.AsLong(State["bennies"]);
            if (bennies > 0)
            {
                o.Add(new Dictionary<string, object> { { "k", "bennyDie" }, { "t", "Benny: reroll the d" + r["die"] + ", keep the better" }, { "n", bennies } });
                o.Add(new Dictionary<string, object> { { "k", "bennyCh" }, { "t", "Benny: reroll the higher challenge die, keep the lower" }, { "n", bennies } });
            }
            return o;
        }

        public string Spend(Dictionary<string, object> s, Dictionary<string, object> r, string k, Mulberry32 rng)
        {
            State = s;
            var spends = (List<object>)r["spends"];
            var stats = (Dictionary<string, object>)State["stats"];
            if (k == "token" && StoryJson.AsLong(State["tokens"]) > 0)
            {
                State["tokens"] = StoryJson.AsLong(State["tokens"]) - 1L;
                stats["tokensSpent"] = StoryJson.AsLong(stats["tokensSpent"]) + 1L;
                r["bonus"] = StoryJson.AsLong(r["bonus"]) + 1L;
                spends.Add("token +1");
            }
            else if (k.StartsWith("lend:", StringComparison.Ordinal))
            {
                string w = k.Substring(5);
                var lent = (Dictionary<string, object>)State["lent"];
                var bonds = (Dictionary<string, object>)State["bonds"];
                object lentObj;
                if (!(lent.TryGetValue(w, out lentObj) && Truthy(lentObj)) && StoryJson.AsLong(bonds[w]) >= StoryJson.AsLong(Rules["lend_min_bond"]))
                {
                    lent[w] = true;
                    r["bonus"] = StoryJson.AsLong(r["bonus"]) + 1L;
                    spends.Add(w + "'s token +1");
                }
            }
            else if (k == "watch" && !Truthy(State["watchUsed"]))
            {
                State["watchUsed"] = true;
                var nw = (Dictionary<string, object>)((Dictionary<string, object>)Data["strengths"])["Night Watch"];
                r["bonus"] = StoryJson.AsLong(r["bonus"]) + StoryJson.AsLong(nw["bonus"]);
                spends.Add("Night Watch +2");
            }
            else if (k == "burn" && r["burned"] == null)
            {
                long mom = StoryJson.AsLong(State["momentum"]);
                r["burned"] = mom;
                spends.Add("burned momentum " + mom);
                State["momentum"] = StoryJson.AsLong(Rules["burn_resets_momentum_to"]);
                stats["burns"] = StoryJson.AsLong(stats["burns"]) + 1L;
            }
            else if (k == "bennyDie" && StoryJson.AsLong(State["bennies"]) > 0)
            {
                State["bennies"] = StoryJson.AsLong(State["bennies"]) - 1L;
                stats["benniesSpent"] = StoryJson.AsLong(stats["benniesSpent"]) + 1L;
                var settings = (Dictionary<string, object>)State["settings"];
                var d = RollDie(StoryJson.AsLong(r["die"]), rng, (string)settings["explode"]);
                string faces = Join((List<object>)d["faces"], "+");
                long total = StoryJson.AsLong(d["total"]);
                long oldBase = StoryJson.AsLong(r["base"]);
                spends.Add("Benny reroll: " + faces + (total > oldBase ? " (kept)" : (" (kept old " + oldBase + ")")));
                if (total > oldBase)
                {
                    r["base"] = total;
                    r["faces"] = d["faces"];
                }
            }
            else if (k == "bennyCh" && StoryJson.AsLong(State["bennies"]) > 0)
            {
                State["bennies"] = StoryJson.AsLong(State["bennies"]) - 1L;
                stats["benniesSpent"] = StoryJson.AsLong(stats["benniesSpent"]) + 1L;
                long v = 1L + (long)Math.Floor(rng.Next() * StoryJson.AsLong(r["ch"]));
                string hi = StoryJson.AsLong(r["c1"]) >= StoryJson.AsLong(r["c2"]) ? "c1" : "c2";
                long old = StoryJson.AsLong(r[hi]);
                spends.Add("Benny reroll challenge " + old + " to " + v + (v < old ? " (kept)" : (" (kept " + old + ")")));
                if (v < old) r[hi] = v;
            }
            return Result(State, r);
        }

        public Dictionary<string, object> Accept(Dictionary<string, object> s, Dictionary<string, object> r)
        {
            State = s;
            var c = (Dictionary<string, object>)((Dictionary<string, object>)Nodes[(string)State["node"]])["check"];
            string res = Result(State, r);
            string note = null;
            var sv = (Dictionary<string, object>)((Dictionary<string, object>)Data["strengths"])["Soft Voice"];
            if (res == "miss" && (string)r["stat"] == (string)sv["stat"] && Truthy(r["sleeper"]) && r["who"] == null &&
                ListHasString((List<object>)State["strengths"], "Soft Voice"))
            {
                res = "weak";
                note = "Soft Voice turns the miss into a weak hit.";
            }
            r["final"] = res;

            bool vowStat = ListHasString((List<object>)c["vow"], (string)r["stat"]) && r["who"] == null;
            var gain = new List<object>();
            var g = (Dictionary<string, object>)Rules["gain"];
            if (res == "strong")
            {
                if (vowStat)
                {
                    FxMark(StoryJson.AsLong(g["strong_vow_marks"]));
                    gain.Add("vow +1 mark");
                }
                else
                {
                    FxMom(StoryJson.AsLong(g["strong_momentum"]));
                    gain.Add("momentum +2");
                }
            }
            else if (res == "weak")
            {
                FxMom(StoryJson.AsLong(g["weak_momentum"]));
                gain.Add("momentum +1");
            }
            else
            {
                long before = StoryJson.AsLong(State["tokens"]);
                FxToken();
                gain.Add(StoryJson.AsLong(State["tokens"]) > before ? "Adversity Token +1" : "Adversity Token (at cap)");
            }

            var results = (Dictionary<string, object>)c["results"];
            object rsObj = null;
            results.TryGetValue(r["who"] != null ? "any" : (string)r["stat"], out rsObj);
            if (rsObj == null) results.TryGetValue((string)r["stat"], out rsObj);
            if (rsObj == null) results.TryGetValue("any", out rsObj);
            var ro = (Dictionary<string, object>)((Dictionary<string, object>)rsObj)[res];

            string who = r["who"] != null ? (StoryJson.FormatValue(r["who"]) + "'s ") : "";
            string faces = Join((List<object>)r["faces"], "+");
            long adds = StoryJson.AsLong(r["adds"]);
            var spends = (List<object>)r["spends"];
            var resWords = (Dictionary<string, object>)Data["result_words"];
            LogLine("[CHECK " + c["name"] + " | " + who + r["stat"] + " d" + r["die"] + " rolled " + faces
                + (adds != 0 ? (" +" + adds) : "") + " vs " + r["diff"] + " " + r["c1"] + " & " + r["c2"]
                + (spends.Count > 0 ? (" | spent: " + Join(spends, ", ")) : "")
                + " | score " + Score(r) + " = " + ((string)resWords[res]).ToUpperInvariant() + " | " + Join(gain, ", ") + "]");

            object tObj = null, fxObj = null;
            ro.TryGetValue("t", out tObj);
            ro.TryGetValue("fx", out fxObj);
            ApplyFx(fxObj, null, Paras(tObj));
            State["follow"] = null;

            ((List<object>)State["rolls"]).Add(new Dictionary<string, object>
            {
                { "check", c["name"] },
                { "stat", r["stat"] },
                { "who", r["who"] },
                { "die", r["die"] },
                { "faces", r["faces"] },
                { "adds", r["adds"] },
                { "diff", r["diff"] },
                { "c1", r["c1"] },
                { "c2", r["c2"] },
                { "initial", r["initial"] },
                { "final", res },
                { "spends", StoryJson.DeepCopy(spends) },
                { "score", Score(r) },
                { "dream", State["dreaming"] },
                { "note", note }
            });
            return Enter(StoryJson.FormatValue(Value(c["next"])));
        }

        public Dictionary<string, object> ProgressRoll(Dictionary<string, object> s, Mulberry32 rng)
        {
            State = s;
            long die = StoryJson.AsLong(Rules["progress_challenge_die"]);
            long c1 = 1L + (long)Math.Floor(rng.Next() * die);
            long c2 = 1L + (long)Math.Floor(rng.Next() * die);
            long vow = StoryJson.AsLong(State["vow"]);
            var settings = (Dictionary<string, object>)State["settings"];
            return new Dictionary<string, object>
            {
                { "progress", true },
                { "boxes", vow },
                { "c1", c1 },
                { "c2", c2 },
                { "final", Judge(vow, c1, c2, (string)settings["ties"]) }
            };
        }

        public Dictionary<string, object> AcceptProgress(Dictionary<string, object> s, Dictionary<string, object> r)
        {
            State = s;
            var p = (Dictionary<string, object>)((Dictionary<string, object>)Nodes[(string)State["node"]])["progress"];
            string finalRes = (string)r["final"];
            var ro = (Dictionary<string, object>)((Dictionary<string, object>)p["results"])[finalRes];
            var resWords = (Dictionary<string, object>)Data["result_words"];
            LogLine("[PROGRESS ROLL " + p["name"] + " | " + r["boxes"] + " boxes vs " + r["c1"] + " & " + r["c2"] + " = " + ((string)resWords[finalRes]).ToUpperInvariant() + "]");
            ((Dictionary<string, object>)State["flags"])["vowResult"] = finalRes;
            object tObj = null;
            ro.TryGetValue("t", out tObj);
            ApplyFx(null, null, Paras(tObj));
            ((List<object>)State["rolls"]).Add(new Dictionary<string, object>
            {
                { "check", "Vow: " + p["name"] },
                { "stat", "Progress" },
                { "die", null },
                { "boxes", r["boxes"] },
                { "c1", r["c1"] },
                { "c2", r["c2"] },
                { "final", finalRes },
                { "spends", new List<object>() }
            });
            return Enter(StoryJson.FormatValue(Value(p["next"])));
        }

        private static bool ListHasString(List<object> list, string target)
        {
            if (list == null) return false;
            for (int i = 0; i < list.Count; i++)
                if (StoryJson.FormatValue(list[i]) == target) return true;
            return false;
        }
    }
}
