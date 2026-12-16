using System;
using System.Collections.Generic;
using CommonDream.Story;
using GameKit.Unity;
using UnityEngine;

namespace CommonDream.Unity
{
    /// <summary>
    /// Live 3D backdrop synchronized to Night Eleven's story state: blends MoodPresets + HarborWater dawn,
    /// flickers lanterns, routes each story node to its place (StageRouting), and runs the Godot build's
    /// walk-to-NPC step: an approach prompt and ring, click a person or the prompt to walk there, E (or
    /// arriving on a planned walk) opens the conversation, which is framed with a two-shot.
    /// </summary>
    public sealed class ShoreStage : MonoBehaviour
    {
        public enum StagePhase { Roaming, Approaching, Talking }

        public WalkArea WalkArea;
        public Transform Isa;
        public Transform CameraRig;
        public MoodPresets Mood;
        public Material HarborWaterMaterial;
        public Light[] LanternLights;

        public GameObject Delphine;
        public GameObject Bram;
        public GameObject Ilse;
        public GameObject June;
        public GameObject Tomas;

        public Vector3 CameraOffset = new Vector3(-2.6f, 3.2f, -6.4f);
        public bool MovementEnabled = true;
        /// <summary>False while a menu is using the arrow keys (WASD and the stick still walk).</summary>
        public bool ArrowsWalk = true;

        /// <summary>How close Isa must be to the approach spot to talk (Godot: 0.94).</summary>
        public float TalkRadius = 0.94f;
        /// <summary>How far from the person Isa stops.</summary>
        public float StandOff = 0.85f;

        /// <summary>Raised when Isa reaches the person (or E is pressed close by) and the story panel should open.</summary>
        public event Action ConversationRequested;

        public StageRouter Router
        {
            get
            {
                EnsureInit();
                return _router;
            }
        }
        public StageRoute Route { get; private set; }
        public StagePhase Phase { get; private set; }
        public Vector3 Destination { get; private set; }
        public Transform FocusTarget { get; private set; }
        public bool HasRoute { get { return Route != null && Route.HasLocation; } }

        private float[] _baseLanternIntensities;
        private string _currentMood = "moonlit_night";
        private readonly Dictionary<string, Transform> _cast = new Dictionary<string, Transform>(StringComparer.OrdinalIgnoreCase);
        private GameObject _marker;
        private bool _walkingToSpot;
        private StageRouter _router;

        private void Awake()
        {
            EnsureInit();
        }

        /// <summary>Lazy so EditMode tests (where Awake does not run) can drive the stage directly.</summary>
        private void EnsureInit()
        {
            if (_router != null) return;
            _router = new StageRouter(gameObject.scene.name);
            RegisterCast();
        }

        private void Start()
        {
            if (LanternLights != null && LanternLights.Length > 0)
            {
                _baseLanternIntensities = new float[LanternLights.Length];
                for (int i = 0; i < LanternLights.Length; i++)
                    _baseLanternIntensities[i] = LanternLights[i] != null ? LanternLights[i].intensity : 2.5f;
            }
            // A story carried in from the other scene may already have set the mood.
            if (Route == null) ApplyMood("moonlit_night", 0f, 0f);
        }

        // ---------------------------------------------------------------- cast

        private void RegisterCast()
        {
            AddCast("Delphine", Delphine);
            AddCast("Bram", Bram);
            AddCast("Ilse", Ilse);
            AddCast("June", June);
            AddCast("Tomas", Tomas);
        }

        private void AddCast(string name, GameObject go)
        {
            if (go == null) return;
            _cast[name] = go.transform;
            EnsureClickCollider(go);
        }

        /// <summary>Gives a cast member a trigger capsule so a click on them can be raycast.</summary>
        private static void EnsureClickCollider(GameObject go)
        {
            if (go.GetComponentInChildren<Collider>() != null) return;
            var cap = go.AddComponent<CapsuleCollider>();
            cap.center = new Vector3(0f, 0.9f, 0f);
            cap.height = 1.8f;
            cap.radius = 0.35f;
            cap.isTrigger = true;
        }

        /// <summary>A cast member or named scene object (e.g. TheLinnet), or null when the scene lacks it.</summary>
        public Transform FindCast(string name)
        {
            if (string.IsNullOrEmpty(name)) return null;
            EnsureInit();
            Transform t;
            if (_cast.TryGetValue(name, out t) && t != null) return t;
            var go = GameObject.Find(name);
            if (go == null) return null;
            if (go.transform != Isa) EnsureClickCollider(go);
            _cast[name] = go.transform;
            return go.transform;
        }

        // ---------------------------------------------------------------- mood

        public void ApplyMood(string moodName, float dawnFactor, float blendSeconds = 1.2f)
        {
            _currentMood = moodName;
            if (Mood != null) Mood.BlendTo(moodName, blendSeconds);
            if (HarborWaterMaterial != null && HarborWaterMaterial.HasProperty("_Dawn"))
                HarborWaterMaterial.SetFloat("_Dawn", dawnFactor);
        }

        public string CurrentMood { get { return _currentMood; } }

        // ---------------------------------------------------------------- story sync

        /// <summary>
        /// Applies mood for the state and routes its node. Returns the step so the UI can change scene;
        /// otherwise the stage starts a new approach (new place) or keeps the conversation open.
        /// </summary>
        public StageStep SyncStoryState(Dictionary<string, object> state, bool arc = false)
        {
            if (state == null) return null;
            object dObj, nObj, cObj, eObj;
            bool dreaming = state.TryGetValue("dreaming", out dObj) && dObj is bool && (bool)dObj;
            string node = state.TryGetValue("node", out nObj) && nObj != null ? nObj.ToString() : "";
            string caller = state.TryGetValue("caller", out cObj) && cObj != null ? cObj.ToString() : "";
            bool ended = state.TryGetValue("ending", out eObj) && eObj != null;

            bool isMorning = node.IndexOf("dawn", StringComparison.OrdinalIgnoreCase) >= 0 ||
                             node.IndexOf("morning", StringComparison.OrdinalIgnoreCase) >= 0 ||
                             node == "aloud" || node == "whatsaid" || node == "asked" || node == "turning";

            if (isMorning) ApplyMood("golden_hour", 1f, 1.2f);
            else if (dreaming) ApplyMood("moonlit_night", 0.15f, 1.2f);
            else ApplyMood("overcast_rain", 0.0f, 1.2f);

            foreach (var kv in _cast)
                if (kv.Value != null && kv.Value != Isa) kv.Value.gameObject.SetActive(true);

            var step = Router.Advance(node, arc, caller, ended);
            if (step.ChangeScene) return step;

            Route = step.Route;
            if (!step.Route.HasLocation)
            {
                EndApproach();
                Phase = StagePhase.Talking;
            }
            else if (step.NewPlace)
            {
                BeginApproach(step.Route);
            }
            else if (Phase == StagePhase.Talking)
            {
                FocusTarget = FindCast(step.Route.Focus);
                FrameConversation();
            }
            return step;
        }

        /// <summary>Forget the current place (new game, loaded save, or a scene carried in).</summary>
        public void ResetRoute()
        {
            Router.Reset();
            Route = null;
            EndApproach();
            Phase = StagePhase.Roaming;
        }

        private void BeginApproach(StageRoute route)
        {
            FocusTarget = FindCast(route.Focus);
            Transform target = FocusTarget != null ? FocusTarget : FindCast(route.Anchor);
            Vector3 isaPos = Isa != null ? Isa.position : Vector3.zero;
            Destination = target != null && WalkArea != null
                ? FindApproachSpot(WalkArea, isaPos, target.position, StandOff)
                : isaPos;
            StopWalking();

            Phase = StagePhase.Approaching;
            _walkingToSpot = false;
            ShowMarker(Destination);

            if (route.AutoArrive || target == null)
            {
                if (Isa != null && target != null) Isa.position = new Vector3(Destination.x, Isa.position.y, Destination.z);
                StartConversation(true);
            }
        }

        /// <summary>Drops any planned path (FindApproachSpot plans test routes on the shared WalkArea).</summary>
        private void StopWalking()
        {
            _walkingToSpot = false;
            if (WalkArea != null && Isa != null) WalkArea.PlanTo(Isa.position, Isa.position);
        }

        private void EndApproach()
        {
            _walkingToSpot = false;
            if (_marker != null) _marker.SetActive(false);
        }

        /// <summary>Walk prompt for the HUD, or "" when no approach is waiting.</summary>
        public string ApproachPrompt
        {
            get
            {
                if (Phase != StagePhase.Approaching || Route == null) return "";
                return IsNearDestination ? "Talk (E)" : Route.Prompt;
            }
        }

        public bool IsNearDestination
        {
            get
            {
                if (Isa == null) return true;
                Vector3 d = Isa.position - Destination;
                d.y = 0f;
                return d.magnitude <= TalkRadius;
            }
        }

        /// <summary>The prompt's action: talk when close, otherwise walk to the person.</summary>
        public void Approach()
        {
            if (Phase != StagePhase.Approaching) return;
            if (IsNearDestination)
            {
                StartConversation(false);
                return;
            }
            if (WalkArea != null && Isa != null && WalkArea.PlanTo(Isa.position, Destination))
                _walkingToSpot = true;
            else
                StartConversation(true);
        }

        /// <summary>Opens the conversation when Isa is close enough (or when forced by auto-arrive).</summary>
        public bool StartConversation(bool force)
        {
            if (Phase == StagePhase.Talking) return true;
            if (!force && !IsNearDestination) return false;
            Phase = StagePhase.Talking;
            EndApproach();
            FrameConversation();
            var handler = ConversationRequested;
            if (handler != null) handler();
            return true;
        }

        private void FrameConversation()
        {
            if (Isa == null) return;
            Vector3 isaPos = Isa.position;
            if (FocusTarget != null)
            {
                Vector3 toFocus = FocusTarget.position - isaPos;
                toFocus.y = 0f;
                if (toFocus.sqrMagnitude > 0.0001f)
                {
                    Isa.rotation = Quaternion.LookRotation(toFocus.normalized, Vector3.up);
                    FocusTarget.rotation = Quaternion.LookRotation(-toFocus.normalized, Vector3.up);
                }
            }
            if (CameraRig == null) return;
            Vector3 at = (FocusTarget != null ? (isaPos + FocusTarget.position) * 0.5f : isaPos) + Vector3.up * 1.1f;
            float pull = ShotPull(Route != null ? Route.Shot : "exterior");
            CameraMoves.Shot(CameraRig, at + CameraOffset * pull, at);
        }

        /// <summary>How far the conversation shot sits compared with the walking camera.</summary>
        public static float ShotPull(string shot)
        {
            switch (shot)
            {
                case "interior": return 0.5f;
                case "tea": return 0.42f;
                case "bedrolls": return 0.55f;
                default: return 0.62f;
            }
        }

        /// <summary>
        /// A clear spot about standOff from target, reachable from 'from'. Tries the straight line from the
        /// target back toward Isa first, then a ring of directions at growing radii, nearest to Isa first.
        /// Falls back to 'from' when nothing near the target is open.
        /// </summary>
        public static Vector3 FindApproachSpot(WalkArea area, Vector3 from, Vector3 target, float standOff)
        {
            from.y = 0f;
            target.y = 0f;
            Vector3 back = from - target;
            if (back.sqrMagnitude < 0.0001f) back = Vector3.back;
            back.Normalize();

            Vector3 first = ClampInto(area, target + back * standOff);
            if (area.Clear(first) && area.PlanTo(from, first)) return first;

            float[] radii = { standOff, standOff * 1.35f, standOff * 1.8f, standOff * 2.5f, standOff * 3.5f };
            for (int r = 0; r < radii.Length; r++)
            {
                Vector3 best = Vector3.zero;
                float bestDist = float.MaxValue;
                for (int i = 0; i < 16; i++)
                {
                    float a = i * Mathf.PI / 8f;
                    Vector3 p = ClampInto(area, target + new Vector3(Mathf.Cos(a), 0f, Mathf.Sin(a)) * radii[r]);
                    if (!area.Clear(p)) continue;
                    float d = (p - from).sqrMagnitude;
                    if (d < bestDist && area.PlanTo(from, p))
                    {
                        best = p;
                        bestDist = d;
                    }
                }
                if (bestDist < float.MaxValue) return best;
            }
            return from;
        }

        private static Vector3 ClampInto(WalkArea area, Vector3 p)
        {
            Rect l = area.Limits;
            const float pad = 0.25f;
            p.x = Mathf.Clamp(p.x, l.xMin + pad, l.xMax - pad);
            p.z = Mathf.Clamp(p.z, l.yMin + pad, l.yMax - pad);
            p.y = 0f;
            return p;
        }

        private void ShowMarker(Vector3 at)
        {
            if (_marker == null)
            {
                _marker = GameObject.CreatePrimitive(PrimitiveType.Cylinder);
                _marker.name = "ApproachRing";
                var col = _marker.GetComponent<Collider>();
                if (col != null)
                {
                    if (Application.isPlaying) Destroy(col);
                    else DestroyImmediate(col);
                }
                _marker.transform.localScale = new Vector3(0.75f, 0.01f, 0.75f);
            }
            _marker.transform.position = new Vector3(at.x, 0.03f, at.z);
            _marker.SetActive(true);
        }

        // ---------------------------------------------------------------- per frame

        private void Update()
        {
            if (LanternLights != null && _baseLanternIntensities != null)
            {
                float t = Time.time;
                for (int i = 0; i < LanternLights.Length; i++)
                {
                    if (LanternLights[i] == null) continue;
                    float wave = Mathf.Sin(t * 4.3f + i * 1.9f) * 0.06f + Mathf.Sin(t * 9.7f + i) * 0.03f;
                    LanternLights[i].intensity = _baseLanternIntensities[i] * (1f + wave);
                }
            }

            if (_marker != null && _marker.activeSelf)
            {
                float s = 0.75f * (1f + 0.045f * Mathf.Sin(Time.time * 3f));
                _marker.transform.localScale = new Vector3(s, 0.01f, s);
            }

            if (Phase == StagePhase.Talking || !MovementEnabled || WalkArea == null || Isa == null) return;

            if (PlayInput.PrimaryClick())
                HandleClick(PlayInput.Pointer());

            if (Phase == StagePhase.Approaching && PlayInput.Talk())
                StartConversation(false);

            Vector2 move = PlayInput.Move(ArrowsWalk);
            if (move.sqrMagnitude > 0.001f) _walkingToSpot = false;
            bool stillWalking = WalkArea.MoveActor(Isa, move, Time.deltaTime);

            // Arriving on a planned walk opens the conversation, as in the Godot build.
            if (Phase == StagePhase.Approaching && _walkingToSpot && !stillWalking && WalkArea.Path.Count == 0)
            {
                _walkingToSpot = false;
                StartConversation(false);
            }

            if (CameraRig != null && Phase != StagePhase.Talking)
                CameraMoves.Follow(CameraRig, Isa.position + new Vector3(0.8f, 1.15f, 0.5f), CameraOffset, Time.deltaTime, 1.8f, 8.9f);
        }

        private void HandleClick(Vector2 pos)
        {
            // Ignore clicks on the right-hand story panel.
            if (pos.x >= Screen.width * 0.56f) return;
            var cam = Camera.main;
            if (cam == null) return;
            Ray ray = cam.ScreenPointToRay(pos);
            var hits = Physics.RaycastAll(ray, 120f, ~0, QueryTriggerInteraction.Collide);
            if (hits.Length == 0) return;
            Array.Sort(hits, (a, b) => a.distance.CompareTo(b.distance));

            for (int i = 0; i < hits.Length; i++)
            {
                Transform hit = hits[i].collider.transform;
                if (Phase == StagePhase.Approaching && IsTarget(hit))
                {
                    Approach();
                    return;
                }
                if (hit.name == "QuayDeck")
                {
                    _walkingToSpot = false;
                    WalkArea.PlanTo(Isa.position, hits[i].point);
                    return;
                }
            }
        }

        private bool IsTarget(Transform hit)
        {
            Transform target = FocusTarget != null ? FocusTarget : (Route != null ? FindCast(Route.Anchor) : null);
            return target != null && (hit == target || hit.IsChildOf(target));
        }
    }
}
