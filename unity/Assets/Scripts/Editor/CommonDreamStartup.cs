using System.IO;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.SceneManagement;

namespace CommonDream.Editor
{
    /// <summary>
    /// Opens Assets/Scenes/NightEleven.unity automatically when the Unity Editor launches
    /// onto a blank untitled scene, so pressing Play immediately runs the game.
    /// </summary>
    [InitializeOnLoad]
    public static class CommonDreamStartup
    {
        private const string DefaultScenePath = "Assets/Scenes/NightEleven.unity";
        private const string SessionKey = "CommonDream_AutoOpenedDefaultScene";

        static CommonDreamStartup()
        {
            if (Application.isBatchMode) return;
            if (SessionState.GetBool(SessionKey, false)) return;

            EditorApplication.delayCall += TryOpenDefaultScene;
        }

        private static void TryOpenDefaultScene()
        {
            if (Application.isBatchMode || EditorApplication.isPlayingOrWillChangePlaymode) return;
            SessionState.SetBool(SessionKey, true);

            Scene active = SceneManager.GetActiveScene();
            if (!string.IsNullOrEmpty(active.path)) return;
            if (active.isDirty) return;
            if (!File.Exists(DefaultScenePath)) return;

            EditorSceneManager.OpenScene(DefaultScenePath, OpenSceneMode.Single);
        }
    }
}
