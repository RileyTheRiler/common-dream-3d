using System;
using System.IO;
using CommonDream.Unity;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;

namespace CommonDream.Editor
{
    /// <summary>
    /// Captures real GPU screenshots of NightEleven.unity (Quay) and Bakery.unity (Dream Bakery)
    /// for visual inspection on Tardis (RTX 5050 D3D12).
    /// </summary>
    public static class CommonDreamVisualVerify
    {
        public static void CaptureQuayShots()
        {
            string outDir = Environment.GetEnvironmentVariable("COMMON_DREAM_CAPTURE_DIR");
            if (string.IsNullOrEmpty(outDir))
                outDir = Path.Combine(Path.GetTempPath(), "common-dream-unity-captures");
            Directory.CreateDirectory(outDir);

            // 1. Fishmarket Quay across moods
            EditorSceneManager.OpenScene("Assets/Scenes/NightEleven.unity", OpenSceneMode.Single);
            var cam = Camera.main;
            var stage = UnityEngine.Object.FindFirstObjectByType<ShoreStage>();
            if (cam != null && stage != null)
            {
                stage.ApplyMood("moonlit_night", 0.0f, 0f);
                RenderToPng(cam, Path.Combine(outDir, "quay_night.png"));

                stage.ApplyMood("golden_hour", 1.0f, 0f);
                RenderToPng(cam, Path.Combine(outDir, "quay_dawn.png"));

                stage.ApplyMood("overcast_rain", 0.0f, 0f);
                RenderToPng(cam, Path.Combine(outDir, "quay_rain.png"));
            }

            // 2. Lamplight Dream Bakery
            if (File.Exists("Assets/Scenes/Bakery.unity"))
            {
                EditorSceneManager.OpenScene("Assets/Scenes/Bakery.unity", OpenSceneMode.Single);
                var bCam = Camera.main;
                if (bCam != null)
                    RenderToPng(bCam, Path.Combine(outDir, "bakery_lamplight.png"));
            }
        }

        private static void RenderToPng(Camera cam, string path)
        {
            const int width = 1280;
            const int height = 720;
            var rt = new RenderTexture(width, height, 24, RenderTextureFormat.ARGB32);
            var tex = new Texture2D(width, height, TextureFormat.RGB24, false);
            var prevTarget = cam.targetTexture;
            var prevActive = RenderTexture.active;
            try
            {
                cam.targetTexture = rt;
                cam.Render();
                RenderTexture.active = rt;
                tex.ReadPixels(new Rect(0, 0, width, height), 0, 0);
                tex.Apply();
                File.WriteAllBytes(path, tex.EncodeToPNG());
                Debug.Log("CommonDreamVisualVerify: wrote " + path);
            }
            finally
            {
                cam.targetTexture = prevTarget;
                RenderTexture.active = prevActive;
                UnityEngine.Object.DestroyImmediate(rt);
                UnityEngine.Object.DestroyImmediate(tex);
            }
        }
    }
}
