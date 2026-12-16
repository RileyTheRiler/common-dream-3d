using UnityEditor;
using UnityEngine;

namespace CommonDream.Editor
{
    public sealed class LamplightTextureImport : AssetPostprocessor
    {
        void OnPreprocessTexture()
        {
            if (!assetPath.StartsWith("Assets/Resources/UI/")) return;
            var texture = (TextureImporter)assetImporter;
            // Preserve the painted type and exact 8 px corners of the 24 px frames.
            texture.textureType = TextureImporterType.Default;
            texture.npotScale = TextureImporterNPOTScale.None;
            texture.textureCompression = TextureImporterCompression.Uncompressed;
            texture.mipmapEnabled = false;
            texture.wrapMode = TextureWrapMode.Clamp;
            texture.filterMode = FilterMode.Bilinear;
            texture.alphaIsTransparency = true;
        }
    }
}
