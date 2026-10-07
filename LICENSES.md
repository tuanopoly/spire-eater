# Licences

Everything in the game that someone else made, with where it came from and the terms it
comes under. Checked on the date given.

| What | Where it is | Source | Licence | Checked |
| --- | --- | --- | --- | --- |
| Grass blade pictures (`grassleaf.png`, `accentleaf.png`) | `godot/sprites/grass/` | [Dylearn's 3D pixel-art grass demo](https://github.com/DylearnDev/Dylearn-3D-Pixel-Art-Grass-Demo), commit `7486b9b` | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Credit: "Grass assets by Dylearn". Changed: the game recolours them to the ground under each blade and scales them. | 2026-10-01 |
| Grass wind code (two diverging noises, stepped frame rate, location seed, `rotate_vec2`) | `godot/shaders/grass.gdshader` | The same demo | MIT, copyright (c) 2026 Dylearn. The notice is in the shader's header and in `godot/sprites/grass/LICENSE-Dylearn.txt`. | 2026-10-01 |
| Lilita One font | `godot/fonts/lilita-one.woff2` | [Google Fonts](https://fonts.google.com/specimen/Lilita+One), through `@fontsource/lilita-one` | SIL Open Font License 1.1, text at [openfontlicense.org](https://openfontlicense.org) | 2026-10-01 |
| Baloo 2 ExtraBold font, Vietnamese and Latin Extended parts, the fallback for letters Lilita One lacks | `godot/fonts/baloo2-*.woff2` | [Google Fonts](https://fonts.google.com/specimen/Baloo+2), through `@fontsource/baloo-2` 5.3.0 | SIL Open Font License 1.1, copyright 2019 The Baloo 2 Project Authors, text in `godot/fonts/OFL-Baloo2.txt` | 2026-10-02 |
| Bubble Sans font, the story's speech balloons | `godot/fonts/bubble-sans.otf` | [DaFont](https://www.dafont.com/bubble-sans.font), version 1.01, by Abay Emes and QR Type | SIL Open Font License 1.1, copyright 2025 The Bubble Sans Project Authors, text in `godot/fonts/OFL-BubbleSans.txt` | 2026-10-03 |
| Bangers font, the story's shouts | `godot/fonts/bangers.ttf` | [Google Fonts](https://fonts.google.com/specimen/Bangers), by Vernon Adams | SIL Open Font License 1.1, copyright 2010 The Bangers Project Authors, text in `godot/fonts/OFL-Bangers.txt` | 2026-10-03 |
| Textures, models and the sky | `godot/assets/polyhaven/` and the Blender bakes | [Poly Haven](https://polyhaven.com) | CC0, no credit required. The authors are listed in `godot/assets/polyhaven/CREDITS.md` and thanked in the game's credits. | 2026-10-02 |
| Jersey 10 font, the pixel numbers in the world | `godot/fonts/jersey-10.ttf` | [Google Fonts](https://fonts.google.com/specimen/Jersey+10), from [the Soft Type project](https://github.com/scfried/soft-type-jersey) | SIL Open Font License 1.1, copyright 2023 The Soft Type Project Authors, text in `godot/fonts/OFL-Jersey10.txt` | 2026-10-05 |
| The 28 sound effects | `godot/sounds/` | Made with ElevenLabs Sound Effects (`eleven_text_to_sound_v2`) on 2026-10-02 from prompts Claude wrote, picked by Tuan. | ElevenLabs output, made on Tuan's paid plan, which allows commercial use. | 2026-10-05 |
| The 5 music tracks | `godot/music/` | [Orchestral Music Pro](https://escalonamusic.itch.io/orchestralmusicpro) by Cristian Escalona (VGComposer), free on itch.io, human-composed. Tuan picked 5 tracks on 2026-10-07, each cut at the composer's loop points. | The pack's PDF: "Feel free to use this music on any project, commercial or not. There is no need to credit me". The author answered "yes" on the page to "Could I use these for commercial use?". Credited in the game anyway. | 2026-10-07 |
| Godot Engine 4.7, the game's engine, in every build | The web build's `index.js` and `index.wasm` | [godotengine.org](https://godotengine.org) | MIT, copyright (c) 2014-present Godot Engine contributors and (c) 2007-2014 Juan Linietsky, Ariel Manzur. The engine includes code under other licences. [Godot's guide](https://docs.godotengine.org/en/stable/about/complying_with_licenses.html) asks for a notice for FreeType, ENet and Mbed TLS. The full texts are at [godotengine.org/license](https://godotengine.org/license) and come from `Engine.get_license_text()` and `Engine.get_copyright_info()`. The credits name Godot with that link and give the FreeType credit. | 2026-10-05 |

The game's credits screen, when there is one, must say "Grass assets by Dylearn" with a link
to the CC BY 4.0 licence. The Waterfowl logo and models in Dylearn's demo are not licensed
for reuse and are not in this project.
