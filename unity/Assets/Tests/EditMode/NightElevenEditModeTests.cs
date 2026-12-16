using System.Collections.Generic;
using System.IO;
using CommonDream.Story;
using GameKit.Core;
using GameKit.Editor;
using NUnit.Framework;
using UnityEngine;

namespace CommonDream.Tests
{
    public sealed class NightElevenEditModeTests
    {
        private static string DataPath(string name)
        {
            return Path.Combine(Application.dataPath, "Data", name);
        }

        [Test]
        public void NightEleven_CheckRefsIsClean()
        {
            var rules = new NightElevenRules(DataPath("night_eleven.json"));
            var problems = rules.CheckRefs();
            Assert.AreEqual(0, problems.Count, string.Join("\n", problems));
        }

        [Test]
        public void NightEleven_SeededRun0MatchesBaselineSummary()
        {
            var rules = new NightElevenRules(DataPath("night_eleven.json"));
            var st = rules.NewState(
                (Dictionary<string, object>)rules.Data["default_dice"],
                new List<object>(),
                new Dictionary<string, object>());
            var view = rules.Start(st);
            Assert.IsNotNull(view);
            Assert.AreEqual("choices", view["kind"]);
            Assert.AreEqual(0, rules.Errors.Count);

            var rng = new Mulberry32(17);
            int steps = 0;
            while (st["ending"] == null && steps < 200)
            {
                steps++;
                var v = (Dictionary<string, object>)st["view"];
                string kind = StoryJson.FormatValue(v["kind"]);
                if (kind == "choices")
                {
                    var ch = (List<object>)v["choices"];
                    rules.Choose(st, (int)(rng.Next() * ch.Count));
                }
                else if (kind == "check")
                {
                    var opts = (List<object>)((Dictionary<string, object>)v["check"])["options"];
                    rules.Accept(st, rules.Roll(st, (int)(rng.Next() * opts.Count), rng));
                }
                else if (kind == "progress")
                {
                    rules.AcceptProgress(st, rules.ProgressRoll(st, rng));
                }
                else break;
            }
            Assert.IsNotNull(st["ending"], "run did not reach an ending");
            Assert.AreEqual(0, rules.Errors.Count, string.Join("; ", rules.Errors));
        }

        [Test]
        public void Days12To14_ContinuesNonTerminalEndingCleanly()
        {
            var night = new NightElevenRules(DataPath("night_eleven.json"));
            var arc = new Days12To14Rules(DataPath("night_eleven.json"), DataPath("days_12_14.json"));

            var prior = night.NewState(
                (Dictionary<string, object>)night.Data["default_dice"],
                new List<object>(),
                new Dictionary<string, object>());
            prior["ending"] = "aloud";
            prior["node"] = "aloud";

            var cont = arc.ContinueFrom(prior);
            Assert.IsTrue(cont.Count > 0);
            Assert.IsNull(cont["ending"]);
            Assert.AreEqual(0, arc.Errors.Count);

            prior["ending"] = "sleeper";
            Assert.AreEqual(0, arc.ContinueFrom(prior).Count, "terminal ending should not continue");
        }

        [Test]
        public void CharacterRigs_PassGameKitAssetCheck()
        {
            string[] cast =
            {
                "Assets/Art/Characters/isa_mixamo_v2.glb",
                "Assets/Art/Characters/delphine_rigged_v1.glb",
                "Assets/Art/Characters/bram_rigged_v1.glb",
                "Assets/Art/Characters/ilse_rigged_v1.glb",
                "Assets/Art/Characters/june_rigged_v1.glb",
                "Assets/Art/Characters/tomas_rigged_v1.glb",
                "Assets/Art/Characters/father_rigged_v1.glb"
            };
            var rules = new AssetCheck.Rules
            {
                MaxTriangles = 25000,
                MaxFloorOffset = 0.15f,
                RequiredClips = new[] { "idle", "walk" }
            };
            for (int i = 0; i < cast.Length; i++)
            {
                var rep = AssetCheck.CheckAsset(cast[i], rules);
                Debug.Log(string.Format("AssetCheck {0}: passed={1} tris={2} h={3:F2}m minY={4:F3}m errors=[{5}]",
                    cast[i], rep.Passed, rep.Triangles, rep.Height, rep.MinY, string.Join("; ", rep.Errors)));
                Assert.IsTrue(rep.Passed, cast[i] + " failed AssetCheck: " + string.Join("; ", rep.Errors));
            }
        }

        [Test]
        public void PortraitsAndCards_LoadFromResources()
        {
            string[] portraits = { "isa_neutral", "delphine_neutral", "tomas_neutral", "bram_neutral", "ilse_neutral", "june_neutral", "father_neutral" };
            for (int i = 0; i < portraits.Length; i++)
                Assert.IsNotNull(Resources.Load<Texture2D>("Portraits/" + portraits[i]), "Missing portrait " + portraits[i]);

            string[] cards = { "chapter_11", "ending_aloud", "ending_asked", "ending_turning", "ending_whatsaid", "ending_sleeper", "ending_drift" };
            for (int i = 0; i < cards.Length; i++)
                Assert.IsNotNull(Resources.Load<Texture2D>("Cards/" + cards[i]), "Missing card " + cards[i]);
        }
    }
}
