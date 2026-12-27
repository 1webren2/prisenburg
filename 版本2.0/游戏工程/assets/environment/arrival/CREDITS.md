# Arrival-route third-party art

## Project carriage revision (2026-11-08)

`carriage.png` is a project image_gen-generated covered travelling carriage, not LPC/DualR/Booom artwork. Original and full prompts are retained in `版本2.0/美术源文件/马车/covered_carriage_v1.png` and `版本2.0/美术研究/抵达修复_生成提示词.json`. Godot performs crop/nearest-neighbor packing. It replaces the grey carriage blockout in the current scene. The existing horse and its attribution below remain applicable. This is a parked asset; it has no driving/boarding animation.

Downloaded 2026-11-07 from the original OpenGameArt pages. Originals and archives remain in `版本2.0/美术源文件/第三方/LPC_Arrival/`.

## Castle, drawbridge, towers, windows and banners

“LPC castle” by Evert; wood elements by Lanea Zimmerman (Sharm), rounded towers derived from Xenodora's LPC-style well.
Source: https://opengameart.org/content/lpc-castle
Download: https://opengameart.org/sites/default/files/lpc_castle_2.png
Selected license: CC BY 3.0 — https://creativecommons.org/licenses/by/3.0/
Runtime file: `castle.png`, byte-identical original. Runtime region selection, placement, tint and bridge deformation differ from the source preview.

## Forest

“[LPC] Forest tiles” by Tuomo Untinen (Reemax), with Lanea Zimmerman (Sharm), Hyptosis, Johann C, Manuel Riecke (MrBeast), William Thompson and other contributors attributed in `forest-credits.txt` (retain the entire file).
Source: https://opengameart.org/content/lpc-forest-tiles
Archive: https://opengameart.org/sites/default/files/LPC_forest_0.zip
Selected license: CC BY-SA 3.0 — https://creativecommons.org/licenses/by-sa/3.0/
Runtime file: `forest.png`, original bytes retained. Atlas crops, tint, scale and layout are runtime adaptations under the same art license.

## Horse

“[LPC] Horses” by bluecarrot16, reworked by Jordan Irwin (AntumDeluge).
Source: https://opengameart.org/content/lpc-horses-rework
Original: https://opengameart.org/content/lpc-horses
Archive: https://opengameart.org/sites/default/files/horse-1.1.zip
Selected license: CC BY-SA 3.0 — https://creativecommons.org/licenses/by-sa/3.0/
Retain `horse-README.txt` and `horse-LICENSE.txt`. Runtime `horse.png` is the unchanged brown 64×85 atlas. This experiment uses one parked pose, not an animated horse/carriage system.

## Base terrain and trees

“Liberated Pixel Cup (LPC) Base Assets (sprites & map tiles)”, contributors as listed in `base-credits.txt` (retain the entire file). Dirt, trunk and treetop: Lanea Zimmerman (Sharm). Castle exterior floors: Daniel Armstrong (HughSpectrum). Full attribution breakdown is retained.
Source: https://opengameart.org/content/liberated-pixel-cup-lpc-base-assets-sprites-map-tiles
Archive: https://opengameart.org/sites/default/files/lpc_base_assets.zip
Selected license: CC BY-SA 3.0 — https://creativecommons.org/licenses/by-sa/3.0/
Runtime files: `dirt.png`, `castlefloors_outside.png`, `treetop.png`, `trunk.png`, original bytes retained. Cropping, tint and layout are runtime adaptations under the same art license.

## Existing interior art and characters

Hall flooring/furniture and the animated main door reuse `../lpc/`: keep its `CREDITS.md` and `upstream-credits.txt` with this package. The generic guard inherits `../../characters/generic_npcs_style_v2/CREDITS.md`; keep that notice too. Named character art is project material, not attributed to the above third-party artists.

## Packaging

Keep notices and applicable license texts with exported builds; Godot's default export does not guarantee Markdown/text inclusion. Attribution and ShareAlike obligations apply to the relevant art/adaptations; this notice does not relicense unrelated code, characters or narrative. No endorsement is implied. The temporary carriage blockout is project-drawn geometry, not a sourced finished carriage.
