// DCoTE-mods - posing a character for a picture (dcotemod model export ... --pose NAME).
// The game's characters are stored in their bind pose, arms out to the sides. A pose turns the arm bones of the
// 3ds Max biped skeleton toward directions given relative to the character (up, out to its side, forward), then
// the skinned meshes follow as they do in the game. Poses: attention, clasped, behind, akimbo.
using System;
using System.Collections.Generic;
using System.Linq;
using System.Numerics;
using DCoTEMods.Formats;

namespace DCoTEMods
{
    internal static class CharacterPoses
    {
        // each pose: the upper arm's and the forearm's direction as (up, out to the side, forward)
        private static readonly Dictionary<string, (Vector3 Upper, Vector3 Fore)> Poses = new Dictionary<string, (Vector3, Vector3)>(StringComparer.OrdinalIgnoreCase)
        {
            // the elbows stand off the body and the hands meet in front of it or behind, so a heavy coat does not swallow them
            ["attention"] = (new Vector3(-1f, 0.16f, 0.03f), new Vector3(-1f, 0.06f, 0.22f)),
            ["clasped"] = (new Vector3(-1f, 0.26f, 0.42f), new Vector3(-0.05f, -0.5f, 1f)),
            ["behind"] = (new Vector3(-1f, 0.22f, -0.42f), new Vector3(0.15f, -0.6f, -0.75f)),
            ["akimbo"] = (new Vector3(-0.7f, 0.8f, -0.08f), new Vector3(-0.5f, -0.8f, 0.02f)),
        };

        public static IEnumerable<string> Names => Poses.Keys;

        public static void Apply(XbdObject o, string pose, bool report = false)
        {
            if (!Poses.TryGetValue(pose, out var p))
                throw new ToolException($"unknown pose '{pose}' ({string.Join(", ", Poses.Keys)})");
            var bones = new Dictionary<string, XbdNode>(StringComparer.OrdinalIgnoreCase);
            foreach (var s in o.Shapes.Where(s => s.Kind == "skinned"))
                for (int k = 0; k < s.BoneNames.Count && k < s.BoneNodes.Count; k++)
                {
                    var n = o.Nodes.FirstOrDefault(q => q.Id == s.BoneNodes[k] && q.Type == 1) ?? o.Nodes.FirstOrDefault(q => q.Id == s.BoneNodes[k]);
                    if (n != null) bones[s.BoneNames[k]] = n;
                }
            if (report)
                Console.WriteLine($"{o.Name}: bones {string.Join(", ", bones.Keys.OrderBy(k => k))}");
            XbdNode Bone(string end) => bones.FirstOrDefault(kv => kv.Key.EndsWith(end, StringComparison.OrdinalIgnoreCase)).Value;
            var head = Bone(" Head");
            var pelvis = Bone(" Pelvis") ?? Bone(" Spine");
            XbdNode lUpper = Bone("L UpperArm"), rUpper = Bone("R UpperArm");
            if (head == null || pelvis == null || lUpper == null || rUpper == null)
            {
                Console.WriteLine($"Note: {o.Name} has no biped arms to pose; it keeps its bind pose.");
                return;
            }
            var up = Vector3.Normalize(Pos(head) - Pos(pelvis));
            if (MathF.Abs(up.Z) > 0.9f) up = new Vector3(0, 0, MathF.Sign(up.Z));   // standing: the game's up, not the lean of the spine
            var left = Flat(Pos(lUpper) - Pos(rUpper), up);
            // forward: where the toes point from the foot, else across the shoulders
            XbdNode toe = Bone("L Toe0"), foot = Bone("L Foot");
            var forward = toe != null && foot != null ? Flat(Pos(toe) - Pos(foot), up) : Vector3.Zero;
            if (forward == Vector3.Zero)
                forward = Vector3.Normalize(Vector3.Cross(left, up));
            forward = Vector3.Normalize(forward - Vector3.Dot(forward, left) * left);
            if (report)
                Console.WriteLine($"up {up}, left {left}, forward {forward}");
            foreach (string side in new[] { "L", "R" })
            {
                var outward = side == "L" ? left : -left;
                Vector3 Dir(Vector3 d) => Vector3.Normalize(d.X * up + d.Y * outward + d.Z * forward);
                XbdNode upper = Bone(side + " UpperArm"), fore = Bone(side + " Forearm"), hand = Bone(side + " Hand");
                if (upper == null || fore == null)
                    continue;
                Aim(o, upper, fore, Dir(p.Upper));
                if (hand != null)
                    Aim(o, fore, hand, Dir(p.Fore));
            }
        }

        private static Vector3 Pos(XbdNode n) => n.World.Translation;

        private static Vector3 Flat(Vector3 v, Vector3 up)
        {
            var f = v - Vector3.Dot(v, up) * up;
            return f.LengthSquared() < 1e-8f ? Vector3.Zero : Vector3.Normalize(f);
        }

        // turns a bone about its joint so its child lies along dir, and moves everything under it along
        private static void Aim(XbdObject o, XbdNode bone, XbdNode child, Vector3 dir)
        {
            var at = Pos(bone);
            var now = Pos(child) - at;
            if (now.LengthSquared() < 1e-8f)
                return;
            now = Vector3.Normalize(now);
            float dot = Math.Clamp(Vector3.Dot(now, dir), -1f, 1f);
            var axis = Vector3.Cross(now, dir);
            if (axis.LengthSquared() < 1e-10f)
                return;
            var turn = Quaternion.CreateFromAxisAngle(Vector3.Normalize(axis), MathF.Acos(dot));
            // row vectors: to the joint, turn, back
            var move = Matrix4x4.CreateTranslation(-at) * Matrix4x4.CreateFromQuaternion(turn) * Matrix4x4.CreateTranslation(at);
            var world = bone.World * move;
            var parent = bone.Parent >= 0 && bone.Parent < o.Nodes.Count ? o.Nodes[bone.Parent].World : Matrix4x4.Identity;
            if (!Matrix4x4.Invert(parent, out var inv))
                return;
            bone.Local = world * inv;
            foreach (var n in o.Nodes)
                n.World = WorldOf(o, n, 0);
        }

        private static Matrix4x4 WorldOf(XbdObject o, XbdNode n, int depth)
        {
            if (n.Parent < 0 || n.Parent >= o.Nodes.Count || depth > o.Nodes.Count)
                return n.Local;
            return n.Local * WorldOf(o, o.Nodes[n.Parent], depth + 1);
        }
    }
}
