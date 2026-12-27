# Arrival scene polish v1

The three PNG files in this folder are project image_gen outputs, not downloaded LPC art:

- `isabelle_seated.png`: scene-specific supported-cheek/table-elbow pose, based on the accepted project Isabelle sprite.
- `aubrey_wool.png`: scene-specific seated dark wool costume, based on the accepted project Aubrey model.
- `heirlooms.png`: maintained armour and sword wall display, no shield or invented heraldry. Godot selects separate regions for the two wall positions.

Original generated sources and the complete built-in image_gen prompts are retained in `版本2.0/美术源文件/场景精修_v1/生成记录.json`. SHA-256 values for sources and runtime files are included. `tools/prepare_arrival_polish.gd` performs alpha-threshold normalization, cropping and nearest-neighbour packing; it does not overwrite the approved character atlases.

Scene stonework still uses Evert et al.'s LPC Castle atlas, selected under CC BY 3.0. Other retained atlas objects come from the existing LPC interior/forest packages and keep their existing credits and licenses. Retain `../arrival/CREDITS.md`, `../lpc/CREDITS.md`, their complete upstream notices and applicable licenses. Runtime crop, placement, palette modulation and the new scene arrangement do not remove those obligations. The generated character art is not relabeled as third-party LPC art.

Table construction, benches, columns, rugs, tapestry motifs, material rules and the founder frame/composition study are editable Godot drawings. The founder's face is intentionally unresolved, not an approved canonical portrait.
