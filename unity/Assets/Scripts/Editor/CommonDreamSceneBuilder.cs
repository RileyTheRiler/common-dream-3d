using System.IO;
using CommonDream.Unity;
using GameKit.Unity;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;

namespace CommonDream.Editor
{
    /// <summary>
    /// Builds Assets/Scenes/NightEleven.unity (Fishmarket Quay) and Assets/Scenes/Bakery.unity (Lamplight Dream Bakery)
    /// 100% from C# code so AI workflows never hand-edit .unity YAML.
    /// </summary>
    public static class CommonDreamSceneBuilder
    {
        [MenuItem("Common Dream/Build All Scenes")]
        public static void BuildAllScenes()
        {
            BuildNightElevenScene();
            BuildBakeryScene();
            EditorBuildSettings.scenes = new[]
            {
                new EditorBuildSettingsScene("Assets/Scenes/NightEleven.unity", true),
                new EditorBuildSettingsScene("Assets/Scenes/Bakery.unity", true)
            };
            AssetDatabase.SaveAssets();
            AssetDatabase.Refresh();
            Debug.Log("CommonDreamSceneBuilder: built NightEleven.unity and Bakery.unity");
        }

        [MenuItem("Common Dream/Build Night Eleven Scene")]
        public static void BuildNightElevenScene()
        {
            var scene = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);

            var lib = new MaterialLibrary();
            Material quayMat = SaveMaterial("Assets/Materials/QuayWetStone.mat", TuneWetQuay(LoadPbr(lib, "wet_stone", "cobblestone_floor_04", 0.45f, "#b6babf", 0.95f)));
            Material seawallMat = SaveMaterial("Assets/Materials/QuaySeawall.mat", LoadPbr(lib, "stone", "cobblestone_floor_04", 0.42f, "#96999c", 0.85f));
            Material timberMat = SaveMaterial("Assets/Materials/QuayTimber.mat", LoadPbr(lib, "wood", "weathered_brown_planks", 0.55f, "#bda896", 0.85f));
            Material shedMat = SaveMaterial("Assets/Materials/NetShedWall.mat", LoadPbr(lib, "wood", "weathered_brown_planks", 0.48f, "#99887a", 0.80f));
            Material headlandMat = SaveMaterial("Assets/Materials/Headland.mat", TuneColor(lib.Get("stone"), "#1b2e33"));
            Material boatHullMat = SaveMaterial("Assets/Materials/LinnetHull.mat", LoadPbr(lib, "wood", "weathered_brown_planks", 0.60f, "#7c9aa0", 0.75f));
            Material ironMat = SaveMaterial("Assets/Materials/HarborIron.mat", TuneColor(lib.Get("metal"), "#2d3238"));
            Material foliageMat = SaveMaterial("Assets/Materials/CoastalGrass.mat", lib.Get("foliage"));
            Material lampCoreMat = SaveMaterial("Assets/Materials/LampCore.mat", CreateWarmAmberLamp(1.55f));
            Material doorGlowMat = SaveMaterial("Assets/Materials/DoorAmberGlow.mat", CreateWarmAmberLamp(1.05f));

            Shader waterShader = Shader.Find("CommonDream/HarborWater") ?? Shader.Find("Universal Render Pipeline/Lit");
            var waterMatInst = new Material(waterShader);
            if (waterMatInst.HasProperty("_WaterColor")) waterMatInst.SetColor("_WaterColor", new Color(0.065f, 0.205f, 0.225f, 1f));
            if (waterMatInst.HasProperty("_LightX")) waterMatInst.SetFloat("_LightX", 3.6f);
            if (waterMatInst.HasProperty("_Dawn")) waterMatInst.SetFloat("_Dawn", 0f);
            Material waterMat = SaveMaterial("Assets/Materials/HarborWater.mat", waterMatInst);

            var moodGo = new GameObject("MoodPresets");
            var mood = moodGo.AddComponent<MoodPresets>();
            mood.InitialPreset = "moonlit_night";
            mood.EnsureRig();
            mood.BlendTo("moonlit_night", 0f);

            var camGo = new GameObject("Main Camera");
            camGo.tag = "MainCamera";
            var cam = camGo.AddComponent<Camera>();
            cam.fieldOfView = 45f;
            cam.clearFlags = CameraClearFlags.Skybox;
            var urpCam = camGo.AddComponent<UniversalAdditionalCameraData>();
            urpCam.renderPostProcessing = true;
            CameraMoves.Shot(camGo.transform, new Vector3(-2.3f, 2.45f, -7.6f), new Vector3(0.55f, 1.15f, 0.6f));
            camGo.AddComponent<AudioListener>();

            var water = GameObject.CreatePrimitive(PrimitiveType.Plane);
            water.name = "HarborWater";
            water.transform.position = new Vector3(12f, -0.85f, 6f);
            water.transform.localScale = new Vector3(18f, 1f, 18f);
            Object.DestroyImmediate(water.GetComponent<Collider>());
            ApplyMaterial(water, waterMat);

            var headlands = new GameObject("Headlands");
            Vector3[] ridgePos =
            {
                new Vector3(-24f, -1.6f, 44f),
                new Vector3(0f, -1.3f, 48f),
                new Vector3(26f, -1.5f, 45f),
                new Vector3(48f, -1.8f, 34f)
            };
            Vector3[] ridgeScale =
            {
                new Vector3(38f, 5.2f, 20f),
                new Vector3(44f, 6.4f, 22f),
                new Vector3(40f, 5.4f, 20f),
                new Vector3(32f, 4.4f, 18f)
            };
            for (int i = 0; i < ridgePos.Length; i++)
            {
                var h = GameObject.CreatePrimitive(PrimitiveType.Sphere);
                h.name = "Headland_" + i;
                h.transform.SetParent(headlands.transform, false);
                h.transform.position = ridgePos[i];
                h.transform.localScale = ridgeScale[i];
                Object.DestroyImmediate(h.GetComponent<Collider>());
                ApplyMaterial(h, headlandMat);
            }

            var quayRoot = new GameObject("FishmarketQuay");
            var quayDeck = GameObject.CreatePrimitive(PrimitiveType.Plane);
            quayDeck.name = "QuayDeck";
            quayDeck.transform.SetParent(quayRoot.transform, false);
            quayDeck.transform.position = new Vector3(-2.0f, 0f, 0f);
            quayDeck.transform.localScale = new Vector3(0.9f, 1f, 2.2f);
            ApplyMaterial(quayDeck, quayMat);

            var seawall = GameObject.CreatePrimitive(PrimitiveType.Cube);
            seawall.name = "Seawall";
            seawall.transform.SetParent(quayRoot.transform, false);
            seawall.transform.position = new Vector3(-2.0f, -0.58f, 0f);
            seawall.transform.localScale = new Vector3(9.1f, 1.12f, 22.1f);
            ApplyMaterial(seawall, seawallMat);

            float[] pilingZ = { -6.5f, -2.5f, 1.5f, 5.5f, 9.0f };
            for (int i = 0; i < pilingZ.Length; i++)
            {
                var post = GameObject.CreatePrimitive(PrimitiveType.Cylinder);
                post.name = "Bollard_" + i;
                post.transform.SetParent(quayRoot.transform, false);
                post.transform.position = new Vector3(2.25f, 0.35f, pilingZ[i]);
                post.transform.localScale = new Vector3(0.28f, 0.55f, 0.28f);
                ApplyMaterial(post, timberMat);
            }

            var shed = new GameObject("NetShed");
            shed.transform.SetParent(quayRoot.transform, false);
            var shedBody = GameObject.CreatePrimitive(PrimitiveType.Cube);
            shedBody.name = "ShedBody";
            shedBody.transform.SetParent(shed.transform, false);
            shedBody.transform.position = new Vector3(-5.2f, 1.45f, 3.2f);
            shedBody.transform.localScale = new Vector3(3.4f, 2.9f, 5.6f);
            ApplyMaterial(shedBody, shedMat);

            var shedRoof = GameObject.CreatePrimitive(PrimitiveType.Cube);
            shedRoof.name = "ShedRoof";
            shedRoof.transform.SetParent(shed.transform, false);
            shedRoof.transform.position = new Vector3(-5.1f, 3.05f, 3.2f);
            shedRoof.transform.localScale = new Vector3(4.0f, 0.28f, 6.1f);
            shedRoof.transform.rotation = Quaternion.Euler(0f, 0f, -8f);
            ApplyMaterial(shedRoof, timberMat);

            var doorway = GameObject.CreatePrimitive(PrimitiveType.Quad);
            doorway.name = "ShedDoorGlow";
            doorway.transform.SetParent(shed.transform, false);
            doorway.transform.position = new Vector3(-3.48f, 1.05f, 2.2f);
            doorway.transform.rotation = Quaternion.Euler(0f, -90f, 0f);
            doorway.transform.localScale = new Vector3(0.95f, 2.0f, 1f);
            Object.DestroyImmediate(doorway.GetComponent<Collider>());
            ApplyMaterial(doorway, doorGlowMat);

            var linnet = new GameObject("TheLinnet");
            linnet.transform.position = new Vector3(4.65f, -0.52f, 1.4f);
            var hull = GameObject.CreatePrimitive(PrimitiveType.Cube);
            hull.name = "Hull";
            hull.transform.SetParent(linnet.transform, false);
            hull.transform.localScale = new Vector3(2.2f, 0.95f, 5.4f);
            ApplyMaterial(hull, boatHullMat);

            var bow = GameObject.CreatePrimitive(PrimitiveType.Cube);
            bow.name = "Bow";
            bow.transform.SetParent(linnet.transform, false);
            bow.transform.localPosition = new Vector3(0f, 0.05f, 2.75f);
            bow.transform.localRotation = Quaternion.Euler(0f, 45f, 0f);
            bow.transform.localScale = new Vector3(1.55f, 0.90f, 1.55f);
            ApplyMaterial(bow, boatHullMat);

            var wheelhouse = GameObject.CreatePrimitive(PrimitiveType.Cube);
            wheelhouse.name = "Wheelhouse";
            wheelhouse.transform.SetParent(linnet.transform, false);
            wheelhouse.transform.localPosition = new Vector3(0f, 0.95f, -0.6f);
            wheelhouse.transform.localScale = new Vector3(1.45f, 1.35f, 2.0f);
            ApplyMaterial(wheelhouse, timberMat);

            var cabinWin = GameObject.CreatePrimitive(PrimitiveType.Quad);
            cabinWin.name = "CabinWindow";
            cabinWin.transform.SetParent(wheelhouse.transform, false);
            cabinWin.transform.localPosition = new Vector3(-0.51f, 0.12f, 0f);
            cabinWin.transform.localRotation = Quaternion.Euler(0f, 90f, 0f);
            cabinWin.transform.localScale = new Vector3(0.55f, 0.35f, 1f);
            Object.DestroyImmediate(cabinWin.GetComponent<Collider>());
            ApplyMaterial(cabinWin, doorGlowMat);

            var mast = GameObject.CreatePrimitive(PrimitiveType.Cylinder);
            mast.name = "Mast";
            mast.transform.SetParent(linnet.transform, false);
            mast.transform.localPosition = new Vector3(0f, 2.4f, 1.35f);
            mast.transform.localScale = new Vector3(0.11f, 2.1f, 0.11f);
            ApplyMaterial(mast, timberMat);

            var lanternA = BuildLantern(quayRoot.transform, "QuayLantern_North", new Vector3(2.05f, 0f, 4.3f), timberMat, ironMat, lampCoreMat, 6.0f, 12f);
            var lanternB = BuildLantern(quayRoot.transform, "QuayLantern_Shed", new Vector3(-3.1f, 0f, 2.1f), timberMat, ironMat, lampCoreMat, 5.2f, 11f);
            var lanternC = BuildLantern(linnet.transform, "LinnetLantern", new Vector3(-0.75f, 0.55f, -1.8f), timberMat, ironMat, lampCoreMat, 4.2f, 10f);

            Mesh tuftMesh = BuildGrassTuftMesh("Assets/Materials/CoastalGrassTuft.asset");
            var grassGo = new GameObject("CoastalGrass");
            Vector3[] grassSpots =
            {
                new Vector3(-3.25f, 0f, 5.6f),
                new Vector3(-3.20f, 0f, 0.35f),
                new Vector3(-3.35f, 0f, -0.35f),
                new Vector3(-3.15f, 0f, -1.25f),
                new Vector3(-4.2f, 0f, -2.9f)
            };
            for (int i = 0; i < grassSpots.Length; i++)
            {
                var tuft = new GameObject("GrassTuft_" + i);
                tuft.transform.SetParent(grassGo.transform, false);
                tuft.transform.position = grassSpots[i];
                tuft.transform.rotation = Quaternion.Euler(0f, i * 47f, 0f);
                float sc = 0.85f + (i % 3) * 0.15f;
                tuft.transform.localScale = new Vector3(sc, sc, sc);
                tuft.AddComponent<MeshFilter>().sharedMesh = tuftMesh;
                tuft.AddComponent<MeshRenderer>().sharedMaterial = foliageMat;
            }

            GameObject isa = PlaceCharacter("Assets/Art/Characters/isa_mixamo_v2.glb", "Isa", new Vector3(-0.25f, 0f, -2.0f), 12f, true);
            GameObject delphine = PlaceCharacter("Assets/Art/Characters/delphine_rigged_v1.glb", "Delphine", new Vector3(1.05f, 0f, 0.75f), -145f, false);
            GameObject bram = PlaceCharacter("Assets/Art/Characters/bram_rigged_v1.glb", "Bram", new Vector3(-1.85f, 0f, 1.55f), 135f, false);
            GameObject ilse = PlaceCharacter("Assets/Art/Characters/ilse_rigged_v1.glb", "Ilse", new Vector3(1.15f, 0f, 3.05f), -160f, false);
            GameObject june = PlaceCharacter("Assets/Art/Characters/june_rigged_v1.glb", "June", new Vector3(-2.15f, 0f, -0.25f), 110f, false);
            GameObject tomas = PlaceCharacter("Assets/Art/Characters/tomas_rigged_v1.glb", "Tomas", new Vector3(-0.35f, 0f, 2.75f), 175f, false);

            var walkGo = new GameObject("WalkArea");
            var walk = walkGo.AddComponent<WalkArea>();
            walk.Limits = new Rect(-3.2f, -9.5f, 5.1f, 19.0f);
            walk.Obstacles.Add(new Rect(-6.9f, 0.2f, 3.6f, 6.0f));

            var host = new GameObject("NightElevenHost");
            var stage = host.AddComponent<ShoreStage>();
            stage.WalkArea = walk;
            stage.Isa = isa != null ? isa.transform : null;
            stage.CameraRig = camGo.transform;
            stage.Mood = mood;
            stage.HarborWaterMaterial = waterMat;
            stage.LanternLights = new[] { lanternA, lanternB, lanternC };
            stage.Delphine = delphine;
            stage.Bram = bram;
            stage.Ilse = ilse;
            stage.June = june;
            stage.Tomas = tomas;

            var pause = host.AddComponent<PauseMenu>();
            var ui = host.AddComponent<NightElevenPlayUI>();
            ui.Stage = stage;
            ui.Pause = pause;
            ui.NightElevenJson = AssetDatabase.LoadAssetAtPath<TextAsset>("Assets/Data/night_eleven.json");
            ui.Days12To14Json = AssetDatabase.LoadAssetAtPath<TextAsset>("Assets/Data/days_12_14.json");

            Directory.CreateDirectory("Assets/Scenes");
            EditorSceneManager.SaveScene(scene, "Assets/Scenes/NightEleven.unity");
        }

        [MenuItem("Common Dream/Build Dream Bakery Scene")]
        public static void BuildBakeryScene()
        {
            var scene = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);

            var lib = new MaterialLibrary();
            // Exact Lamplight Bakery palette from docs/art_bible_lamplight.md & bakery_look.gd, backed by CC0 PBR maps
            Material wallTealMat = SaveMaterial("Assets/Materials/BakeryWallTeal.mat", LoadPbr(lib, "plaster", "plastered_wall", 0.45f, "#5b8580", 0.65f));
            Material wallLowMat = SaveMaterial("Assets/Materials/BakeryWallLow.mat", LoadPbr(lib, "plaster", "plastered_wall", 0.50f, "#405f61", 0.65f));
            Material floorMat = SaveMaterial("Assets/Materials/BakeryFloor.mat", LoadPbr(lib, "stone", "cobblestone_floor_04", 0.52f, "#9a9488", 0.70f));
            Material woodMat = SaveMaterial("Assets/Materials/BakeryWood.mat", LoadPbr(lib, "wood", "weathered_brown_planks", 0.65f, "#c8a586", 0.75f));
            Material brickMat = SaveMaterial("Assets/Materials/BakeryBrick.mat", LoadPbr(lib, "stone", "red_brick", 0.72f, "#b88b7a", 0.90f));
            Material linenMat = SaveMaterial("Assets/Materials/BakeryLinen.mat", TuneColor(lib.Get("plaster"), "#d8ccb2"));
            Material doughMat = SaveMaterial("Assets/Materials/BakeryDough.mat", TuneColor(lib.Get("plaster"), "#e2c08e"));
            Material crustMat = SaveMaterial("Assets/Materials/BakeryCrust.mat", TuneColor(lib.Get("wood"), "#b9773f"));
            Material ironMat = SaveMaterial("Assets/Materials/HarborIron.mat", TuneColor(lib.Get("metal"), "#2d3238"));
            Material ovenGlowMat = SaveMaterial("Assets/Materials/OvenMouthGlow.mat", CreateWarmAmberLamp(1.9f));
            Material lampCoreMat = SaveMaterial("Assets/Materials/LampCore.mat", CreateWarmAmberLamp(1.55f));
            Material glassMat = SaveMaterial("Assets/Materials/BakeryWindowGlass.mat", TuneColor(lib.Get("stone"), "#182d35"));

            // Cool quiet harbor ambient + ACES/Bloom Volume; warmth comes from lamp & oven
            var moodGo = new GameObject("MoodPresets");
            var mood = moodGo.AddComponent<MoodPresets>();
            mood.InitialPreset = "moonlit_night";
            mood.EnsureRig();
            mood.BlendTo("moonlit_night", 0f);
            if (mood.KeyLight != null) mood.KeyLight.intensity = 0.25f;

            var camGo = new GameObject("Main Camera");
            camGo.tag = "MainCamera";
            var cam = camGo.AddComponent<Camera>();
            cam.fieldOfView = 44f;
            cam.clearFlags = CameraClearFlags.SolidColor;
            cam.backgroundColor = Hex("#0b161b");
            var urpCam = camGo.AddComponent<UniversalAdditionalCameraData>();
            urpCam.renderPostProcessing = true;
            // High three-quarter Lamplight framing focused on the workbench, small loaf, Tomas, Father, June & Isa
            CameraMoves.Shot(camGo.transform, new Vector3(0.75f, 3.25f, -5.3f), new Vector3(-0.35f, 0.95f, 0.35f));
            camGo.AddComponent<AudioListener>();

            var room = new GameObject("DreamBakery");

            // Room shell: 9m wide x 7m deep x 3.2m tall (open south wall for camera)
            var floor = GameObject.CreatePrimitive(PrimitiveType.Plane);
            floor.name = "QuayDeck"; // matches WalkArea click collider
            floor.transform.SetParent(room.transform, false);
            floor.transform.localScale = new Vector3(0.95f, 1f, 0.72f);
            ApplyMaterial(floor, floorMat);

            BuildBox(room.transform, "BackWall", new Vector3(0f, 1.6f, 3.5f), new Vector3(9.4f, 3.2f, 0.25f), wallTealMat);
            BuildBox(room.transform, "BackWainscot", new Vector3(0f, 0.55f, 3.35f), new Vector3(9.3f, 1.1f, 0.1f), wallLowMat);
            BuildBox(room.transform, "LeftWall", new Vector3(-4.6f, 1.6f, 0f), new Vector3(0.25f, 3.2f, 7.2f), wallTealMat);
            BuildBox(room.transform, "RightWall", new Vector3(4.6f, 1.6f, 0f), new Vector3(0.25f, 3.2f, 7.2f), wallTealMat);

            // Overhead dark timber rafters (keep foreground camera view unobstructed)
            for (int i = -1; i <= 2; i++)
                BuildBox(room.transform, "Rafter_" + i, new Vector3(0f, 3.08f, i * 1.35f), new Vector3(9.2f, 0.18f, 0.20f), woodMat);

            // Night window on the back wall (cool harbor teal frame)
            BuildBox(room.transform, "WindowGlass", new Vector3(2.25f, 1.85f, 3.34f), new Vector3(1.65f, 1.15f, 0.06f), glassMat);
            BuildBox(room.transform, "WindowSill", new Vector3(2.25f, 1.24f, 3.26f), new Vector3(1.85f, 0.10f, 0.22f), woodMat);

            // Brick baker's oven against the back-left corner with glowing fire-amber mouth
            var oven = new GameObject("BrickOven");
            oven.transform.SetParent(room.transform, false);
            BuildBox(oven.transform, "OvenBase", new Vector3(-3.35f, 0.95f, 2.35f), new Vector3(2.15f, 1.9f, 1.95f), brickMat);
            BuildBox(oven.transform, "OvenHood", new Vector3(-3.35f, 2.45f, 2.45f), new Vector3(1.75f, 1.1f, 1.55f), brickMat);
            BuildBox(oven.transform, "OvenMouth", new Vector3(-2.26f, 1.05f, 2.15f), new Vector3(0.08f, 0.58f, 0.85f), ovenGlowMat);

            var ovenLightGo = new GameObject("OvenLight");
            ovenLightGo.transform.SetParent(oven.transform, false);
            ovenLightGo.transform.position = new Vector3(-1.95f, 1.12f, 2.1f);
            var ovenLight = ovenLightGo.AddComponent<Light>();
            ovenLight.type = LightType.Point;
            ovenLight.color = new Color(1.0f, 0.54f, 0.24f, 1f);
            ovenLight.intensity = 6.5f;
            ovenLight.range = 8.5f;
            ovenLight.shadows = LightShadows.Soft;

            // Bread rack along the back-center wall
            BuildBox(room.transform, "ShelfPostL", new Vector3(-0.85f, 1.1f, 3.05f), new Vector3(0.1f, 2.2f, 0.1f), woodMat);
            BuildBox(room.transform, "ShelfPostR", new Vector3(0.85f, 1.1f, 3.05f), new Vector3(0.1f, 2.2f, 0.1f), woodMat);
            for (int s = 0; s < 3; s++)
            {
                float sy = 0.75f + s * 0.62f;
                BuildBox(room.transform, "Shelf_" + s, new Vector3(0f, sy, 3.05f), new Vector3(1.85f, 0.08f, 0.45f), woodMat);
                for (int l = -1; l <= 1; l++)
                {
                    var shelfLoaf = GameObject.CreatePrimitive(PrimitiveType.Sphere);
                    shelfLoaf.name = "ShelfLoaf_" + s + "_" + l;
                    shelfLoaf.transform.SetParent(room.transform, false);
                    shelfLoaf.transform.position = new Vector3(l * 0.48f, sy + 0.12f, 3.02f);
                    shelfLoaf.transform.localScale = new Vector3(0.32f, 0.17f, 0.24f);
                    ApplyMaterial(shelfLoaf, crustMat);
                }
            }

            // Center oak workbench with flour-linen cloth, raw dough, and the small baked loaf (focal point!)
            var bench = new GameObject("Workbench");
            bench.transform.SetParent(room.transform, false);
            BuildBox(bench.transform, "BenchTop", new Vector3(-0.15f, 0.86f, 0.15f), new Vector3(2.55f, 0.11f, 1.15f), woodMat);
            BuildBox(bench.transform, "LegFL", new Vector3(-1.32f, 0.42f, -0.34f), new Vector3(0.12f, 0.84f, 0.12f), woodMat);
            BuildBox(bench.transform, "LegFR", new Vector3(1.02f, 0.42f, -0.34f), new Vector3(0.12f, 0.84f, 0.12f), woodMat);
            BuildBox(bench.transform, "LegBL", new Vector3(-1.32f, 0.42f, 0.64f), new Vector3(0.12f, 0.84f, 0.12f), woodMat);
            BuildBox(bench.transform, "LegBR", new Vector3(1.02f, 0.42f, 0.64f), new Vector3(0.12f, 0.84f, 0.12f), woodMat);
            BuildBox(bench.transform, "FlourCloth", new Vector3(-0.35f, 0.925f, 0.12f), new Vector3(1.35f, 0.015f, 0.72f), linenMat);

            var smallLoaf = GameObject.CreatePrimitive(PrimitiveType.Sphere);
            smallLoaf.name = "SmallLoaf";
            smallLoaf.transform.SetParent(bench.transform, false);
            smallLoaf.transform.position = new Vector3(-0.48f, 1.02f, 0.08f);
            smallLoaf.transform.localScale = new Vector3(0.38f, 0.21f, 0.28f);
            ApplyMaterial(smallLoaf, crustMat);

            var doughBall = GameObject.CreatePrimitive(PrimitiveType.Sphere);
            doughBall.name = "DoughMound";
            doughBall.transform.SetParent(bench.transform, false);
            doughBall.transform.position = new Vector3(0.18f, 1.00f, 0.18f);
            doughBall.transform.localScale = new Vector3(0.32f, 0.16f, 0.26f);
            ApplyMaterial(doughBall, doughMat);

            // Hanging amber lamp high at screen-left (per docs/art_bible_lamplight.md)
            var hangLamp = new GameObject("HangingLamp");
            hangLamp.transform.SetParent(room.transform, false);
            BuildBox(hangLamp.transform, "Cord", new Vector3(-1.15f, 2.75f, -0.15f), new Vector3(0.03f, 0.75f, 0.03f), ironMat);
            var shade = GameObject.CreatePrimitive(PrimitiveType.Cylinder);
            shade.name = "Shade";
            shade.transform.SetParent(hangLamp.transform, false);
            shade.transform.position = new Vector3(-1.15f, 2.38f, -0.15f);
            shade.transform.localScale = new Vector3(0.42f, 0.07f, 0.42f);
            ApplyMaterial(shade, ironMat);
            var bulb = GameObject.CreatePrimitive(PrimitiveType.Sphere);
            bulb.name = "LampBulb";
            bulb.transform.SetParent(hangLamp.transform, false);
            bulb.transform.position = new Vector3(-1.15f, 2.25f, -0.15f);
            bulb.transform.localScale = new Vector3(0.22f, 0.24f, 0.22f);
            Object.DestroyImmediate(bulb.GetComponent<Collider>());
            bulb.GetComponent<Renderer>().shadowCastingMode = ShadowCastingMode.Off;
            ApplyMaterial(bulb, lampCoreMat);

            var lampLightGo = new GameObject("HangingLampLight");
            lampLightGo.transform.SetParent(hangLamp.transform, false);
            lampLightGo.transform.position = new Vector3(-1.05f, 2.04f, -0.12f);
            var lampLight = lampLightGo.AddComponent<Light>();
            lampLight.type = LightType.Point;
            lampLight.color = new Color(1.0f, 0.74f, 0.42f, 1f);
            lampLight.intensity = 10.5f;
            lampLight.range = 10.5f;
            lampLight.shadows = LightShadows.Soft;

            // Real glTFast-imported Bakery cast: Isa, Tomas behind bench, Father near shelf, June by side
            GameObject isa = PlaceCharacter("Assets/Art/Characters/isa_mixamo_v2.glb", "Isa", new Vector3(1.55f, 0f, -1.65f), -32f, true);
            GameObject tomas = PlaceCharacter("Assets/Art/Characters/tomas_rigged_v1.glb", "Tomas", new Vector3(-0.25f, 0f, 1.18f), 175f, false);
            GameObject father = PlaceCharacter("Assets/Art/Characters/father_rigged_v1.glb", "Father", new Vector3(-1.65f, 0f, 1.15f), 145f, false);
            GameObject june = PlaceCharacter("Assets/Art/Characters/june_rigged_v1.glb", "June", new Vector3(1.55f, 0f, 0.85f), -130f, false);

            var walkGo = new GameObject("WalkArea");
            var walk = walkGo.AddComponent<WalkArea>();
            walk.Limits = new Rect(-4.1f, -3.1f, 8.2f, 6.0f);
            walk.Obstacles.Add(new Rect(-1.65f, -0.65f, 3.0f, 1.6f)); // workbench
            walk.Obstacles.Add(new Rect(-4.5f, 1.25f, 2.4f, 2.2f));   // brick oven

            var host = new GameObject("BakeryHost");
            var stage = host.AddComponent<ShoreStage>();
            stage.WalkArea = walk;
            stage.Isa = isa != null ? isa.transform : null;
            stage.CameraRig = camGo.transform;
            stage.CameraOffset = new Vector3(0.4f, 2.75f, -4.1f);
            stage.Mood = mood;
            stage.LanternLights = new[] { lampLight, ovenLight };
            stage.Tomas = tomas;
            stage.June = june;

            var pause = host.AddComponent<PauseMenu>();
            var ui = host.AddComponent<NightElevenPlayUI>();
            ui.Stage = stage;
            ui.Pause = pause;
            ui.NightElevenJson = AssetDatabase.LoadAssetAtPath<TextAsset>("Assets/Data/night_eleven.json");
            ui.Days12To14Json = AssetDatabase.LoadAssetAtPath<TextAsset>("Assets/Data/days_12_14.json");

            Directory.CreateDirectory("Assets/Scenes");
            EditorSceneManager.SaveScene(scene, "Assets/Scenes/Bakery.unity");
        }

        private static GameObject BuildBox(Transform parent, string name, Vector3 pos, Vector3 scale, Material mat)
        {
            var go = GameObject.CreatePrimitive(PrimitiveType.Cube);
            go.name = name;
            go.transform.SetParent(parent, false);
            go.transform.position = pos;
            go.transform.localScale = scale;
            ApplyMaterial(go, mat);
            return go;
        }

        private static GameObject PlaceCharacter(string assetPath, string name, Vector3 pos, float yawDeg, bool isPlayer)
        {
            var prefab = AssetDatabase.LoadAssetAtPath<GameObject>(assetPath);
            GameObject go;
            if (prefab != null)
            {
                go = (GameObject)PrefabUtility.InstantiatePrefab(prefab);
            }
            else
            {
                go = GameObject.CreatePrimitive(PrimitiveType.Capsule);
                pos.y += 1f;
            }
            go.name = name;
            go.transform.position = pos;
            go.transform.rotation = Quaternion.Euler(0f, yawDeg, 0f);
            var rigPlayer = go.AddComponent<CharacterRigPlayer>();
            rigPlayer.RandomizeStartPhase = !isPlayer;
            return go;
        }

        private static Light BuildLantern(Transform parent, string name, Vector3 pos, Material postMat, Material ironMat, Material coreMat, float intensity, float range)
        {
            var root = new GameObject(name);
            root.transform.SetParent(parent, false);
            root.transform.localPosition = pos;

            var post = GameObject.CreatePrimitive(PrimitiveType.Cylinder);
            post.name = "Post";
            post.transform.SetParent(root.transform, false);
            post.transform.localPosition = new Vector3(0f, 1.35f, 0f);
            post.transform.localScale = new Vector3(0.09f, 1.35f, 0.09f);
            ApplyMaterial(post, postMat);

            var cap = GameObject.CreatePrimitive(PrimitiveType.Cylinder);
            cap.name = "Cap";
            cap.transform.SetParent(root.transform, false);
            cap.transform.localPosition = new Vector3(0f, 2.94f, 0f);
            cap.transform.localScale = new Vector3(0.32f, 0.06f, 0.32f);
            Object.DestroyImmediate(cap.GetComponent<Collider>());
            ApplyMaterial(cap, ironMat);

            var bulb = GameObject.CreatePrimitive(PrimitiveType.Sphere);
            bulb.name = "Bulb";
            bulb.transform.SetParent(root.transform, false);
            bulb.transform.localPosition = new Vector3(0f, 2.74f, 0f);
            bulb.transform.localScale = new Vector3(0.22f, 0.28f, 0.22f);
            Object.DestroyImmediate(bulb.GetComponent<Collider>());
            bulb.GetComponent<Renderer>().shadowCastingMode = ShadowCastingMode.Off;
            ApplyMaterial(bulb, coreMat);

            var lightGo = new GameObject("AmberLight");
            lightGo.transform.SetParent(root.transform, false);
            lightGo.transform.localPosition = new Vector3(0f, 2.66f, 0f);
            var l = lightGo.AddComponent<Light>();
            l.type = LightType.Point;
            l.color = new Color(1.0f, 0.68f, 0.34f, 1f);
            l.intensity = intensity;
            l.range = range;
            l.shadows = LightShadows.Soft;
            return l;
        }

        private static Mesh BuildGrassTuftMesh(string assetPath)
        {
            Directory.CreateDirectory(Path.GetDirectoryName(assetPath));
            var existing = AssetDatabase.LoadAssetAtPath<Mesh>(assetPath);
            if (existing != null) return existing;

            var mesh = new Mesh { name = "CoastalGrassTuft" };
            const int bladeCount = 7;
            var verts = new Vector3[bladeCount * 5];
            var norms = new Vector3[bladeCount * 5];
            var uvs = new Vector2[bladeCount * 5];
            var tris = new int[bladeCount * 9];

            for (int b = 0; b < bladeCount; b++)
            {
                float angle = b * (Mathf.PI * 2f / bladeCount) + 0.3f;
                float radius = (b == 0) ? 0f : 0.14f;
                Vector3 baseCenter = new Vector3(Mathf.Cos(angle) * radius, 0f, Mathf.Sin(angle) * radius);
                Vector3 right = new Vector3(-Mathf.Sin(angle), 0f, Mathf.Cos(angle)) * 0.055f;
                Vector3 lean = new Vector3(Mathf.Cos(angle), 0f, Mathf.Sin(angle)) * (0.11f + (b % 2) * 0.05f);
                float h = 0.48f + (b % 3) * 0.13f;

                int v = b * 5;
                verts[v + 0] = baseCenter - right;
                verts[v + 1] = baseCenter + right;
                verts[v + 2] = baseCenter - right * 0.55f + Vector3.up * (h * 0.52f) + lean * 0.35f;
                verts[v + 3] = baseCenter + right * 0.55f + Vector3.up * (h * 0.52f) + lean * 0.35f;
                verts[v + 4] = baseCenter + Vector3.up * h + lean;

                Vector3 n = Vector3.Cross(right, Vector3.up).normalized;
                for (int k = 0; k < 5; k++) norms[v + k] = (n + Vector3.up * 0.6f).normalized;
                uvs[v + 0] = new Vector2(0f, 0f);
                uvs[v + 1] = new Vector2(1f, 0f);
                uvs[v + 2] = new Vector2(0.15f, 0.5f);
                uvs[v + 3] = new Vector2(0.85f, 0.5f);
                uvs[v + 4] = new Vector2(0.5f, 1f);

                int t = b * 9;
                tris[t + 0] = v + 0; tris[t + 1] = v + 2; tris[t + 2] = v + 1;
                tris[t + 3] = v + 1; tris[t + 4] = v + 2; tris[t + 5] = v + 3;
                tris[t + 6] = v + 2; tris[t + 7] = v + 4; tris[t + 8] = v + 3;
            }

            mesh.vertices = verts;
            mesh.normals = norms;
            mesh.uv = uvs;
            mesh.triangles = tris;
            mesh.RecalculateBounds();
            AssetDatabase.CreateAsset(mesh, assetPath);
            return mesh;
        }

        private static Material LoadPbr(MaterialLibrary lib, string preset, string pbrId, float tilesPerMeter, string tintHex, float normalStrength)
        {
            string basePath = "Assets/Art/Textures/PBR/" + pbrId;
            var albedo = AssetDatabase.LoadAssetAtPath<Texture2D>(basePath + "_diff_1k.jpg");
            var normal = AssetDatabase.LoadAssetAtPath<Texture2D>(basePath + "_nor_gl_1k.jpg");
            var orm = AssetDatabase.LoadAssetAtPath<Texture2D>(basePath + "_arm_1k.jpg");
            Material mat = lib.Get(preset, albedo, normal, orm);
            if (mat == null) return null;
            var m = new Material(mat);
            if (m.HasProperty("_TilesPerMeter")) m.SetFloat("_TilesPerMeter", tilesPerMeter);
            if (m.HasProperty("_NormalStrength")) m.SetFloat("_NormalStrength", normalStrength);
            if (m.HasProperty("_Tint")) m.SetColor("_Tint", Hex(tintHex));
            else if (m.HasProperty("_BaseColor")) m.SetColor("_BaseColor", Hex(tintHex));
            return m;
        }

        private static Material TuneWetQuay(Material mat)
        {
            if (mat == null) return null;
            var m = new Material(mat);
            if (!m.HasProperty("_UseAlbedo") || m.GetFloat("_UseAlbedo") < 0.5f)
                m.SetColor("_Tint", Hex("#525458"));
            m.SetFloat("_Wetness", 0.62f);
            return m;
        }

        private static Material TuneColor(Material mat, string hex)
        {
            if (mat == null) return null;
            var m = new Material(mat);
            if (m.HasProperty("_Tint")) m.SetColor("_Tint", Hex(hex));
            else if (m.HasProperty("_BaseColor")) m.SetColor("_BaseColor", Hex(hex));
            return m;
        }

        private static Material CreateWarmAmberLamp(float emissionScale)
        {
            Shader s = Shader.Find("Universal Render Pipeline/Lit") ?? Shader.Find("Standard");
            var m = new Material(s);
            Color baseCol = Hex("#E7A45D");
            Color emissive = new Color(1.0f * emissionScale, 0.54f * emissionScale, 0.16f * emissionScale, 1f);
            if (m.HasProperty("_BaseColor")) m.SetColor("_BaseColor", baseCol);
            if (m.HasProperty("_EmissionColor"))
            {
                m.EnableKeyword("_EMISSION");
                m.SetColor("_EmissionColor", emissive);
            }
            return m;
        }

        private static Material SaveMaterial(string assetPath, Material mat)
        {
            if (mat == null) return null;
            Directory.CreateDirectory(Path.GetDirectoryName(assetPath));
            var existing = AssetDatabase.LoadAssetAtPath<Material>(assetPath);
            if (existing != null)
            {
                existing.shader = mat.shader;
                existing.CopyPropertiesFromMaterial(mat);
                EditorUtility.SetDirty(existing);
                return existing;
            }
            var clone = new Material(mat);
            AssetDatabase.CreateAsset(clone, assetPath);
            return clone;
        }

        private static void ApplyMaterial(GameObject go, Material mat)
        {
            if (mat == null) return;
            var r = go.GetComponent<Renderer>();
            if (r != null) r.sharedMaterial = mat;
        }

        private static Color Hex(string hex)
        {
            Color c;
            ColorUtility.TryParseHtmlString(hex, out c);
            return c;
        }
    }
}
