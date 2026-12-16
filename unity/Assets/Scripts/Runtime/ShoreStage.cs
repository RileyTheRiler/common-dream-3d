using System;
using System.Collections.Generic;
using GameKit.Unity;
using UnityEngine;
#if ENABLE_INPUT_SYSTEM
using UnityEngine.InputSystem;
#endif

namespace CommonDream.Unity
{
    /// <summary>
    /// Live 3D Fishmarket Quay backdrop synchronized to Night Eleven's story state:
    /// drives Isa via GameKit WalkArea + CameraMoves, blends MoodPresets + HarborWater dawn factor,
    /// flickers harbor lanterns, and highlights active cast members.
    /// </summary>
    public sealed class ShoreStage : MonoBehaviour
    {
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

        private float[] _baseLanternIntensities;
        private string _currentMood = "moonlit_night";

        private void Start()
        {
            if (LanternLights != null && LanternLights.Length > 0)
            {
                _baseLanternIntensities = new float[LanternLights.Length];
                for (int i = 0; i < LanternLights.Length; i++)
                    _baseLanternIntensities[i] = LanternLights[i] != null ? LanternLights[i].intensity : 2.5f;
            }
            ApplyMood("moonlit_night", 0f, 0f);
        }

        public void ApplyMood(string moodName, float dawnFactor, float blendSeconds = 1.2f)
        {
            _currentMood = moodName;
            if (Mood != null) Mood.BlendTo(moodName, blendSeconds);
            if (HarborWaterMaterial != null && HarborWaterMaterial.HasProperty("_Dawn"))
                HarborWaterMaterial.SetFloat("_Dawn", dawnFactor);
        }

        public void SyncStoryState(Dictionary<string, object> state)
        {
            if (state == null) return;
            bool dreaming = state.TryGetValue("dreaming", out object dObj) && dObj is bool && (bool)dObj;
            string node = state.TryGetValue("node", out object nObj) && nObj != null ? nObj.ToString() : "";

            bool isMorning = node.IndexOf("dawn", StringComparison.OrdinalIgnoreCase) >= 0 ||
                             node.IndexOf("morning", StringComparison.OrdinalIgnoreCase) >= 0 ||
                             node == "aloud" || node == "whatsaid" || node == "asked" || node == "turning";

            if (isMorning) ApplyMood("golden_hour", 1f, 1.2f);
            else if (dreaming) ApplyMood("moonlit_night", 0.15f, 1.2f);
            else ApplyMood("overcast_rain", 0.0f, 1.2f);

            // Keep core quay cast visible; subtle spotlighting could expand per room later
            if (Delphine != null) Delphine.SetActive(true);
            if (Bram != null) Bram.SetActive(true);
            if (Ilse != null) Ilse.SetActive(true);
            if (June != null) June.SetActive(true);
            if (Tomas != null) Tomas.SetActive(true);
        }

        public string CurrentMood { get { return _currentMood; } }

        private void Update()
        {
            // Subtle warm lantern flicker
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

            if (!MovementEnabled || WalkArea == null || Isa == null) return;

            if (WasPrimaryClickPressed())
            {
                var cam = Camera.main;
                if (cam != null)
                {
                    Vector2 pos = GetPointerPosition();
                    // Only walk-click when not clicking inside the right-hand story panel
                    if (pos.x < Screen.width * 0.56f)
                    {
                        Ray ray = cam.ScreenPointToRay(pos);
                        RaycastHit hit;
                        if (Physics.Raycast(ray, out hit, 120f) && hit.collider.name == "QuayDeck")
                            WalkArea.PlanTo(Isa.position, hit.point);
                    }
                }
            }

            WalkArea.MoveActor(Isa, GetMoveInput(), Time.deltaTime);

            if (CameraRig != null)
                CameraMoves.Follow(CameraRig, Isa.position + new Vector3(0.8f, 1.15f, 0.5f), CameraOffset, Time.deltaTime, 1.8f, 8.9f);
        }

        private static bool WasPrimaryClickPressed()
        {
#if ENABLE_INPUT_SYSTEM
            return Mouse.current != null && Mouse.current.leftButton.wasPressedThisFrame;
#else
            return Input.GetMouseButtonDown(0);
#endif
        }

        private static Vector2 GetPointerPosition()
        {
#if ENABLE_INPUT_SYSTEM
            return Mouse.current != null ? Mouse.current.position.ReadValue() : Vector2.zero;
#else
            return Input.mousePosition;
#endif
        }

        private static Vector2 GetMoveInput()
        {
            float x = 0f;
            float y = 0f;
#if ENABLE_INPUT_SYSTEM
            var kb = Keyboard.current;
            if (kb != null)
            {
                if (kb.aKey.isPressed || kb.leftArrowKey.isPressed) x -= 1f;
                if (kb.dKey.isPressed || kb.rightArrowKey.isPressed) x += 1f;
                if (kb.sKey.isPressed || kb.downArrowKey.isPressed) y -= 1f;
                if (kb.wKey.isPressed || kb.upArrowKey.isPressed) y += 1f;
            }
#else
            x = Input.GetAxisRaw("Horizontal");
            y = Input.GetAxisRaw("Vertical");
#endif
            return new Vector2(x, y);
        }
    }
}
