using System.Collections.Generic;

namespace CommonDream.Story
{
    /// <summary>
    /// Where one story node is played: its location key (the Godot build's LOCATIONS / ARC_PLACES),
    /// the Unity scene that hosts it, the place title, the walk prompt, the cast member Isa walks up to,
    /// and the camera shot to frame the conversation with.
    /// </summary>
    public sealed class StageRoute
    {
        public string Node = "";
        public string Location = "";
        public string Scene = "";
        public string Place = "";
        public string Prompt = "";
        /// <summary>Cast member Isa approaches, or "" to walk to the location's spot instead.</summary>
        public string Focus = "";
        /// <summary>Named scene object to walk to when there is no Focus (or it is not in the scene).</summary>
        public string Anchor = "";
        /// <summary>exterior, interior, tea or bedrolls (the Godot build's conversation shots).</summary>
        public string Shot = "exterior";
        /// <summary>Skip the walk and open the conversation at once.</summary>
        public bool AutoArrive;

        public bool HasLocation { get { return Location.Length > 0; } }
    }

    /// <summary>
    /// Ports the node-to-location tables of godot/scripts/ui/night_eleven_play.gd and the place titles
    /// of godot/scripts/locations/shore.gd and arc_stage.gd. Pure C# 5 (no UnityEngine).
    /// </summary>
    public static class StageRouting
    {
        public const string QuayScene = "NightEleven";
        public const string BakeryScene = "Bakery";

        public static readonly Dictionary<string, string> Locations = new Dictionary<string, string>
        {
            { "shed", "shed" }, { "shedTalk", "shed" }, { "teaAsk", "shed" }, { "teaSteal", "shed" },
            { "eight", "eight" }, { "bedside", "eight" }, { "bedsideWords", "eight" }, { "bedsideEnd", "eight" },
            { "leanto", "leanto" }, { "leantoTalk", "leanto" }, { "nine", "fire" },
            { "watch", "watch" }, { "watchDawn", "watchDawn" }, { "side", "side" }, { "hand", "hand" },
            { "fire", "fire" }, { "juneAsk", "fire" }, { "seven", "fire" },
            { "linnet", "linnet" }, { "linnetTalk", "linnet" }, { "pim", "pim" }, { "night", "night" }, { "caller", "night" },
            { "dream", "dream" }, { "dreamPick", "dream" }, { "quay", "quay" }, { "gangway", "gangway" },
            { "twothirtyfive", "berth" }, { "castoff", "berth" }, { "whoBoards", "berth" }, { "boarding", "berth" },
            { "bakery", "bakery" }, { "tomasChoice", "bakery" }, { "dawn", "dawn" },
            { "morning", "morning" }, { "vowroll", "morning" }, { "tell", "morning" }
        };

        public static readonly Dictionary<string, string> ArcPlaces = new Dictionary<string, string>
        {
            { "broadcast", "leanto" }, { "bedside", "eight" }, { "hall", "hall" }, { "page", "hall" },
            { "cliff", "cliff" }, { "firelight", "fire" }, { "pale_shore", "pale" }, { "shells", "pale" },
            { "watch", "pim" }, { "vote", "assembly" }, { "last_word", "assembly" },
            { "broken_vote", "assembly" }, { "scout", "assembly" }, { "crossing", "assembly" }
        };

        public static readonly Dictionary<string, string> Walks = new Dictionary<string, string>
        {
            { "hall", "Read the register" }, { "cliff", "Walk to the lookout" }, { "pale", "Go to Pim" }, { "assembly", "Join the vote" },
            { "shed", "Go to Delphine" }, { "eight", "Join the singers" }, { "leanto", "Go to Rafa" },
            { "watch", "Take watch" }, { "watchDawn", "Go to June" }, { "side", "Go to Tomas" }, { "hand", "Join your caller" },
            { "fire", "Join the fire" }, { "linnet", "Walk to the Linnet" }, { "pim", "Go to the bedrolls" },
            { "night", "Return to camp" }, { "dream", "Walk down the quay" }, { "quay", "Look for Ilse" },
            { "gangway", "Go to the gangway" }, { "berth", "Go to the berth" }, { "dawn", "Walk to the water" },
            { "morning", "Return to the fire" }, { "bakery", "Walk to Tomas" }
        };

        /// <summary>Night Eleven walk prompts that depend on the node, not just the place.</summary>
        public static readonly Dictionary<string, string> NodePrompts = new Dictionary<string, string>
        {
            { "teaSteal", "Go to the apron" }
        };

        /// <summary>Days 12-14 walk prompts that depend on the node.</summary>
        public static readonly Dictionary<string, string> ArcPrompts = new Dictionary<string, string>
        {
            { "broadcast", "Listen to the radio" }, { "bedside", "Join the family" }, { "watch", "Check on Pim" }
        };

        public static readonly Dictionary<string, string> Places = new Dictionary<string, string>
        {
            { "shed", "The net shed" }, { "eight", "The bedside evening" }, { "watch", "Keeping watch" },
            { "watchDawn", "First light in the shed" }, { "hand", "The night caller" }, { "side", "Beside Tomas" },
            { "leanto", "Rafa's lean-to" }, { "fire", "The beach fire" }, { "pim", "The bedrolls" },
            { "morning", "Morning at the fire" }, { "night", "The island camp" }, { "linnet", "The Linnet at the inlet" },
            { "dream", "Fishmarket Quay" }, { "quay", "Fishmarket Quay" }, { "gangway", "The gangway" },
            { "berth", "The Linnet’s berth" }, { "dawn", "First light on the quay" },
            { "bakery", "The dream bakery" }, { "hall", "Merrow school hall" }, { "cliff", "The cliff path" },
            { "pale", "The pale shore" }, { "assembly", "The vote on the beach" }
        };

        /// <summary>Who Isa walks up to in each place (the person the Godot walk prompt names or stages there).</summary>
        public static readonly Dictionary<string, string> PlaceFocus = new Dictionary<string, string>
        {
            { "shed", "Delphine" }, { "eight", "Bram" }, { "leanto", "Rafa" }, { "watchDawn", "June" },
            { "side", "Tomas" }, { "quay", "Ilse" }, { "gangway", "Matti" }, { "bakery", "Tomas" },
            { "pim", "Pim" }, { "pale", "Pim" }
        };

        /// <summary>Node-level focus that overrides the place's (a conversation inside a shared place).</summary>
        public static readonly Dictionary<string, string> NodeFocus = new Dictionary<string, string>
        {
            { "juneAsk", "June" }, { "tomasChoice", "Tomas" }
        };

        public static readonly Dictionary<string, string> ArcFocus = new Dictionary<string, string>
        {
            { "broadcast", "Oskar" }, { "bedside", "Femi" }, { "cliff", "Femi" }, { "firelight", "Oskar" },
            { "watch", "Pim" }, { "vote", "Rafa" }, { "last_word", "Rafa" }
        };

        /// <summary>Scene objects to walk to where nobody is the focus.</summary>
        public static readonly Dictionary<string, string> PlaceAnchors = new Dictionary<string, string>
        {
            { "linnet", "TheLinnet" }, { "berth", "TheLinnet" }, { "gangway", "TheLinnet" }, { "dawn", "HarborWater" }
        };

        /// <summary>Small rooms framed with the Godot build's close interior shot.</summary>
        public static readonly string[] Interiors = { "shed", "eight", "watch", "watchDawn", "side", "hand", "leanto" };

        /// <summary>Nodes that skip the walk (repeat visits and short transitions), as in the Godot build.</summary>
        public static readonly string[] AutoArriveNodes = { "tomasChoice", "dreamPick", "boarding", "morning", "night", "pim" };

        public static string LocationFor(string node, bool arc)
        {
            if (string.IsNullOrEmpty(node)) return "";
            string loc;
            if (arc) return ArcPlaces.TryGetValue(node, out loc) ? loc : "";
            return Locations.TryGetValue(node, out loc) ? loc : "";
        }

        public static string SceneFor(string location)
        {
            return location == "bakery" ? BakeryScene : QuayScene;
        }

        /// <summary>Routes one node. caller is the state's caller (for the "hand" place), ended is true at an ending.</summary>
        public static StageRoute Route(string node, bool arc, string caller, bool ended)
        {
            var r = new StageRoute();
            r.Node = node ?? "";
            r.Location = LocationFor(r.Node, arc);
            if (!r.HasLocation)
            {
                r.Scene = "";
                return r;
            }
            r.Scene = SceneFor(r.Location);

            string s;
            r.Place = Places.TryGetValue(r.Location, out s) ? s : "";
            r.Prompt = Walks.TryGetValue(r.Location, out s) ? s : "";
            if (arc)
            {
                if (ArcPrompts.TryGetValue(r.Node, out s)) r.Prompt = s;
            }
            else if (NodePrompts.TryGetValue(r.Node, out s))
            {
                r.Prompt = s;
            }

            if (arc && ArcFocus.TryGetValue(r.Node, out s)) r.Focus = s;
            else if (!arc && NodeFocus.TryGetValue(r.Node, out s)) r.Focus = s;
            else if (r.Location == "hand" && !string.IsNullOrEmpty(caller)) r.Focus = caller;
            else if (PlaceFocus.TryGetValue(r.Location, out s)) r.Focus = s;

            r.Anchor = PlaceAnchors.TryGetValue(r.Location, out s) ? s : "";

            if (r.Node == "teaAsk" || r.Node == "teaSteal") r.Shot = "tea";
            else if (r.Location == "pim") r.Shot = "bedrolls";
            else if (System.Array.IndexOf(Interiors, r.Location) >= 0) r.Shot = "interior";
            else r.Shot = "exterior";

            r.AutoArrive = ended || System.Array.IndexOf(AutoArriveNodes, r.Node) >= 0;
            return r;
        }
    }

    /// <summary>What the stage should do after one story step.</summary>
    public sealed class StageStep
    {
        public StageRoute Route;
        /// <summary>The place changed: show a new approach (walk) before the conversation.</summary>
        public bool NewPlace;
        /// <summary>The place lives in a different Unity scene than the one showing.</summary>
        public bool ChangeScene;
    }

    /// <summary>
    /// Tracks the place on screen across story steps, like the Godot build's location_key: staying in
    /// the same place keeps the conversation open; a new place asks for a fresh walk; a place in the
    /// other scene asks for a scene change. Nodes with no place keep the current scene.
    /// </summary>
    public sealed class StageRouter
    {
        public string CurrentLocation = "";
        public string CurrentScene;

        public StageRouter(string currentScene)
        {
            CurrentScene = string.IsNullOrEmpty(currentScene) ? StageRouting.QuayScene : currentScene;
        }

        public StageStep Advance(string node, bool arc, string caller, bool ended)
        {
            var step = new StageStep();
            step.Route = StageRouting.Route(node, arc, caller, ended);
            if (!step.Route.HasLocation)
            {
                CurrentLocation = "";
                return step;
            }
            step.NewPlace = step.Route.Location != CurrentLocation;
            step.ChangeScene = step.Route.Scene != CurrentScene;
            CurrentLocation = step.Route.Location;
            CurrentScene = step.Route.Scene;
            return step;
        }

        public void Reset()
        {
            CurrentLocation = "";
        }
    }
}
