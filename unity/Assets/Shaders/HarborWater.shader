Shader "CommonDream/HarborWater"
{
    Properties
    {
        _WaterColor ("Water Color", Color) = (0.065, 0.205, 0.225, 1.0)
        _LightX ("Lantern Reflection X", Float) = 4.8
        _Dawn ("Dawn Factor", Range(0, 1)) = 0.0
    }

    SubShader
    {
        Tags { "RenderType" = "Opaque" "RenderPipeline" = "UniversalPipeline" "Queue" = "Geometry" }

        Pass
        {
            Name "ForwardLit"
            Tags { "LightMode" = "UniversalForward" }

            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma multi_compile_fog

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

            CBUFFER_START(UnityPerMaterial)
                float4 _WaterColor;
                float _LightX;
                float _Dawn;
            CBUFFER_END

            struct Attributes
            {
                float4 positionOS : POSITION;
                float3 normalOS : NORMAL;
            };

            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                float3 positionWS : TEXCOORD0;
                float3 normalWS : TEXCOORD1;
                float fogFactor : TEXCOORD2;
            };

            Varyings vert(Attributes IN)
            {
                Varyings OUT;
                float3 posWS = TransformObjectToWorld(IN.positionOS.xyz);
                float t = _Time.y;
                posWS.y += 0.038 * sin(posWS.z * 2.6 + t) + 0.022 * sin(posWS.x * 3.7 + posWS.z * 1.9 - t * 1.3);
                OUT.positionWS = posWS;
                OUT.positionCS = TransformWorldToHClip(posWS);
                OUT.normalWS = float3(0.0, 1.0, 0.0);
                OUT.fogFactor = ComputeFogFactor(OUT.positionCS.z);
                return OUT;
            }

            half4 frag(Varyings IN) : SV_Target
            {
                float3 pos = IN.positionWS;
                float t = _Time.y;
                float eddy = sin(pos.x * 9.4 + sin(pos.z * 11.2 + t)) + sin(pos.z * 31.0 + pos.x * 3.0 - t * 0.8);
                float chop = sin(eddy * 1.1 + pos.z * 18.0 + 1.8 * sin(pos.x * 4.1 + t) + t * 1.7);
                float swell = sin(pos.z * 6.0 + sin(pos.x * 1.7 + t) - t);
                float glint = pow(max(0.0, chop * 0.5 + swell * 0.5), 3.0);
                float stripe = exp(-abs(pos.x - _LightX + 0.38 * swell + 0.2 * chop) * 1.5);
                float distant = exp(-abs(pos.x - 8.3 + 0.35 * chop) * 2.3);

                float3 albedo = _WaterColor.rgb * (0.8 + 0.12 * chop + 0.17 * swell);
                float3 emission = _WaterColor.rgb * (0.12 + _Dawn * 0.32 + glint * 0.62)
                                + float3(1.0, 0.45, 0.12) * (stripe + distant * 0.48) * (0.03 + glint * 0.58);

                SurfaceData surfaceData = (SurfaceData)0;
                surfaceData.albedo = albedo;
                surfaceData.emission = emission;
                surfaceData.alpha = 1.0;
                surfaceData.metallic = 0.0;
                surfaceData.smoothness = 0.31;
                surfaceData.occlusion = 1.0;

                InputData inputData = (InputData)0;
                inputData.positionWS = pos;
                inputData.normalWS = normalize(IN.normalWS);
                inputData.viewDirectionWS = GetWorldSpaceNormalizeViewDir(pos);
                inputData.fogCoord = IN.fogFactor;
                inputData.bakedGI = SampleSH(inputData.normalWS);
                inputData.normalizedScreenSpaceUV = GetNormalizedScreenSpaceUV(IN.positionCS);

                half4 col = UniversalFragmentPBR(inputData, surfaceData);
                col.rgb = MixFog(col.rgb, IN.fogFactor);
                return col;
            }
            ENDHLSL
        }
    }
}
