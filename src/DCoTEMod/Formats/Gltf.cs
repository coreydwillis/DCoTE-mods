// DCoTE-mods - a small glTF 2.0 writer (binary .glb, everything embedded) for the level and model converter.
using System;
using System.Collections.Generic;
using System.IO;
using System.Text;
using System.Text.Json;
using System.Text.Json.Nodes;

namespace DCoTEMods.Formats
{
    internal sealed class GltfBuilder
    {
        private readonly MemoryStream bin = new MemoryStream();
        private readonly JsonArray buffers = new JsonArray(), views = new JsonArray(), accessors = new JsonArray(),
            images = new JsonArray(), textures = new JsonArray(), samplers = new JsonArray(), materials = new JsonArray(),
            meshes = new JsonArray(), nodes = new JsonArray(), sceneNodes = new JsonArray();
        public readonly JsonObject Extras = new JsonObject();

        public GltfBuilder()
        {
            // repeat wrap, trilinear: what the game's level textures expect
            samplers.Add(new JsonObject { ["magFilter"] = 9729, ["minFilter"] = 9987, ["wrapS"] = 10497, ["wrapT"] = 10497 });
        }

        private int View(byte[] data, int? target)
        {
            while (bin.Length % 4 != 0) bin.WriteByte(0);
            var v = new JsonObject { ["buffer"] = 0, ["byteOffset"] = bin.Length, ["byteLength"] = data.Length };
            if (target.HasValue) v["target"] = target.Value;
            bin.Write(data, 0, data.Length);
            views.Add(v);
            return views.Count - 1;
        }

        public int Floats(float[] data, int components, bool bounds = false)
        {
            var bytes = new byte[data.Length * 4];
            Buffer.BlockCopy(data, 0, bytes, 0, bytes.Length);
            var a = new JsonObject
            {
                ["bufferView"] = View(bytes, 34962),
                ["componentType"] = 5126,
                ["count"] = data.Length / components,
                ["type"] = components switch { 1 => "SCALAR", 2 => "VEC2", 3 => "VEC3", _ => "VEC4" },
            };
            if (bounds && data.Length >= components)
            {
                var min = new float[components];
                var max = new float[components];
                for (int c = 0; c < components; c++) { min[c] = float.MaxValue; max[c] = float.MinValue; }
                for (int i = 0; i < data.Length; i++)
                {
                    int c = i % components;
                    if (data[i] < min[c]) min[c] = data[i];
                    if (data[i] > max[c]) max[c] = data[i];
                }
                a["min"] = Array(min);
                a["max"] = Array(max);
            }
            accessors.Add(a);
            return accessors.Count - 1;
        }

        public int Indices(uint[] data, int vertexCount)
        {
            byte[] bytes;
            int type;
            if (vertexCount <= 65535)
            {
                var s = new ushort[data.Length];
                for (int i = 0; i < data.Length; i++) s[i] = (ushort)data[i];
                bytes = new byte[s.Length * 2];
                Buffer.BlockCopy(s, 0, bytes, 0, bytes.Length);
                type = 5123;
            }
            else
            {
                bytes = new byte[data.Length * 4];
                Buffer.BlockCopy(data, 0, bytes, 0, bytes.Length);
                type = 5125;
            }
            accessors.Add(new JsonObject { ["bufferView"] = View(bytes, 34963), ["componentType"] = type, ["count"] = data.Length, ["type"] = "SCALAR" });
            return accessors.Count - 1;
        }

        private static JsonArray Array(float[] v)
        {
            var a = new JsonArray();
            foreach (float f in v) a.Add(f);
            return a;
        }

        /// <summary>Adds a PNG image and a texture that uses it; returns the texture index.</summary>
        public int Texture(byte[] png, string name)
        {
            images.Add(new JsonObject { ["bufferView"] = View(png, null), ["mimeType"] = "image/png", ["name"] = name });
            textures.Add(new JsonObject { ["source"] = images.Count - 1, ["sampler"] = 0, ["name"] = name });
            return textures.Count - 1;
        }

        public int Material(JsonObject material)
        {
            materials.Add(material);
            return materials.Count - 1;
        }

        public int Mesh(string name, JsonArray primitives)
        {
            meshes.Add(new JsonObject { ["name"] = name, ["primitives"] = primitives });
            return meshes.Count - 1;
        }

        /// <summary>Adds a node; parent -1 puts it at the top of the scene.</summary>
        public int Node(JsonObject node, int parent = -1)
        {
            nodes.Add(node);
            int index = nodes.Count - 1;
            if (parent < 0)
                sceneNodes.Add(index);
            else
            {
                var p = (JsonObject)nodes[parent];
                if (p["children"] is not JsonArray children)
                    p["children"] = children = new JsonArray();
                children.Add(index);
            }
            return index;
        }

        public byte[] ToGlb()
        {
            while (bin.Length % 4 != 0) bin.WriteByte(0);
            buffers.Add(new JsonObject { ["byteLength"] = bin.Length });
            var root = new JsonObject
            {
                ["asset"] = new JsonObject { ["version"] = "2.0", ["generator"] = Program.Version },
                ["scene"] = 0,
                ["scenes"] = new JsonArray(new JsonObject { ["nodes"] = sceneNodes }),
                ["nodes"] = nodes,
                ["meshes"] = meshes,
                ["buffers"] = buffers,
                ["bufferViews"] = views,
                ["accessors"] = accessors,
            };
            if (materials.Count > 0) root["materials"] = materials;
            if (textures.Count > 0)
            {
                root["images"] = images;
                root["textures"] = textures;
                root["samplers"] = samplers;
            }
            if (Extras.Count > 0) root["extras"] = Extras;
            byte[] json = Encoding.UTF8.GetBytes(root.ToJsonString(new JsonSerializerOptions { WriteIndented = false }));
            int jsonLen = (json.Length + 3) & ~3;
            var body = bin.ToArray();
            using var o = new MemoryStream();
            using var w = new BinaryWriter(o);
            w.Write(0x46546C67u); // glTF
            w.Write(2u);
            w.Write((uint)(12 + 8 + jsonLen + 8 + body.Length));
            w.Write((uint)jsonLen);
            w.Write(0x4E4F534Au); // JSON
            w.Write(json);
            for (int i = json.Length; i < jsonLen; i++) w.Write((byte)' ');
            w.Write((uint)body.Length);
            w.Write(0x004E4942u); // BIN
            w.Write(body);
            w.Flush();
            return o.ToArray();
        }
    }
}
