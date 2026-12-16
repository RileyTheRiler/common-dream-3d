using UnityEditor;
using UnityEngine;

namespace CommonDream.Editor
{
    /// <summary>
    /// Automatically configures CC0 PBR textures under Assets/Art/Textures/PBR/
    /// (*_nor_gl_* as NormalMap, *_arm_* as linear ORM, repeat wrap, high anisotropy)
    /// without hand-editing .meta files.
    /// </summary>
    public sealed class PbrTextureImportPreset : AssetPostprocessor
    {
        private void OnPreprocessTexture()
        {
            if (string.IsNullOrEmpty(assetPath) || !assetPath.StartsWith("Assets/Art/Textures/PBR/"))
                return;

            var importer = (TextureImporter)assetImporter;
            importer.wrapMode = TextureWrapMode.Repeat;
            importer.anisoLevel = 8;
            importer.mipmapEnabled = true;

            string lower = assetPath.ToLowerInvariant();
            if (lower.Contains("_nor_gl_") || lower.Contains("_normal"))
            {
                importer.textureType = TextureImporterType.NormalMap;
                importer.sRGBTexture = false;
            }
            else if (lower.Contains("_arm_") || lower.Contains("_orm_"))
            {
                importer.textureType = TextureImporterType.Default;
                importer.sRGBTexture = false;
            }
            else
            {
                importer.textureType = TextureImporterType.Default;
                importer.sRGBTexture = true;
            }
        }
    }
}
