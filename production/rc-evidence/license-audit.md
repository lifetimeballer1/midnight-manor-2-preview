# G8 — License / third-party audit (2026-12-09)

## Inventory (repo-wide filename scan)
| Component | License | File |
|---|---|---|
| Claude-Code-Game-Studios framework | MIT (© 2026 Donchitos) | `.claude/GAME-STUDIOS-LICENSE` |
| Godot Asset Placer 1.6.0 | MIT (© 2025 Roman Levinzon) | `addons/asset_placer/LICENSE` |
| Antz's Debug Menu 1.3.0 | MIT (© 2023-present Hugo Locurcio) | `addons/debug_menu/LICENSE.md` |
| Cinzel font (loading overlay) | SIL OFL 1.1 | `overlay/ui/loading/Cinzel-OFL.txt` |
| Quaternius universal animation GLB | CC0 1.0 | `thirdparty/universal_animation/License.txt` |
| Game art (310 GLBs/textures) | user-provided `Game Assets.blend`; no per-asset license file | `art/catalog.json`, `docs/ASSET_LIST.md` |
| Godot MCP Pro 1.16.0 | **no LICENSE file in repo** | `addons/godot_mcp/` |
| Funplay MCP 0.9.2 | **no LICENSE file in repo** | `addons/funplay_mcp/` |
| VFX Library 1.0.0 | **no LICENSE file in repo** | `addons/vfx_library/` |
| Manor Studio 0.1.0 | project-local (no separate license file) | `addons/manor_studio/` |

## Action taken (build hygiene)
Both export presets now use:
`exclude_filter="addons/godot_mcp/*,addons/funplay_mcp/*,addons/debug_menu/*,.claude/*,docs/*,tests/*,production/*,design/*,overlay/*"`.
A clean Web release export shrank from 25,610,236 to **19,257,016 bytes**;
the packed config has no MCP/DebugMenu autoloads, and the packed file list
has no `addons/godot_mcp`, `addons/funplay_mcp`, `addons/debug_menu`, tests
or docs. Runtime data (`data/*.json`) and `art/catalog.json` are still packed.
VFX Library remains enabled and shipped because `VFX`/`EnvVFX` are game
autoloads — its license status is therefore still an open item for release.

## Open items (G8 not fully closed)
1. Obtain license texts for `godot_mcp`, `funplay_mcp`, `vfx_library` and
   `manor_studio`, or confirm with the user that these are vendored dev tools
   they own/accept. They are stored in the repo but excluded from exports
   except VFX Library.
2. Document the user-provided art's redistribution terms (the source
   `Game Assets.blend` belongs to the user; `art/catalog.json` is authoritative).
3. Confirm the Cinzel OFL notice is retained wherever the loading overlay is
   shipped (currently only in the preview overlay, excluded from game export).
4. Re-run the export inspection after any filter change.
