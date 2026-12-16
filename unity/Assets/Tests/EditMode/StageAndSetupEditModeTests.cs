using System.Collections.Generic;
using System.IO;
using CommonDream.Story;
using CommonDream.Unity;
using GameKit.Core;
using GameKit.Unity;
using NUnit.Framework;
using UnityEngine;

namespace CommonDream.Tests
{
    /// <summary>
    /// Arrange Isa setup wiring and the walk-to-NPC stage, driven without Play Mode.
    /// (The full deterministic setup/routing sweep also runs offline in run_replay_check.ps1.)
    /// </summary>
    public sealed class StageAndSetupEditModeTests
    {
        private readonly List<GameObject> _spawned = new List<GameObject>();

        private static string DataPath(string name)
        {
            return Path.Combine(Application.dataPath, "Data", name);
        }

        private GameObject Spawn(string name)
        {
            var go = new GameObject(name);
            _spawned.Add(go);
            return go;
        }

        [TearDown]
        public void TearDown()
        {
            for (int i = 0; i < _spawned.Count; i++)
                if (_spawned[i] != null) Object.DestroyImmediate(_spawned[i]);
            _spawned.Clear();
            var ring = GameObject.Find("ApproachRing");
            if (ring != null) Object.DestroyImmediate(ring);
        }

        [Test]
        public void Setup_PresetsAndRulesReachNewState()
        {
            var rules = new NightElevenRules(DataPath("night_eleven.json"));
            var setup = new IsaSetup(rules);
            setup.ApplyPreset(IsaSetup.Stubborn, null);
            setup.ToggleStrength("Soft Voice"); // drops Weather Eye
            setup.SetRule("ties", 1);
            setup.SetRule("explode", 1);
            setup.SetRule("cap", 2);
            Assert.IsTrue(setup.CanBegin);

            var st = setup.NewState();
            var wake = (Dictionary<string, object>)st["wake"];
            var cfg = (Dictionary<string, object>)st["settings"];
            Assert.AreEqual(20L, StoryJson.AsLong(wake["Fight"]));
            Assert.AreEqual("player", cfg["ties"]);
            Assert.AreEqual("once", cfg["explode"]);
            Assert.AreEqual(99L, StoryJson.AsLong(cfg["cap"]));
            CollectionAssert.AreEqual(new List<object> { "Steady Hands", "Soft Voice" }, (List<object>)st["strengths"]);

            var view = rules.Start(st);
            Assert.IsNotNull(view);
            Assert.AreEqual(0, rules.Errors.Count, string.Join("; ", rules.Errors));
        }

        [Test]
        public void Setup_ShuffleIsSeeded()
        {
            var rules = new NightElevenRules(DataPath("night_eleven.json"));
            var a = new IsaSetup(rules);
            var b = new IsaSetup(rules);
            a.ApplyPreset(IsaSetup.Shuffle, new Mulberry32(42L));
            b.ApplyPreset(IsaSetup.Shuffle, new Mulberry32(42L));
            Assert.IsTrue(a.DiceAreValid());
            Assert.IsTrue(StoryJson.DeepEquals(a.Dice, b.Dice));
        }

        [Test]
        public void Router_BakeryNodesChangeSceneAndBack()
        {
            var r = new StageRouter(StageRouting.QuayScene);
            Assert.IsFalse(r.Advance("seven", false, null, false).ChangeScene);
            var toBakery = r.Advance("bakery", false, null, false);
            Assert.IsTrue(toBakery.ChangeScene);
            Assert.AreEqual(StageRouting.BakeryScene, toBakery.Route.Scene);
            Assert.IsFalse(r.Advance("tomasChoice", false, null, false).NewPlace);
            Assert.AreEqual(StageRouting.QuayScene, r.Advance("dawn", false, null, false).Route.Scene);
        }

        [Test]
        public void ApproachSpot_IsClearReachableAndNearTheTarget()
        {
            // Bakery layout: Tomas stands behind the workbench obstacle.
            var area = Spawn("WalkArea").AddComponent<WalkArea>();
            area.Limits = new Rect(-4.1f, -3.1f, 8.2f, 6.0f);
            area.Obstacles.Add(new Rect(-1.65f, -0.65f, 3.0f, 1.6f));
            var isa = new Vector3(1.55f, 0f, -1.65f);
            var tomas = new Vector3(-0.25f, 0f, 1.18f);

            Vector3 spot = ShoreStage.FindApproachSpot(area, isa, tomas, 0.85f);
            Assert.IsTrue(area.Clear(spot), "spot is clear: " + spot);
            Assert.IsTrue(area.PlanTo(isa, spot), "spot is reachable: " + spot);
            Assert.Less(Vector3.Distance(spot, tomas), 2.2f, "spot is near Tomas: " + spot);
        }

        [Test]
        public void Stage_NewPlaceStartsApproach_ArrivalOpensConversation()
        {
            var rules = new NightElevenRules(DataPath("night_eleven.json"));
            var area = Spawn("WalkArea").AddComponent<WalkArea>();
            area.Limits = new Rect(-3.2f, -9.5f, 5.1f, 19.0f);
            var isa = Spawn("Isa").transform;
            isa.position = new Vector3(-0.25f, 0f, -2.0f);
            var ilse = Spawn("Ilse");
            ilse.transform.position = new Vector3(1.15f, 0f, 3.05f);

            var stage = Spawn("Stage").AddComponent<ShoreStage>();
            stage.WalkArea = area;
            stage.Isa = isa;
            stage.Ilse = ilse;
            int opened = 0;
            stage.ConversationRequested += () => opened++;

            var st = new IsaSetup(rules).NewState();
            st["node"] = "quay";
            var step = stage.SyncStoryState(st, false);
            Assert.IsNotNull(step);
            Assert.IsFalse(step.ChangeScene);
            Assert.AreEqual(ShoreStage.StagePhase.Approaching, stage.Phase);
            Assert.AreEqual("Look for Ilse", stage.ApproachPrompt);
            Assert.AreSame(ilse.transform, stage.FocusTarget);
            Assert.IsNotNull(ilse.GetComponent<Collider>(), "cast gets a click collider");
            Assert.IsFalse(stage.StartConversation(false), "too far to talk yet");

            isa.position = stage.Destination;
            Assert.AreEqual("Talk (E)", stage.ApproachPrompt);
            Assert.IsTrue(stage.StartConversation(false));
            Assert.AreEqual(ShoreStage.StagePhase.Talking, stage.Phase);
            Assert.AreEqual(1, opened);

            // Same place, next node: the conversation stays open, no second walk.
            st["node"] = "quay";
            stage.SyncStoryState(st, false);
            Assert.AreEqual(ShoreStage.StagePhase.Talking, stage.Phase);

            // An auto-arrive node opens at once; a bakery node asks for a scene change instead.
            st["node"] = "dreamPick";
            stage.SyncStoryState(st, false);
            Assert.AreEqual(ShoreStage.StagePhase.Talking, stage.Phase);
            st["node"] = "bakery";
            Assert.IsTrue(stage.SyncStoryState(st, false).ChangeScene);
        }
    }
}
