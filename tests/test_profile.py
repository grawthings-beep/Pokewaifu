import json
from pathlib import Path
import unittest
from urllib.parse import unquote, urlsplit

ROOT = Path(__file__).resolve().parents[1]
MODELS = json.loads((ROOT / "config/models.json").read_text(encoding="utf-8"))["models"]
WAI = "waiANIMA_v10Base10.safetensors"
ENCODER = "qwen_3_06b_base.safetensors"
VAE = "qwen_image_vae.safetensors"
TURBO = "anima-turbo-lora-v0.2.safetensors"
SKIN = "anima/Skin Texture Detail.safetensors"


class ProfileTests(unittest.TestCase):
    def test_only_requested_weights(self):
        characters = {"Iono", "Lillie White", "Serena XY 000004", "Jasmine HGSS",
                      "Koharu", "Lana", "May ORAS", "Misty", "Skyla BW", "Whitney HGSS",
                      "Taunie ZA", "Canari ZA", "Dawn Handsfree", "Dawn V1.0 by Konan",
                      "Lisia ORAS", "Marnie SWSH",
                      "Pokemon XY 4", "Legends ZA", "Furina", "Hu Tao"}
        expected = {
            f"models/diffusion_models/{WAI}", f"models/text_encoders/{ENCODER}",
            f"models/vae/{VAE}", f"models/loras/{TURBO}", f"models/loras/{SKIN}",
            *(f"models/loras/anima/{n} - Anima.safetensors" for n in characters),
        }
        self.assertCountEqual([m["path"] for m in MODELS], expected)
        self.assertEqual(len(set(m["url"] for m in MODELS)), len(expected))
        for m in MODELS:
            self.assertTrue(m["enabled"])
            self.assertNotIn("legacy_paths", m)
            self.assertFalse(m["use_aria2"])
            self.assertEqual(urlsplit(m["url"]).hostname, "huggingface.co")
            self.assertEqual(m["headers"]["Authorization"], "Bearer ${HF_TOKEN}")
        self.assertEqual({Path(m["path"]).name for m in MODELS if m["required"]},
                         {WAI, ENCODER, VAE, TURBO, Path(SKIN).name})

    def test_poke_sources(self):
        prefix = "https://huggingface.co/uwgm/Poke/resolve/main/"
        actual = {m["url"][len(prefix):]: m["path"] for m in MODELS if m["url"].startswith(prefix)}
        expected = {"anima_iono": "Iono", "anima_lillie_white": "Lillie White",
                    "anima_serena_xy-000004": "Serena XY 000004",
                    "anima_jasmine_hgss": "Jasmine HGSS", "anima_koharu": "Koharu",
                    "anima_lana": "Lana", "anima_may_oras": "May ORAS",
                    "anima_misty": "Misty", "anima_skyla_bw": "Skyla BW",
                    "anima_whitney_hgss": "Whitney HGSS", "anima_taunie_za": "Taunie ZA",
                    "anima_canari_za": "Canari ZA", "anima_dawn_handsfree": "Dawn Handsfree",
                    "Dawn_AnimaV10_byKonan": "Dawn V1.0 by Konan",
                    "anima_lisia_oras": "Lisia ORAS", "anima_marnie_swsh": "Marnie SWSH",
                    "_pokemonxy_anima_4": "Pokemon XY 4", "legends_za": "Legends ZA",
                    "anima_furina": "Furina", "anima_hutao": "Hu Tao"}
        self.assertEqual(actual, {k + ".safetensors": f"models/loras/anima/{v} - Anima.safetensors"
                                  for k, v in expected.items()})
        skin = next(m for m in MODELS if m["path"] == f"models/loras/{SKIN}")
        self.assertTrue(unquote(skin["url"]).endswith("/@skintextureV1 (1).safetensors"))

    def test_batch_graph_and_both_passes(self):
        (file,) = (ROOT / "workflows").rglob("*.json")
        graph = json.loads(file.read_text(encoding="utf-8"))
        nodes = {n["id"]: n for n in graph["nodes"]}
        wires = {(dest, port): src for _, src, _, dest, port, _ in graph["links"]}
        def source(node, port):
            return nodes[wires[node["id"], port]]
        def one(kind):
            (node,) = (n for n in nodes.values() if n["type"] == kind)
            return node
        queue = one("AnimaPromptQueue")
        archiver = one("AnimaSaveQueueZip")
        decode = source(archiver, 0)
        self.assertEqual(decode["type"], "VAEDecode")
        second = source(decode, 0)
        scale = source(second, 3)
        self.assertEqual((scale["type"], scale["widgets_values"]), ("LatentUpscaleBy", ["bislerp", 1.5]))
        first = source(scale, 0)
        self.assertNotEqual(first["id"], second["id"])
        for sampler in (first, second):
            self.assertEqual(sampler["type"], "KSampler")
            positive = source(sampler, 1)
            self.assertEqual(source(positive, 1), queue)
            self.assertEqual(source(sampler, 4), queue)
            model = source(sampler, 0)
            for filename, strength in ((SKIN, 0.70), ("(none)", 0.90), (TURBO, 0.60)):
                self.assertEqual((model["type"], model["widgets_values"]),
                                 ("AnimaAppLoRA", [filename, strength]))
                model = source(model, 0)
            self.assertEqual(model, one("AnimaNegPipToggle"))
            self.assertEqual(source(model, 0)["widgets_values"][0], WAI)
            self.assertEqual(source(model, 1)["widgets_values"][0], ENCODER)
        self.assertEqual(source(decode, 1)["widgets_values"][0], VAE)
        self.assertEqual(source(archiver, 1), queue)
