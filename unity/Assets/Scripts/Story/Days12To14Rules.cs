using System.Collections.Generic;
using System.IO;
using System.Text;
using GameKit.Core;

namespace CommonDream.Story
{
    /// <summary>
    /// Days 12-14 continuation arc, porting godot/scripts/story/days_12_14.gd.
    /// </summary>
    public sealed class Days12To14Rules : NightElevenRules
    {
        public Days12To14Rules(string nightElevenPath, string days12To14Path) : base(nightElevenPath)
        {
            LoadDays12To14Text(File.ReadAllText(days12To14Path, Encoding.UTF8));
        }

        public void LoadDays12To14Text(string jsonText)
        {
            var arc = (Dictionary<string, object>)StoryJson.ToWholeNumbers(StoryJson.Parse(jsonText));
            StoryName = "days_12_14";
            Nodes = (Dictionary<string, object>)arc["nodes"];
            Data["nodes"] = Nodes;
            Data["continues"] = arc["continues"];
            Rules["start_node"] = arc["start_node"];
            Rules["collapse"] = arc["collapse"];
        }

        public Dictionary<string, object> ContinueFrom(Dictionary<string, object> previous)
        {
            object endingObj = null;
            previous.TryGetValue("ending", out endingObj);
            string ending = endingObj as string;
            var continues = (List<object>)Data["continues"];
            bool allowed = false;
            if (ending != null)
            {
                for (int i = 0; i < continues.Count; i++)
                    if (StoryJson.FormatValue(continues[i]) == ending) { allowed = true; break; }
            }
            if (!allowed) return new Dictionary<string, object>();

            var state = (Dictionary<string, object>)StoryJson.DeepCopy(previous);
            ((Dictionary<string, object>)state["flags"])["night_eleven_ending"] = ending;
            state["ending"] = null;
            state["follow"] = null;
            Start(state);
            return state;
        }
    }
}
