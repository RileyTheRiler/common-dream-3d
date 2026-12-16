using System;
using System.Collections.Generic;
using GameKit.Core;

namespace CommonDream.Story
{
    /// <summary>
    /// The "Arrange Isa" setup screen's rules, porting the setup half of
    /// godot/scripts/ui/night_eleven_play.gd: swap the six dice between stats, apply a preset
    /// (The pilot / The listener / The stubborn one / Shuffle), pick two strengths, and choose the
    /// Ties / Explode / Token Cap rules. NewState() hands the result to NightElevenRules.NewState.
    /// Pure C# 5 (no UnityEngine) so the offline replay check compiles it.
    /// </summary>
    public sealed class IsaSetup
    {
        public const string Pilot = "The pilot";
        public const string Listener = "The listener";
        public const string Stubborn = "The stubborn one";
        public const string Shuffle = "Shuffle";

        /// <summary>Preset buttons in on-screen order (Shuffle last).</summary>
        public static readonly string[] PresetNames = { Pilot, Listener, Stubborn, Shuffle };

        /// <summary>Strengths Isa starts with, as in the Godot build.</summary>
        public static readonly string[] DefaultStrengths = { "Weather Eye", "Steady Hands" };

        /// <summary>One rule toggle: a settings key, its allowed values, and the on-screen label for each.</summary>
        public sealed class RuleOption
        {
            public readonly string Key;
            public readonly object[] Values;
            public readonly string[] Labels;

            public RuleOption(string key, object[] values, string[] labels)
            {
                Key = key;
                Values = values;
                Labels = labels;
            }
        }

        /// <summary>The three rule toggles, values and labels exactly as the Godot setup screen offers them.</summary>
        public static readonly RuleOption[] RuleOptions =
        {
            new RuleOption("ties", new object[] { "challenge", "player" },
                new[] { "Ties: challenge die wins", "Ties: you win" }),
            new RuleOption("explode", new object[] { "chain", "once" },
                new[] { "Dice explode: chain", "Dice explode: once" }),
            new RuleOption("cap", new object[] { 5L, 3L, 99L },
                new[] { "Token cap 5", "Token cap 3", "No token cap" })
        };

        private static readonly Dictionary<string, Dictionary<string, long>> FixedPresets =
            new Dictionary<string, Dictionary<string, long>>
        {
            {
                Listener, new Dictionary<string, long>
                {
                    { "Charm", 20L }, { "Brains", 12L }, { "Grit", 10L }, { "Brawn", 8L }, { "Flight", 6L }, { "Fight", 4L }
                }
            },
            {
                Stubborn, new Dictionary<string, long>
                {
                    { "Fight", 20L }, { "Grit", 12L }, { "Brawn", 10L }, { "Brains", 8L }, { "Charm", 6L }, { "Flight", 4L }
                }
            }
        };

        private readonly NightElevenRules _rules;

        /// <summary>Awake die per stat (stat name to die size).</summary>
        public Dictionary<string, object> Dice;
        /// <summary>Chosen strengths, oldest first; never more than two.</summary>
        public List<string> Strengths;
        /// <summary>ties / explode / cap, seeded from the story's default_settings.</summary>
        public Dictionary<string, object> Settings;
        /// <summary>The stat whose die is picked up waiting for a swap, or "" when none.</summary>
        public string Picked = "";

        public IsaSetup(NightElevenRules rules)
        {
            if (rules == null) throw new ArgumentNullException("rules");
            _rules = rules;
            Dice = (Dictionary<string, object>)StoryJson.DeepCopy(rules.Data["default_dice"]);
            Strengths = new List<string>(DefaultStrengths);
            Settings = (Dictionary<string, object>)StoryJson.DeepCopy(rules.Data["default_settings"]);
        }

        public List<string> Stats
        {
            get
            {
                var list = new List<string>();
                var stats = (List<object>)_rules.Data["stats"];
                for (int i = 0; i < stats.Count; i++) list.Add((string)stats[i]);
                return list;
            }
        }

        /// <summary>Strength names in the story file's order.</summary>
        public List<string> StrengthNames
        {
            get { return new List<string>(((Dictionary<string, object>)_rules.Data["strengths"]).Keys); }
        }

        public string StrengthText(string name)
        {
            var all = (Dictionary<string, object>)_rules.Data["strengths"];
            object def;
            if (!all.TryGetValue(name, out def)) return "";
            var d = def as Dictionary<string, object>;
            object text;
            return d != null && d.TryGetValue("text", out text) ? StoryJson.FormatValue(text) : "";
        }

        public string StatCovers(string stat)
        {
            var covers = (Dictionary<string, object>)_rules.Data["stat_covers"];
            object c;
            return covers.TryGetValue(stat, out c) ? StoryJson.FormatValue(c) : "";
        }

        public long AwakeDie(string stat)
        {
            return StoryJson.AsLong(Dice[stat]);
        }

        /// <summary>The die the stat turns into in the dream (d20 to d4, d12 to d6, d10 to d8, and back).</summary>
        public long DreamDie(string stat)
        {
            var mirror = (Dictionary<string, object>)_rules.Data["mirror"];
            return StoryJson.AsLong(mirror[AwakeDie(stat).ToString()]);
        }

        /// <summary>
        /// Click-to-swap: the first pick holds a stat, picking it again drops it, picking another
        /// stat swaps their dice. Returns true when a swap happened.
        /// </summary>
        public bool Pick(string stat)
        {
            if (!Dice.ContainsKey(stat)) return false;
            if (Picked == "")
            {
                Picked = stat;
                return false;
            }
            if (Picked == stat)
            {
                Picked = "";
                return false;
            }
            object t = Dice[Picked];
            Dice[Picked] = Dice[stat];
            Dice[stat] = t;
            Picked = "";
            return true;
        }

        /// <summary>
        /// Applies a preset by name. Shuffle deals the story's die sizes with a seeded Fisher-Yates
        /// (the same draw order the replay harness uses), so a given rng state always deals the same hand.
        /// </summary>
        public bool ApplyPreset(string name, Mulberry32 rng)
        {
            if (name == Shuffle)
            {
                if (rng == null) throw new ArgumentNullException("rng");
                var sizes = (List<object>)StoryJson.DeepCopy(_rules.Data["sizes"]);
                for (int k = sizes.Count - 1; k > 0; k--)
                {
                    int j = (int)Math.Floor(rng.Next() * (k + 1));
                    object t = sizes[k];
                    sizes[k] = sizes[j];
                    sizes[j] = t;
                }
                var stats = Stats;
                Dice = new Dictionary<string, object>();
                for (int i = 0; i < stats.Count; i++) Dice[stats[i]] = sizes[i];
            }
            else if (name == Pilot)
            {
                Dice = (Dictionary<string, object>)StoryJson.DeepCopy(_rules.Data["default_dice"]);
            }
            else
            {
                Dictionary<string, long> preset;
                if (!FixedPresets.TryGetValue(name, out preset)) return false;
                Dice = new Dictionary<string, object>();
                foreach (var kv in preset) Dice[kv.Key] = kv.Value;
            }
            Picked = "";
            return true;
        }

        public bool HasStrength(string name)
        {
            return Strengths.Contains(name);
        }

        /// <summary>Toggles a strength; picking a third drops the oldest pick, as in the Godot build.</summary>
        public void ToggleStrength(string name)
        {
            if (Strengths.Contains(name))
            {
                Strengths.Remove(name);
                return;
            }
            if (!((Dictionary<string, object>)_rules.Data["strengths"]).ContainsKey(name)) return;
            Strengths.Add(name);
            if (Strengths.Count > 2) Strengths.RemoveAt(0);
        }

        /// <summary>True when the dice are a permutation of the story's sizes and two strengths are picked.</summary>
        public bool CanBegin
        {
            get { return Strengths.Count == 2 && DiceAreValid(); }
        }

        public bool DiceAreValid()
        {
            var stats = Stats;
            var sizes = (List<object>)_rules.Data["sizes"];
            if (Dice.Count != stats.Count) return false;
            var want = new List<long>();
            for (int i = 0; i < sizes.Count; i++) want.Add(StoryJson.AsLong(sizes[i]));
            for (int i = 0; i < stats.Count; i++)
            {
                object v;
                if (!Dice.TryGetValue(stats[i], out v)) return false;
                if (!want.Remove(StoryJson.AsLong(v))) return false;
            }
            return want.Count == 0;
        }

        public static RuleOption FindRule(string key)
        {
            for (int i = 0; i < RuleOptions.Length; i++)
                if (RuleOptions[i].Key == key) return RuleOptions[i];
            return null;
        }

        /// <summary>Index of the current value of a rule toggle (0 if the value is unknown).</summary>
        public int RuleIndex(string key)
        {
            var opt = FindRule(key);
            if (opt == null) return 0;
            object cur;
            if (!Settings.TryGetValue(key, out cur)) return 0;
            string curText = StoryJson.FormatValue(cur);
            for (int i = 0; i < opt.Values.Length; i++)
                if (StoryJson.FormatValue(opt.Values[i]) == curText) return i;
            return 0;
        }

        public string RuleLabel(string key)
        {
            var opt = FindRule(key);
            return opt == null ? "" : opt.Labels[RuleIndex(key)];
        }

        public void SetRule(string key, int index)
        {
            var opt = FindRule(key);
            if (opt == null || index < 0 || index >= opt.Values.Length) return;
            Settings[key] = opt.Values[index];
        }

        /// <summary>Steps a rule toggle forward (+1) or back (-1), wrapping around.</summary>
        public void CycleRule(string key, int delta)
        {
            var opt = FindRule(key);
            if (opt == null) return;
            int n = opt.Values.Length;
            SetRule(key, ((RuleIndex(key) + delta) % n + n) % n);
        }

        /// <summary>Builds the Night Eleven starting state from this arrangement.</summary>
        public Dictionary<string, object> NewState()
        {
            var strengths = new List<object>();
            for (int i = 0; i < Strengths.Count; i++) strengths.Add(Strengths[i]);
            return _rules.NewState(
                (Dictionary<string, object>)StoryJson.DeepCopy(Dice),
                strengths,
                (Dictionary<string, object>)StoryJson.DeepCopy(Settings));
        }
    }
}
