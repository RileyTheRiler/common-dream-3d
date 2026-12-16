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
        private IsaSetup _setup;
        private Mulberry32 _shuffleRng;
        private string _beginHint = "";

        // Keyboard / gamepad navigation: every NavButton drawn in the last layout pass, in screen order.
        private sealed class NavItem
        {
            public Action Act;
            public Action<int> Adjust;
            public bool Numbered;
        }
        private List<NavItem> _nav = new List<NavItem>();
        private List<NavItem> _navBuild;
        private int _navIndex;
        private int _focus;

        // A story carried across a scene change (Quay <-> Bakery), as save text.
        private static string s_carrySave;

        [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.SubsystemRegistration)]
        private static void ResetStatics()
        {
            s_carrySave = null; // Enter Play Mode without a domain reload must not resume an old night.
        }

        private Texture2D _panelTex;
        private Texture2D _hudTex;
        private GUIStyle _panelStyle;
        private GUIStyle _hudStyle;
        private GUIStyle _titleStyle;
        private GUIStyle _bodyStyle;
        private GUIStyle _voiceStyle;
        private GUIStyle _quietStyle;
        private GUIStyle _buttonStyle;
        private GUIStyle _focusStyle;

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
            if (Stage != null) Stage.ConversationRequested += OnConversationOpened;
            _isaPortrait = LoadPortrait("isa_neutral");
            _partnerPortrait = null;
            _partnerLabel = "";

            if (!string.IsNullOrEmpty(s_carrySave))
            {
                string carried = s_carrySave;
                s_carrySave = null;
                RestoreFromText(carried);
            }
            else
            {
                ShowSetup();
            }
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
            if (_setup == null) _setup = new IsaSetup(_night);
            if (_shuffleRng == null) _shuffleRng = new Mulberry32(Environment.TickCount & 0x7FFFFFFF);
        }

        private void EnsureDays()
        {
            if (_days != null) return;
            string nightPath = Path.Combine(Application.dataPath, "Data", "night_eleven.json");
            string daysPath = Path.Combine(Application.dataPath, "Data", "days_12_14.json");
            _days = new Days12To14Rules(nightPath, daysPath);
        }

        /// <summary>Back to the Arrange Isa screen (keeps the last arrangement, like the Godot build).</summary>
        public void ShowSetup()
        {
            EnsureLoaded();
            _inSetup = true;
            _pendingRoll = null;
            _pendingProgress = null;
            _beginHint = "";
            _focus = int.MaxValue; // the Begin button, last in the list
            if (Stage != null) Stage.ResetRoute();
        }

        /// <summary>The Arrange Isa model (dice, presets, strengths, rules) the next night starts from.</summary>
        public IsaSetup Setup
        {
            get
            {
                EnsureLoaded();
                return _setup;
            }
        }

        private void OnDestroy()
        {
            if (Pause != null)
            {
                Pause.SaveRequested -= OnSaveSlot;
                Pause.LoadRequested -= OnLoadSlot;
            }
            if (Stage != null) Stage.ConversationRequested -= OnConversationOpened;
        }

        private void OnConversationOpened()
        {
            _focus = 0;
            _scroll = Vector2.zero;
        }

        public void BeginNewNight(int seed)
        {
            EnsureLoaded();
            _seed = seed;
            _rng = new Mulberry32(_seed);
            _active = _night;
            _pendingRoll = null;
            _pendingProgress = null;
            _state = _setup.NewState();
            _night.Start(_state);
            _inSetup = false;
            _scroll = Vector2.zero;
            _focus = 0;
            if (Stage != null) Stage.ResetRoute();
            SyncAfterStep();
        }

        private void BeginDays12To14()
        {
            EnsureDays();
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
            _focus = 0;
            StageStep step = Stage != null ? Stage.SyncStoryState(_state, _active is Days12To14Rules) : null;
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
            if (step != null && step.ChangeScene) CarryToScene(step.Route.Scene);
        }

        /// <summary>The node belongs to the other scene: carry the story over and load it there.</summary>
        private void CarryToScene(string sceneName)
        {
            s_carrySave = SaveText();
            SceneManager.LoadScene(sceneName);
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

        private string SaveText()
        {
            var extra = new Dictionary<string, object>
            {
                { "rng", (long)_rng.State },
                { "journal", _journal.Snapshot() },
                { "arc", _active.StoryName }
            };
            return _active.ToSave(extra);
        }

        private bool SaveToSlot(int index)
        {
            if (_active == null || _state == null) return false;
            return SlotFor(index).SaveText(SaveText());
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
            if (!RestoreFromText(text))
            {
                if (Pause != null) Pause.StatusMessage = "Could not load save.";
                return;
            }
            if (Pause != null) Pause.Close();
        }

        /// <summary>
        /// Restores a save (Night Eleven or Days 12-14, by the save's story name) and re-stages it,
        /// changing scene if the saved node lives in the other one.
        /// </summary>
        private bool RestoreFromText(string text)
        {
            EnsureLoaded();
            NightElevenRules runner = _night;
            object parsed;
            string err;
            if (StoryJson.TryParse(text, out parsed, out err))
            {
                var env = parsed as Dictionary<string, object>;
                object storyObj;
                if (env != null && env.TryGetValue("story", out storyObj) && StoryJson.FormatValue(storyObj) == "days_12_14")
                {
                    EnsureDays();
                    runner = _days;
                }
            }
            var extra = runner.FromSave(text);
            if (extra == null) return false;
            _active = runner;
            _state = runner.State;
            object rObj, jObj;
            _rng = extra.TryGetValue("rng", out rObj) ? new Mulberry32(StoryJson.AsLong(rObj)) : new Mulberry32(_seed);
            if (extra.TryGetValue("journal", out jObj) && jObj is Dictionary<string, object>)
                _journal.Restore((Dictionary<string, object>)jObj);
            _inSetup = false;
            _pendingRoll = null;
            _pendingProgress = null;
            _scroll = Vector2.zero;
            if (Stage != null) Stage.ResetRoute();
            SyncAfterStep();
            return true;
        }

        /// <summary>True while the right-hand panel (setup or conversation) is showing and owns the arrow keys.</summary>
        private bool MenuShowing
        {
            get
            {
                if (_inSetup || _state == null) return true;
                return Stage == null || Stage.Phase != ShoreStage.StagePhase.Approaching;
            }
        }

        private void Update()
        {
            bool paused = Pause != null && Pause.IsOpen;
            if (Stage != null)
            {
                Stage.MovementEnabled = !paused;
                Stage.ArrowsWalk = !MenuShowing;
            }
            if (paused) return;

            if (!MenuShowing)
            {
                // Walking to someone: Enter / Space / gamepad South take the approach prompt (E talks, in ShoreStage).
                if (PlayInput.MenuPress() && Stage != null) Stage.Approach();
                return;
            }

            if (_nav.Count == 0) return;
            _focus = Mathf.Clamp(_focus, 0, _nav.Count - 1);
            if (PlayInput.MenuUp()) _focus = (_focus + _nav.Count - 1) % _nav.Count;
            if (PlayInput.MenuDown()) _focus = (_focus + 1) % _nav.Count;
            int side = PlayInput.MenuSideways();
            if (side != 0 && _nav[_focus].Adjust != null) _nav[_focus].Adjust(side);

            if (PlayInput.MenuPress())
            {
                _nav[_focus].Act();
                return;
            }

            int digit = PlayInput.DigitPressed();
            if (digit > 0)
            {
                int seen = 0;
                for (int i = 0; i < _nav.Count; i++)
                {
                    if (!_nav[i].Numbered) continue;
                    seen++;
                    if (seen == digit)
                    {
                        _focus = i;
                        _nav[i].Act();
                        return;
                    }
                }
            }
        }

        /// <summary>
        /// A button that mouse, keyboard and gamepad can all press. Click runs act at once; keys run it
        /// from Update, outside OnGUI. adjust (optional) takes Left/Right; numbered buttons answer to 1-9.
        /// </summary>
        private void NavButton(string label, Action act, Action<int> adjust = null, bool numbered = false, params GUILayoutOption[] options)
        {
            int index = _navIndex++;
            if (_navBuild != null)
                _navBuild.Add(new NavItem { Act = act, Adjust = adjust, Numbered = numbered });
            bool focused = MenuShowing && index == Mathf.Clamp(_focus, 0, Mathf.Max(0, _nav.Count - 1));
            if (GUILayout.Button(focused ? ("▸ " + label) : label, focused ? _focusStyle : _buttonStyle, options))
            {
                _focus = index;
                act();
            }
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
            if (_focusStyle == null)
            {
                _focusStyle = new GUIStyle(_buttonStyle);
                _focusStyle.normal = new GUIStyleState
                {
                    background = _buttonStyle.hover.background,
                    textColor = new Color(1.0f, 0.882f, 0.651f, 1f)
                };
                _focusStyle.fontStyle = FontStyle.Bold;
            }
        }

        private void OnGUI()
        {
            if (Pause != null && Pause.IsOpen) return;
            EnsureStyles();

            bool layout = Event.current.type == EventType.Layout;
            _navIndex = 0;
            _navBuild = layout ? new List<NavItem>() : null;

            bool inBakery = gameObject.scene.name == StageRouting.BakeryScene;
            bool inStory = !(_inSetup || _state == null || _active == null);

            GUILayout.BeginArea(new Rect(14f, 12f, Screen.width - 28f, 40f), _hudStyle);
            GUILayout.BeginHorizontal();
            if (!inStory)
            {
                GUILayout.Label("COMMON DREAM  /  " + (inBakery ? "DREAM BAKERY" : "FISHMARKET QUAY") +
                    "  \u2014  WASD or click to walk  |  Arrows/Tab + Enter for menus  |  Esc Menu", _bodyStyle);
                GUILayout.FlexibleSpace();
                // Free roam only: during a night the story decides which scene is showing.
                if (GUILayout.Button(inBakery ? "Go to Quay" : "Visit Bakery", GUILayout.Width(115f), GUILayout.Height(24f)))
                    SceneManager.LoadScene(inBakery ? StageRouting.QuayScene : StageRouting.BakeryScene);
            }
            else
            {
                string mode = _active.Truthy(_state["dreaming"]) ? "DREAMING" : "AWAKE";
                string place = Stage != null && Stage.HasRoute ? ("  |  " + Stage.Route.Place) : "";
                GUILayout.Label(
                    string.Format("COMMON DREAM  |  {0}{6}  |  Spirit {1}  |  Vow {2}  |  Momentum {3}  |  Tokens {4}  |  Bennies {5}",
                        mode, _state["spirit"], _state["vow"], _state["momentum"], _state["tokens"], _state["bennies"], place),
                    _bodyStyle);
                GUILayout.FlexibleSpace();
            }
            GUILayout.EndHorizontal();
            GUILayout.EndArea();

            if (inStory && !MenuShowing)
            {
                DrawApproach();
            }
            else
            {
                float panelW = Mathf.Clamp(Screen.width * 0.41f, 420f, 560f);
                float panelH = Screen.height - 76f;
                var rect = new Rect(Screen.width - panelW - 14f, 60f, panelW, panelH);

                GUILayout.BeginArea(rect, _panelStyle);
                if (inStory) DrawStory();
                else DrawSetup();
                GUILayout.EndArea();
            }

            if (layout)
            {
                _nav = _navBuild;
                _navBuild = null;
            }
        }

        /// <summary>The walk prompt (bottom right, as in the Godot build) while Isa approaches someone.</summary>
        private void DrawApproach()
        {
            string prompt = Stage != null ? Stage.ApproachPrompt : "";
            if (string.IsNullOrEmpty(prompt)) return;
            string where = Stage.Route != null ? Stage.Route.Place : "";
            string hint = Stage.IsNearDestination ? "E or Enter to talk" : "Click them, press Enter, or walk to the ring (WASD / arrows)";

            var box = new Rect(Screen.width - 330f, Screen.height - 132f, 306f, 108f);
            GUILayout.BeginArea(box, _panelStyle);
            if (!string.IsNullOrEmpty(where)) GUILayout.Label(where, _voiceStyle);
            if (GUILayout.Button(prompt, _focusStyle, GUILayout.Height(34f))) Stage.Approach();
            GUILayout.Label(hint, _quietStyle);
            GUILayout.EndArea();
        }

        private void DrawSetup()
        {
            EnsureLoaded();
            var setup = _setup;

            _scroll = GUILayout.BeginScrollView(_scroll);
            GUILayout.Label("THE COMMON DREAM  \u00B7  NIGHT ELEVEN", _voiceStyle);
            GUILayout.Label("Arrange Isa", _titleStyle);
            GUILayout.Label(
                "Six stats, six dice. Pick one die, then another, to swap them. That is Isa awake. In the dream every die turns over: d20 becomes d4, d12 becomes d6, d10 becomes d8.",
                _quietStyle);
            GUILayout.Space(6f);

            var stats = setup.Stats;
            for (int i = 0; i < stats.Count; i++)
            {
                string stat = stats[i];
                string mark = setup.Picked == stat ? "[picked] " : "";
                NavButton(
                    string.Format("{0}{1}:  d{2} awake  \u00B7  d{3} in the dream", mark, stat, setup.AwakeDie(stat), setup.DreamDie(stat)),
                    () => setup.Pick(stat));
                GUILayout.Label("   " + setup.StatCovers(stat), _quietStyle);
            }

            GUILayout.Space(4f);
            GUILayout.BeginHorizontal();
            for (int i = 0; i < IsaSetup.PresetNames.Length; i++)
            {
                string preset = IsaSetup.PresetNames[i];
                NavButton(preset, () => setup.ApplyPreset(preset, _shuffleRng));
            }
            GUILayout.EndHorizontal();

            GUILayout.Space(8f);
            GUILayout.Label("Strengths: pick two", _titleStyle);
            var names = setup.StrengthNames;
            for (int i = 0; i < names.Count; i++)
            {
                string k = names[i];
                string tick = setup.HasStrength(k) ? "\u2713 " : "    ";
                NavButton(tick + k + "  \u2014  " + setup.StrengthText(k), () => { setup.ToggleStrength(k); _beginHint = ""; });
            }

            GUILayout.Space(6f);
            GUILayout.Label(
                "Secret Hindrance: Cast Off Early. When the sirens started, you cast off with people still running for the gangway. You've told no one. Choosing a line that keeps it pays a Benny, up to 3. Telling it to someone awake outgrows it.",
                _voiceStyle);

            GUILayout.Space(6f);
            GUILayout.Label("Rules (Enter or Left/Right to change)", _quietStyle);
            for (int i = 0; i < IsaSetup.RuleOptions.Length; i++)
            {
                string key = IsaSetup.RuleOptions[i].Key;
                NavButton(setup.RuleLabel(key), () => setup.CycleRule(key, 1), d => setup.CycleRule(key, d));
            }
            GUILayout.EndScrollView();

            GUILayout.Space(8f);
            if (!string.IsNullOrEmpty(_beginHint)) GUILayout.Label(_beginHint, _voiceStyle);
            NavButton("Go down to the fire", TryBegin, null, false, GUILayout.Height(40f));
            GUILayout.Label("Keys: arrows or Tab to move, Enter or Space to press, 1 to 9 for numbered buttons. Gamepad: D-pad and A.", _quietStyle);
        }

        private void TryBegin()
        {
            if (!_setup.CanBegin)
            {
                _beginHint = _setup.Strengths.Count < 2 ? "Pick two strengths first." : "Each die must be used once.";
                return;
            }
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
                        int choice = i;
                        NavButton(label, () => OnChoice(choice), null, true);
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
                    NavButton("Continue to Days 12\u201314", BeginDays12To14, null, true, GUILayout.Height(36f));
                }
                NavButton("Play Again", ShowSetup, null, true, GUILayout.Height(34f));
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
                        int option = i;
                        NavButton(label, () => OnRollOption(option), null, true);
                    }
                }
                if (chk.TryGetValue("secretOpt", out object soObj) && soObj is Dictionary<string, object> so)
                {
                    NavButton("[Secret] " + so["t"], OnSecretOption, null, true);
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
                string spendKey = StoryJson.FormatValue(sp["k"]);
                NavButton(StoryJson.FormatValue(sp["t"]), () => OnSpend(spendKey), null, true);
            }

            GUILayout.Space(6f);
            NavButton("Accept Result (" + res.ToUpperInvariant() + ")", OnAcceptRoll, null, true, GUILayout.Height(34f));
        }

        private void DrawProgress(Dictionary<string, object> prog)
        {
            if (prog == null) return;
            GUILayout.Label("PROGRESS ROLL: " + prog["name"] + " (" + prog["boxes"] + " boxes)", _titleStyle);
            if (_pendingProgress == null)
            {
                NavButton("Roll Challenge Dice", OnProgressRoll, null, true, GUILayout.Height(36f));
                return;
            }
            string finalRes = StoryJson.FormatValue(_pendingProgress["final"]);
            GUILayout.Label(
                string.Format("{0} boxes vs {1} & {2}  ->  {3}",
                    _pendingProgress["boxes"], _pendingProgress["c1"], _pendingProgress["c2"], finalRes.ToUpperInvariant()),
                _voiceStyle);
            NavButton("Accept Progress Result", OnAcceptProgress, null, true, GUILayout.Height(34f));
        }

        // ---------------------------------------------------------------- story actions (mouse, keys and gamepad share these)

        private bool CanAct
        {
            get { return !_inSetup && _state != null && _active != null && MenuShowing; }
        }

        private void OnChoice(int i)
        {
            if (!CanAct || _pendingRoll != null || _pendingProgress != null) return;
            var view = _state["view"] as Dictionary<string, object>;
            var choices = view != null ? view["choices"] as List<object> : null;
            if (choices == null || i < 0 || i >= choices.Count) return;
            _active.Choose(_state, i);
            _scroll = Vector2.zero;
            SyncAfterStep();
        }

        private void OnRollOption(int i)
        {
            if (!CanAct || _pendingRoll != null) return;
            _pendingRoll = _active.Roll(_state, i, _rng);
            _focus = 0;
        }

        private void OnSecretOption()
        {
            if (!CanAct || _pendingRoll != null) return;
            _active.ChooseSecret(_state);
            _scroll = Vector2.zero;
            SyncAfterStep();
        }

        private void OnSpend(string key)
        {
            if (!CanAct || _pendingRoll == null) return;
            _active.Spend(_state, _pendingRoll, key, _rng);
        }

        private void OnAcceptRoll()
        {
            if (!CanAct || _pendingRoll == null) return;
            var r = _pendingRoll;
            _pendingRoll = null;
            _active.Accept(_state, r);
            _scroll = Vector2.zero;
            SyncAfterStep();
        }

        private void OnProgressRoll()
        {
            if (!CanAct || _pendingProgress != null) return;
            _pendingProgress = _active.ProgressRoll(_state, _rng);
            _focus = 0;
        }

        private void OnAcceptProgress()
        {
            if (!CanAct || _pendingProgress == null) return;
            var p = _pendingProgress;
            _pendingProgress = null;
            _active.AcceptProgress(_state, p);
            _scroll = Vector2.zero;
            SyncAfterStep();
        }
    }
}
