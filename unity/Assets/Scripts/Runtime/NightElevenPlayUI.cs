using System;
using System.Collections.Generic;
using System.IO;
using CommonDream.Story;
using GameKit.Core;
using GameKit.Unity;
using UnityEngine;
using UnityEngine.SceneManagement;
#if ENABLE_INPUT_SYSTEM
using UnityEngine.InputSystem;
#endif

namespace CommonDream.Unity
{
    /// <summary>
    /// Full playable Night Eleven (+ Days 12-14 continuation) UI styled in Common Dream's Lamplight palette.
    /// Displays Lamplight speaker portraits, chapter/ending art cards, voices, dice checks + spends,
    /// Journal, rotating SaveSlots, and lets the player switch between Fishmarket Quay and the Dream Bakery.
    /// </summary>
    public sealed class NightElevenPlayUI : MonoBehaviour
    {
        public TextAsset NightElevenJson;
        public TextAsset Days12To14Json;
        public ShoreStage Stage;
        public PauseMenu Pause;

        private NightElevenRules _night;
        private Days12To14Rules _days;
        private NightElevenRules _active;
        private Dictionary<string, object> _state;
        private Dictionary<string, object> _pendingRoll;
        private Dictionary<string, object> _pendingProgress;
        private Mulberry32 _rng;
        private Journal _journal;

        private readonly Dictionary<string, Texture2D> _portraitCache = new Dictionary<string, Texture2D>();
        private readonly Dictionary<string, Texture2D> _cardCache = new Dictionary<string, Texture2D>();
        private Texture2D _isaPortrait;
        private Texture2D _partnerPortrait;
        private string _partnerLabel = "";

        private Vector2 _scroll;
        private bool _inSetup = true;
        private int _seed = 1140;

        private Texture2D _panelTex;
        private Texture2D _hudTex;
        private GUIStyle _panelStyle;
        private GUIStyle _hudStyle;
        private GUIStyle _titleStyle;
        private GUIStyle _bodyStyle;
        private GUIStyle _voiceStyle;
        private GUIStyle _quietStyle;
        private GUIStyle _buttonStyle;

        private static readonly Dictionary<string, string> PortraitDefaults = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase)
        {
            { "Isa", "isa_neutral" },
            { "Tomas", "tomas_neutral" },
            { "June", "june_neutral" },
            { "Delphine", "delphine_neutral" },
            { "Oskar", "oskar_neutral" },
            { "Rafa", "rafa_neutral" },
            { "Bram", "bram_neutral" },
            { "Ilse", "ilse_neutral" },
            { "Femi", "femi_neutral" },
            { "Matti", "matti_neutral" },
            { "Father", "father_neutral" },
            { "Broadcast", "broadcast_announcement" },
            { "Okonjo child", "okonjo_a_reading" },
            { "Okonjo sibling", "okonjo_b_farewell" }
        };

        private static readonly Dictionary<string, Dictionary<string, string>> PortraitMoods =
            new Dictionary<string, Dictionary<string, string>>(StringComparer.OrdinalIgnoreCase)
        {
            { "Delphine", new Dictionary<string, string> { { "morning", "delphine_relief" }, { "watchDawn", "delphine_relief" } } },
            { "Oskar", new Dictionary<string, string> { { "linnetTalk", "oskar_resolve" } } },
            { "Rafa", new Dictionary<string, string> { { "leantoTalk", "rafa_shame" } } },
            { "Bram", new Dictionary<string, string> { { "bedsideEnd", "bram_reassuring" } } },
            { "Ilse", new Dictionary<string, string> { { "dawn", "ilse_dismay" } } },
            { "Isa", new Dictionary<string, string> { { "dawn", "isa_hesitant_smile" }, { "watchDawn", "isa_hesitant_smile" }, { "morning", "isa_hesitant_smile" } } },
            { "Tomas", new Dictionary<string, string> { { "tomasChoice", "tomas_hurt" } } },
            { "Femi", new Dictionary<string, string> { { "cliff", "femi_anxiety" }, { "watch", "femi_relief" } } },
            { "Matti", new Dictionary<string, string> { { "page", "matti_remembering" }, { "bedside", "matti_reassurance" } } },
            { "June", new Dictionary<string, string> { { "juneAsk", "june_concerned" }, { "juneAlone", "june_concerned" } } },
            { "Father", new Dictionary<string, string> { { "bakery", "father_remembering" }, { "tomasChoice", "father_remembering" } } }
        };

        private static readonly Dictionary<string, string> ArcNodeSpeakers = new Dictionary<string, string>
        {
            { "broadcast", "Broadcast" },
            { "hall", "Okonjo child" },
            { "crossing", "Okonjo sibling" },
            { "firelight", "Oskar" },
            { "bedside", "Femi" },
            { "page", "Matti" },
            { "cliff", "Femi" },
            { "watch", "Femi" },
            { "vote", "Rafa" },
            { "last_word", "Rafa" }
        };

        private static readonly string[] KnownSpeakers =
        {
            "Delphine", "Tomas", "Bram", "Ilse", "June", "Father", "Femi", "Matti", "Oskar", "Rafa"
        };

        private void Start()
        {
            EnsureLoaded();
            if (Pause != null)
            {
                Pause.JournalProvider = () => _journal;
                Pause.DescribeSlot = DescribeSlot;
                Pause.SaveRequested += OnSaveSlot;
                Pause.LoadRequested += OnLoadSlot;
            }
            _isaPortrait = LoadPortrait("isa_neutral");
            _partnerPortrait = null;
            _partnerLabel = "";
        }

        private void EnsureLoaded()
        {
            if (_journal == null)
            {
                _journal = new Journal();
                _journal.Put("The Quay", "night_eleven", "Night Eleven", "Eleven nights since the sleepers stopped waking on their own.");
            }
            if (_night == null)
            {
                _night = new NightElevenRules();
                if (NightElevenJson != null)
                    _night.LoadNightElevenText(NightElevenJson.text, NightElevenJson.name);
                else
                    _night.LoadNightElevenFile(Path.Combine(Application.dataPath, "Data", "night_eleven.json"));
            }
        }

        private void OnDestroy()
        {
            if (Pause != null)
            {
                Pause.SaveRequested -= OnSaveSlot;
                Pause.LoadRequested -= OnLoadSlot;
            }
        }

        public void BeginNewNight(int seed)
        {
            EnsureLoaded();
            _seed = seed;
            _rng = new Mulberry32(_seed);
            _active = _night;
            _pendingRoll = null;
            _pendingProgress = null;
            _state = _night.NewState(
                (Dictionary<string, object>)_night.Data["default_dice"],
                new List<object> { "Weather Eye", "Night Watch" },
                new Dictionary<string, object>());
            _night.Start(_state);
            _inSetup = false;
            _scroll = Vector2.zero;
            SyncAfterStep();
        }

        private void BeginDays12To14()
        {
            if (_days == null)
            {
                string nightPath = Path.Combine(Application.dataPath, "Data", "night_eleven.json");
                string daysPath = Path.Combine(Application.dataPath, "Data", "days_12_14.json");
                _days = new Days12To14Rules(nightPath, daysPath);
            }
            var cont = _days.ContinueFrom(_state);
            if (cont != null && cont.Count > 0)
            {
                _active = _days;
                _state = cont;
                _pendingRoll = null;
                _pendingProgress = null;
                _scroll = Vector2.zero;
                SyncAfterStep();
            }
        }

        private void SyncAfterStep()
        {
            if (Stage != null) Stage.SyncStoryState(_state);
            UpdateSpeakerPortrait();

            if (_state != null && _state.TryGetValue("frags", out object fObj) && fObj is List<object> frags &&
                _active != null && _active.Data.TryGetValue("frags", out object fdObj) && fdObj is Dictionary<string, object> fragDefs)
            {
                for (int i = 0; i < frags.Count; i++)
                {
                    string key = StoryJson.FormatValue(frags[i]);
                    if (fragDefs.TryGetValue(key, out object defObj) && defObj is Dictionary<string, object> def)
                        _journal.Put("Memories", key, StoryJson.FormatValue(def["title"]), StoryJson.FormatValue(def["t"]));
                }
            }
            SaveToSlot(0);
        }

        private void UpdateSpeakerPortrait()
        {
            string node = (_state != null && _state.TryGetValue("node", out object nObj) && nObj != null)
                ? StoryJson.FormatValue(nObj)
                : "";

            _isaPortrait = LoadPortraitFor("Isa", node) ?? LoadPortrait("isa_neutral");

            string partner = "";
            if (_state != null)
            {
                if (_active is Days12To14Rules && ArcNodeSpeakers.TryGetValue(node, out string arcSpeaker))
                {
                    partner = arcSpeaker;
                }
                else if (node == "bakery" || node == "tomasChoice")
                {
                    partner = "Tomas";
                }
                else if (_state.TryGetValue("with", out object withObj) && withObj is List<object> withList && withList.Count > 0)
                {
                    for (int i = 0; i < withList.Count; i++)
                    {
                        string w = StoryJson.FormatValue(withList[i]);
                        if (PortraitDefaults.ContainsKey(w) && !string.Equals(w, "Isa", StringComparison.OrdinalIgnoreCase))
                        {
                            partner = w;
                            break;
                        }
                    }
                }
                else if (_state.TryGetValue("caller", out object callObj) && callObj != null)
                {
                    string c = StoryJson.FormatValue(callObj);
                    if (PortraitDefaults.ContainsKey(c) && !string.Equals(c, "Isa", StringComparison.OrdinalIgnoreCase))
                        partner = c;
                }
                else if (_state.TryGetValue("view", out object vObj) && vObj is Dictionary<string, object> view &&
                         view.TryGetValue("paras", out object pObj) && pObj is List<object> paras && paras.Count > 0)
                {
                    string text = StoryJson.FormatValue(paras[0]);
                    for (int i = 0; i < KnownSpeakers.Length; i++)
                    {
                        if (text.IndexOf(KnownSpeakers[i], StringComparison.OrdinalIgnoreCase) >= 0)
                        {
                            partner = KnownSpeakers[i];
                            break;
                        }
                    }
                }
            }

            _partnerLabel = partner;
            _partnerPortrait = string.IsNullOrEmpty(partner) ? null : LoadPortraitFor(partner, node);
        }

        private Texture2D LoadPortraitFor(string speaker, string node)
        {
            if (string.IsNullOrEmpty(speaker)) return null;
            if (!string.IsNullOrEmpty(node) &&
                PortraitMoods.TryGetValue(speaker, out Dictionary<string, string> moods) &&
                moods.TryGetValue(node, out string moodKey))
            {
                var moodTex = LoadPortrait(moodKey);
                if (moodTex != null) return moodTex;
            }
            if (PortraitDefaults.TryGetValue(speaker, out string defKey))
                return LoadPortrait(defKey);
            return null;
        }

        private Texture2D LoadPortrait(string key)
        {
            if (string.IsNullOrEmpty(key)) return null;
            if (_portraitCache.TryGetValue(key, out Texture2D cached)) return cached;
            var tex = Resources.Load<Texture2D>("Portraits/" + key);
            _portraitCache[key] = tex;
            return tex;
        }

        private Texture2D LoadCard(string key)
        {
            if (string.IsNullOrEmpty(key)) return null;
            if (_cardCache.TryGetValue(key, out Texture2D cached)) return cached;
            var tex = Resources.Load<Texture2D>("Cards/" + key);
            _cardCache[key] = tex;
            return tex;
        }

        private SaveSlot SlotFor(int index)
        {
            string dir = Path.Combine(Application.persistentDataPath, "CommonDreamSaves");
            Directory.CreateDirectory(dir);
            return new SaveSlot(Path.Combine(dir, "slot_" + index + "."));
        }

        private string DescribeSlot(int index)
        {
            string text = SlotFor(index).LoadText();
            if (string.IsNullOrEmpty(text)) return "";
            object parsed;
            string err;
            if (!StoryJson.TryParse(text, out parsed, out err)) return "Saved";
            var d = parsed as Dictionary<string, object>;
            if (d != null && d.TryGetValue("state", out object stObj) && stObj is Dictionary<string, object> st)
            {
                string node = st.ContainsKey("node") ? StoryJson.FormatValue(st["node"]) : "?";
                string spirit = st.ContainsKey("spirit") ? StoryJson.FormatValue(st["spirit"]) : "?";
                return "Node " + node + " | Spirit " + spirit;
            }
            return "Saved";
        }

        private bool SaveToSlot(int index)
        {
            if (_active == null || _state == null) return false;
            var extra = new Dictionary<string, object>
            {
                { "rng", (long)_rng.State },
                { "journal", _journal.Snapshot() },
                { "arc", _active.StoryName }
            };
            return SlotFor(index).SaveText(_active.ToSave(extra));
        }

        private void OnSaveSlot(int index)
        {
            bool ok = SaveToSlot(index);
            if (Pause != null) Pause.Home(ok ? ("Saved to Slot " + index + ".") : "Save failed.");
        }

        private void OnLoadSlot(int index)
        {
            string text = SlotFor(index).LoadText();
            if (string.IsNullOrEmpty(text))
            {
                if (Pause != null) Pause.StatusMessage = "Slot is empty.";
                return;
            }
            var extra = _night.FromSave(text);
            if (extra != null)
            {
                _active = _night;
                _state = _night.State;
            }
            else
            {
                if (Pause != null) Pause.StatusMessage = "Could not load save.";
                return;
            }
            if (extra.TryGetValue("rng", out object rObj))
                _rng = new Mulberry32(StoryJson.AsLong(rObj));
            if (extra.TryGetValue("journal", out object jObj) && jObj is Dictionary<string, object> jDict)
                _journal.Restore(jDict);
            _inSetup = false;
            _pendingRoll = null;
            _pendingProgress = null;
            if (Stage != null) Stage.SyncStoryState(_state);
            UpdateSpeakerPortrait();
            if (Pause != null) Pause.Close();
        }

        private void Update()
        {
            if (Stage != null)
                Stage.MovementEnabled = (Pause == null || !Pause.IsOpen);

            if (Pause != null && Pause.IsOpen) return;
            if (_inSetup || _state == null || _pendingRoll != null || _pendingProgress != null) return;

            var view = _state["view"] as Dictionary<string, object>;
            if (view == null || StoryJson.FormatValue(view["kind"]) != "choices") return;
            var choices = view["choices"] as List<object>;
            if (choices == null) return;

            for (int i = 0; i < choices.Count && i < 9; i++)
            {
                if (WasDigitPressed(i + 1))
                {
                    _active.Choose(_state, i);
                    _scroll = Vector2.zero;
                    SyncAfterStep();
                    break;
                }
            }
        }

        private static bool WasDigitPressed(int number)
        {
#if ENABLE_INPUT_SYSTEM
            var kb = Keyboard.current;
            if (kb == null) return false;
            switch (number)
            {
                case 1: return kb.digit1Key.wasPressedThisFrame;
                case 2: return kb.digit2Key.wasPressedThisFrame;
                case 3: return kb.digit3Key.wasPressedThisFrame;
                case 4: return kb.digit4Key.wasPressedThisFrame;
                case 5: return kb.digit5Key.wasPressedThisFrame;
                case 6: return kb.digit6Key.wasPressedThisFrame;
                case 7: return kb.digit7Key.wasPressedThisFrame;
                case 8: return kb.digit8Key.wasPressedThisFrame;
                case 9: return kb.digit9Key.wasPressedThisFrame;
                default: return false;
            }
#else
            return Input.GetKeyDown((KeyCode)((int)KeyCode.Alpha1 + (number - 1)));
#endif
        }

        private void EnsureStyles()
        {
            if (_panelTex == null)
            {
                _panelTex = new Texture2D(1, 1);
                _panelTex.SetPixel(0, 0, new Color(0.094f, 0.176f, 0.208f, 0.90f));
                _panelTex.Apply();
            }
            if (_hudTex == null)
            {
                _hudTex = new Texture2D(1, 1);
                _hudTex.SetPixel(0, 0, new Color(0.06f, 0.11f, 0.14f, 0.85f));
                _hudTex.Apply();
            }
            if (_panelStyle == null)
            {
                _panelStyle = new GUIStyle(GUI.skin.box);
                _panelStyle.normal.background = _panelTex;
                _panelStyle.padding = new RectOffset(18, 18, 14, 14);
            }
            if (_hudStyle == null)
            {
                _hudStyle = new GUIStyle(GUI.skin.box);
                _hudStyle.normal.background = _hudTex;
                _hudStyle.padding = new RectOffset(14, 14, 6, 6);
            }
            if (_titleStyle == null)
            {
                _titleStyle = new GUIStyle(GUI.skin.label);
                _titleStyle.fontSize = 19;
                _titleStyle.fontStyle = FontStyle.Bold;
                _titleStyle.wordWrap = true;
                _titleStyle.normal.textColor = new Color(1.0f, 0.882f, 0.651f, 1f);
            }
            if (_bodyStyle == null)
            {
                _bodyStyle = new GUIStyle(GUI.skin.label);
                _bodyStyle.fontSize = 15;
                _bodyStyle.wordWrap = true;
                _bodyStyle.normal.textColor = new Color(0.91f, 0.89f, 0.84f, 1f);
            }
            if (_voiceStyle == null)
            {
                _voiceStyle = new GUIStyle(GUI.skin.label);
                _voiceStyle.fontSize = 14;
                _voiceStyle.fontStyle = FontStyle.Italic;
                _voiceStyle.wordWrap = true;
                _voiceStyle.normal.textColor = new Color(0.906f, 0.643f, 0.365f, 1f);
            }
            if (_quietStyle == null)
            {
                _quietStyle = new GUIStyle(GUI.skin.label);
                _quietStyle.fontSize = 14;
                _quietStyle.fontStyle = FontStyle.Italic;
                _quietStyle.wordWrap = true;
                _quietStyle.normal.textColor = new Color(0.68f, 0.82f, 0.85f, 1f);
            }
            if (_buttonStyle == null)
            {
                _buttonStyle = new GUIStyle(GUI.skin.button);
                _buttonStyle.fontSize = 14;
                _buttonStyle.wordWrap = true;
                _buttonStyle.alignment = TextAnchor.MiddleLeft;
                _buttonStyle.padding = new RectOffset(10, 10, 6, 6);
            }
        }

        private void OnGUI()
        {
            if (Pause != null && Pause.IsOpen) return;
            EnsureStyles();

            string sceneName = SceneManager.GetActiveScene().name;
            bool inBakery = sceneName == "Bakery";

            GUILayout.BeginArea(new Rect(14f, 12f, Screen.width - 28f, 40f), _hudStyle);
            GUILayout.BeginHorizontal();
            if (_inSetup || _state == null)
            {
                GUILayout.Label("COMMON DREAM  /  " + (inBakery ? "DREAM BAKERY" : "FISHMARKET QUAY") + "  —  WASD or Click to walk  |  Esc Menu", _bodyStyle);
            }
            else
            {
                string mode = _active.Truthy(_state["dreaming"]) ? "DREAMING" : "AWAKE";
                GUILayout.Label(
                    string.Format("COMMON DREAM  |  {0}  |  Spirit {1}  |  Vow {2}  |  Momentum {3}  |  Tokens {4}  |  Bennies {5}",
                        mode, _state["spirit"], _state["vow"], _state["momentum"], _state["tokens"], _state["bennies"]),
                    _bodyStyle);
            }
            GUILayout.FlexibleSpace();
            string switchLabel = inBakery ? "Go to Quay" : "Visit Bakery";
            if (GUILayout.Button(switchLabel, GUILayout.Width(115f), GUILayout.Height(24f)))
                SceneManager.LoadScene(inBakery ? "NightEleven" : "Bakery");
            GUILayout.EndHorizontal();
            GUILayout.EndArea();

            float panelW = Mathf.Clamp(Screen.width * 0.41f, 420f, 560f);
            float panelH = Screen.height - 76f;
            var rect = new Rect(Screen.width - panelW - 14f, 60f, panelW, panelH);

            GUILayout.BeginArea(rect, _panelStyle);
            if (_inSetup || _state == null || _active == null)
                DrawSetup();
            else
                DrawStory();
            GUILayout.EndArea();
        }

        private void DrawSetup()
        {
            GUILayout.Label("Night Eleven", _titleStyle);
            GUILayout.Space(6f);

            var card = LoadCard("chapter_11");
            if (card != null)
            {
                var cardRect = GUILayoutUtility.GetRect(360f, 185f, GUILayout.ExpandWidth(true));
                GUI.DrawTexture(cardRect, card, ScaleMode.ScaleAndCrop);
                GUILayout.Space(8f);
            }

            GUILayout.Label(
                "Eleven nights since the sleepers stopped waking on their own. Walk the quay or visit the bakery, or begin Night Eleven below.",
                _bodyStyle);
            GUILayout.Space(12f);
            if (GUILayout.Button("Begin Night Eleven (Default Islander Build)", _buttonStyle, GUILayout.Height(38f)))
                BeginNewNight(1140);
            if (GUILayout.Button("Begin Night Eleven (Random Seed)", _buttonStyle, GUILayout.Height(34f)))
                BeginNewNight(Environment.TickCount & 0x7FFFFFFF);
        }

        private void DrawStory()
        {
            if (_state == null || _active == null) return;
            var view = _state["view"] as Dictionary<string, object>;
            if (view == null) return;

            // Dual Lamplight speaker portrait header (Isa left + active partner right with node moods)
            if (_isaPortrait != null || _partnerPortrait != null)
            {
                GUILayout.BeginHorizontal();
                if (_isaPortrait != null)
                {
                    var leftRect = GUILayoutUtility.GetRect(78f, 78f, GUILayout.Width(78f), GUILayout.Height(78f));
                    GUI.DrawTexture(leftRect, _isaPortrait, ScaleMode.ScaleToFit);
                    GUILayout.Space(8f);
                }
                GUILayout.BeginVertical();
                string heading = string.IsNullOrEmpty(_partnerLabel) ? "Isa" : ("Isa  &  " + _partnerLabel);
                GUILayout.Label(heading, _titleStyle);
                if (view.TryGetValue("scene", out object scObj) && scObj is string sc && sc.Length > 0)
                    GUILayout.Label(sc, _voiceStyle);
                GUILayout.EndVertical();
                GUILayout.FlexibleSpace();
                if (_partnerPortrait != null)
                {
                    GUILayout.Space(8f);
                    var rightRect = GUILayoutUtility.GetRect(78f, 78f, GUILayout.Width(78f), GUILayout.Height(78f));
                    GUI.DrawTexture(rightRect, _partnerPortrait, ScaleMode.ScaleToFit);
                }
                GUILayout.EndHorizontal();
                GUILayout.Space(8f);
            }

            _scroll = GUILayout.BeginScrollView(_scroll);

            if (view.TryGetValue("paras", out object pObj) && pObj is List<object> paras)
            {
                for (int i = 0; i < paras.Count; i++)
                {
                    GUILayout.Label(StoryJson.FormatValue(paras[i]), _bodyStyle);
                    GUILayout.Space(6f);
                }
            }

            if (view.TryGetValue("voices", out object vObj) && vObj is List<object> voices && voices.Count > 0)
            {
                GUILayout.Space(4f);
                for (int i = 0; i < voices.Count; i++)
                {
                    var vo = voices[i] as Dictionary<string, object>;
                    if (vo == null) continue;
                    string dieTag = _active.Truthy(vo["die"]) ? (" (d" + vo["die"] + ")") : "";
                    GUILayout.Label(vo["label"] + dieTag + ": " + vo["t"], _voiceStyle);
                    GUILayout.Space(4f);
                }
            }

            if (view.TryGetValue("quiet", out object qObj) && qObj is Dictionary<string, object> quiet)
            {
                GUILayout.Label(quiet["label"] + " (d4, quiet): " + quiet["t"], _quietStyle);
                GUILayout.Space(4f);
            }

            GUILayout.Space(8f);
            string kind = StoryJson.FormatValue(view["kind"]);

            if (kind == "choices")
            {
                var choices = view["choices"] as List<object>;
                if (choices != null)
                {
                    for (int i = 0; i < choices.Count; i++)
                    {
                        var c = choices[i] as Dictionary<string, object>;
                        if (c == null) continue;
                        string label = (i + 1) + ". " + StoryJson.FormatValue(c["t"]);
                        if (GUILayout.Button(label, _buttonStyle))
                        {
                            _active.Choose(_state, i);
                            _scroll = Vector2.zero;
                            SyncAfterStep();
                            break;
                        }
                    }
                }
            }
            else if (kind == "check")
            {
                DrawCheck(view["check"] as Dictionary<string, object>);
            }
            else if (kind == "progress")
            {
                DrawProgress(view["progress"] as Dictionary<string, object>);
            }
            else if (kind == "ending")
            {
                string endId = StoryJson.FormatValue(_state["ending"]);
                var endCard = LoadCard("ending_" + endId);
                if (endCard != null)
                {
                    var cardRect = GUILayoutUtility.GetRect(360f, 180f, GUILayout.ExpandWidth(true));
                    GUI.DrawTexture(cardRect, endCard, ScaleMode.ScaleAndCrop);
                    GUILayout.Space(8f);
                }
                GUILayout.Label("ENDING: " + StoryJson.FormatValue(view["name"]), _titleStyle);
                if (view.TryGetValue("growth", out object gObj) && !string.IsNullOrEmpty(StoryJson.FormatValue(gObj)))
                    GUILayout.Label(StoryJson.FormatValue(gObj), _voiceStyle);
                GUILayout.Space(10f);

                if (_active == _night && endId != "sleeper" && endId != "drift")
                {
                    if (GUILayout.Button("Continue to Days 12–14", _buttonStyle, GUILayout.Height(36f)))
                        BeginDays12To14();
                }
                if (GUILayout.Button("Play Again", _buttonStyle, GUILayout.Height(34f)))
                    _inSetup = true;
            }

            GUILayout.EndScrollView();
        }

        private void DrawCheck(Dictionary<string, object> chk)
        {
            if (chk == null) return;
            GUILayout.Label("CHECK: " + chk["name"], _titleStyle);

            if (_pendingRoll == null)
            {
                var opts = chk["options"] as List<object>;
                if (opts != null)
                {
                    for (int i = 0; i < opts.Count; i++)
                    {
                        var o = opts[i] as Dictionary<string, object>;
                        var add = o["add"] as Dictionary<string, object>;
                        long adds = add != null ? StoryJson.AsLong(add["adds"]) : 0L;
                        string addStr = adds > 0 ? (" +" + adds) : "";
                        string label = o["label"] + "  [" + o["stat"] + " d" + o["die"] + addStr + " vs " + o["diff"] + "]";
                        if (GUILayout.Button(label, _buttonStyle))
                        {
                            _pendingRoll = _active.Roll(_state, i, _rng);
                            break;
                        }
                    }
                }
                if (chk.TryGetValue("secretOpt", out object soObj) && soObj is Dictionary<string, object> so)
                {
                    if (GUILayout.Button("[Secret] " + so["t"], _buttonStyle))
                    {
                        _active.ChooseSecret(_state);
                        _scroll = Vector2.zero;
                        SyncAfterStep();
                    }
                }
                return;
            }

            string res = NightElevenRules.Result(_state, _pendingRoll);
            string faces = _active.Join(_pendingRoll["faces"] as List<object>, "+");
            GUILayout.Label(
                string.Format("{0} (d{1}): rolled {2} (+{3} adds, +{4} bonus) = Score {5} vs {6} & {7}  ->  {8}",
                    _pendingRoll["stat"], _pendingRoll["die"], faces, _pendingRoll["adds"], _pendingRoll["bonus"],
                    NightElevenRules.Score(_pendingRoll), _pendingRoll["c1"], _pendingRoll["c2"], res.ToUpperInvariant()),
                _voiceStyle);

            var spends = _active.SpendOptions(_state, _pendingRoll);
            for (int i = 0; i < spends.Count; i++)
            {
                var sp = spends[i];
                if (GUILayout.Button(StoryJson.FormatValue(sp["t"]), _buttonStyle))
                    _active.Spend(_state, _pendingRoll, StoryJson.FormatValue(sp["k"]), _rng);
            }

            GUILayout.Space(6f);
            if (GUILayout.Button("Accept Result (" + res.ToUpperInvariant() + ")", _buttonStyle, GUILayout.Height(34f)))
            {
                var r = _pendingRoll;
                _pendingRoll = null;
                _active.Accept(_state, r);
                _scroll = Vector2.zero;
                SyncAfterStep();
            }
        }

        private void DrawProgress(Dictionary<string, object> prog)
        {
            if (prog == null) return;
            GUILayout.Label("PROGRESS ROLL: " + prog["name"] + " (" + prog["boxes"] + " boxes)", _titleStyle);
            if (_pendingProgress == null)
            {
                if (GUILayout.Button("Roll Challenge Dice", _buttonStyle, GUILayout.Height(36f)))
                    _pendingProgress = _active.ProgressRoll(_state, _rng);
                return;
            }
            string finalRes = StoryJson.FormatValue(_pendingProgress["final"]);
            GUILayout.Label(
                string.Format("{0} boxes vs {1} & {2}  ->  {3}",
                    _pendingProgress["boxes"], _pendingProgress["c1"], _pendingProgress["c2"], finalRes.ToUpperInvariant()),
                _voiceStyle);
            if (GUILayout.Button("Accept Progress Result", _buttonStyle, GUILayout.Height(34f)))
            {
                var p = _pendingProgress;
                _pendingProgress = null;
                _active.AcceptProgress(_state, p);
                _scroll = Vector2.zero;
                SyncAfterStep();
            }
        }
    }
}
