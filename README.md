# Moon Cresta · Annotated Z80 disassembly

**Nichibutsu · 1980 · Arcade parent set `mooncrst` · 16 KiB**

[MoonCresta_Annotated.asm](MoonCresta_Annotated.asm) covers the decrypted Z80 program from `$0000` to `$3FFF`. It includes the task scheduler, alien flight tables, rocket controls, docking tests, sound sequencer, attract mode and high-score registration.

One of the most interesting finds is an **enemy weapon that survived behind two single-byte returns**. The aliens still call the firing routine and the collision task still checks for a hit. Both calls return immediately. The code that follows explains how the weapon would have worked.

## Reading the listing

Start at `task_table` (`$038B`). Five consecutive words point to the routines that share the work of running the game. Follow the labels in this order to see how a stage advances, a shot moves and a collision changes the player's turn.

| Entry | Label | What to follow |
|---|---|---|
| `$3800` | `task_director` | Advance the stage clock and select the next wave |
| `$1000` | `task_aliens` | Update the eight alien slots and select flight paths |
| `$3000` | `task_player` | Read controls, move the rocket and service its guns |
| `$2000` | `task_collisions` | Test shots before ship contact and handle docking |
| `$0A7C` | `task_manager` | Manage turns, section losses and game over |

The hexadecimal address and instruction bytes appear in the right-hand comments. Search for a label followed by a colon to jump to its definition. Names are descriptive and were assigned during disassembly. Comments marked **PORT** describe the companion Python implementation. **CAPTURE** identifies observations from a MAME recording.

## The disabled enemy beam

The quickest way to investigate the beam is to search for `fire_beam:` and `ship_vs_beam:`. Each begins with the same instruction.

```asm
fire_beam:
        RET                               ; 1082 c9

ship_vs_beam:
        RET                               ; 216B c9
```

Read past those returns and a complete chain of events emerges.

1. **Choose a pair.** Bits 4 and 5 of the stage timer select one of four pairs of type-0 aliens. Both halves must be active, the first must be wandering and their X and Y coordinates must match exactly.
2. **Hold the attackers.** The firing routine writes `$FF` to offset `+$13` in both alien records. The check at `$13F3` stops them advancing along their paths.
3. **Draw the beam.** `move_beam` at `$10E7` advances the tip eight pixels per alien update. `draw_beam` at `$1142` leaves a trail of character cells. Once the tip reaches `$F7` or beyond, the routine clears the trail and releases the pair.
4. **Slow the ship.** The collision code checks the moving tip against each flying section. A hit at `$2246` loads `$FF` into RAM at `$822D`. The steering code at `$3058` and `$306B` then moves the ship one pixel per update instead of two. Another hit reloads the counter.

The effect lasts about 4.2 seconds of continuous play after the last contact. The beam does no direct damage and needs no extra fire button.

![A reconstructed beam from the leftmost Cold Eye reaching the player's rocket](docs/MoonCresta_Beam.png)

*Reconstruction in the companion Python version. The original drawing routine selects tile `$81`, which contains lettering in the released graphics. The cyan and white artwork is a replacement. Both original returns remain intact in this listing. Why the feature was disabled is unknown.*

## How the aliens fly

The four opening eyes occupy **eight 20-byte records** starting at `$8182`. Each pair shares an initial position and velocity. The odd slot reverses both sprite flip bits, so the halves form one eye while remaining separate targets.

The first two entries at `$1329` begin at X = 112, Y = 96. Subtract two from both coordinates for 16 steps and the pair arrives at (80, 64). That is also the position from which the first reconstructed beam fires.

### A flight path in eight bytes

The 96 records in `path_table` occupy 768 bytes from `$1C00` through `$1EFF`. To find a record, multiply its zero-based number by eight and add `$1C00`. Compare paths 2 and 3.

| Address | Delay | Heading | Duration | Turn | Vertical steps | Horizontal steps | Flags | Unused |
|---|---|---|---|---|---|---|---|---|
| `$1C10` | 01 | 01 | 1E | 01 | 01 | 02 | 00 | 00 |
| `$1C18` | 01 | 01 | 1E | FF | 01 | 02 | 00 | 00 |

Only the turn byte changes. Path 2 advances from heading 1 to 2. Path 3 adds −1 and wraps to heading 28. Follow `load_path` at `$1820`, `heading_to_velocity` at `$19CD` and `step_path` at `$1A20` to see how the two curves emerge.

![Flight paths 2 and 3 turn in opposite directions](docs/Paths.svg)

*The companion path sequencer traced both records from (120, 80). Each panel centres its own track. The first move is identical.*

### Why the aliens pause after a death

At `alien_retreat` (`$16DC`), types 0–2 start a 64-update countdown. The code at `$1700` advances the image towards `$24` and applies the following calculation to X and Y independently.

```text
position += 7 - (position >> 4)
```

For every coordinate from 112 through 127, the adjustment is zero. The survivors can therefore reach the centre and stop animating while the timer still has time left. In the first death in the reference recording, the final pattern remained still for 53 display refreshes.

## Other routines worth exploring

| Subject | Starting points | What to look for |
|---|---|---|
| Interrupts and sound | `nmi` at `$0066`, `music_tick` at `$039F`, `sfx_tick` at `$047A` | Tone scripts advance every refresh, effects every fourth refresh |
| Docking | `stage_docking` at `$3BE0`, `dock_steer` at `$307E`, `docking_test` at `$2250` | Steering changes velocity. The crash test takes priority where contact windows overlap |
| Attract mode | `stage_list` at `$38FE`, `stage_list_demo` at `$391A`, `demo_moves` at `$335A` | The demo enters docking immediately after launch and uses a 16-byte control stream |
| High scores | `check_hiscore` at `$2A00`, `enter_name` at `$2ADE`, `L2C84` | A tie skips the matching row but can still beat a lower score. Ten name characters are saved |

## Assembly and verification

The listing is a single source file. No external includes are required. From the repository root, the command for [SjASMPlus](https://github.com/z00m128/sjasmplus) is

```sh
sjasmplus --raw=out.bin MoonCresta_Annotated.asm
```

The expected output is **16,384 bytes**. File offsets correspond directly to addresses in the listing because the program begins at `ORG 0`.

For the annotation check, the contributed listing and this edition were assembled using pyz80 1.3.0 after converting hexadecimal literals and `EQU` labels to its syntax. The two outputs matched byte for byte. The SHA-256 below identifies that assembled comparison image.

```text
e873edcc5f292aa95f1636d9a7782b61e3e8eb78a1ae2dcb9a39076003e2ad8f
```

This comparison verifies that the annotation edits preserved the supplied program. The digest applies to the complete decrypted image. Individual ROM chips and the MAME ZIP have different checksums.

## Scope and credits

Moon Cresta was developed by Nichibutsu and released in 1980. This independent study builds on a contributed disassembly of the parent set. The annotations were expanded while tracing the routines for a native Python conversion and comparing behaviour with MAME.

The repository contains the annotated program listing and two illustrations. Running the arcade game requires the surrounding hardware or emulation, graphics and colour data. Clone sets, the Python game and compiled binaries are outside the scope of this repository.
