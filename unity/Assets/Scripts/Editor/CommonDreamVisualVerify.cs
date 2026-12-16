using System;
using System.IO;
using CommonDream.Unity;
using GameKit.Unity;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;

namespace CommonDream.Editor
{
    /// <summary>
    /// Captures real GPU screenshots of NightEleven.unity across moonlit night, dawn, and rain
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

            EditorSceneManager.OpenScene("Assets/Scenes/NightEleven.unity", OpenSceneMode.Single);
            var cam = Camera.main;
            var stage = UnityEngine.Object.FindFirstObjectByType<ShoreStage>();
            if (cam == null || stage == null)
            {
                Debug.LogError("CommonDreamVisualVerify: missing Main Camera or ShoreStage");
                EditorApplication.Exit(1);
                return;
            }

            const int width = 1280;
            const int height = 720;
            var rt = new RenderTexture(width, height, 24, RenderTextureFormat.ARGB32);
            var tex = new Texture2D(width, height, TextureFormat.RGB24, false);
            var prevTarget = cam.targetTexture;
            var prevActive = RenderTexture.active;

            try
            {
                cam.targetTexture = rt;
                CaptureOne(cam, stage, rt, tex, width, height, "moonlit_night", 0.0f, Path.Combine(outDir, "quay_night.png"));
                CaptureOne(cam, stage, rt, tex, width, height, "golden_hour", 1.0f, Path.Combine(outDir, "quay_dawn.png"));
                CaptureOne(cam, stage, rt, tex, width, height, "overcast_rain", 0.0f, Path.Combine(outDir, "quay_rain.png"));
            }
            finally
            {
                cam.targetTexture = prevTarget;
                RenderTexture.active = prevActive;
                UnityEngine.Object.DestroyImmediate(rt);
                UnityEngine.Object.DestroyImmediate(tex);
            }
        }

        private static void CaptureOne(
            Camera cam, ShoreStage stage, RenderTexture rt, Texture2D tex, int w, int h,
            string mood, float dawn, string path)
        {
            stage.ApplyMood(mood, dawn, 0f);
            cam.Render();
            RenderTexture.active = rt;
            tex.ReadPixels(new Rect(0, 0, w, h), 0, 0);
            tex.Apply();
            File.WriteAllBytes(path, tex.EncodeToPNG());
            Debug.Log("CommonDreamVisualVerify: wrote " + path);
        }
    }
}
