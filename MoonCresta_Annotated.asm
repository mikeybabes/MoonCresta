; ============================================================================
; MOON CRESTA - Nichibutsu 1980, original set ("mooncrst")
; Annotated Z80 disassembly of the decrypted program ROM ($0000-$3FFF)
;
; Assemble with sjasmplus --raw=out.bin MoonCresta_Annotated.asm
; Derived from the contributed listing. Labels are descriptive.
; This edition changes comments only. Both beam entry points retain RET.
;
; Reading routes (search by label or the hexadecimal address column)
;   Frame       nmi_body -> task_table -> task_director -> task_aliens
;   Flight      alien_enter -> alien_wander -> load_path -> step_path
;   Beam        fire_beam -> move_beam -> ship_vs_beam -> read_steering
;   Docking     stage_docking -> dock_steer -> docking_test -> docking_success
;   Demo        stage_list_demo -> L331B -> demo_moves
;   Scores      check_hiscore -> enter_name -> L2C84
; Notes marked PORT or CAPTURE describe the Python game or the supplied
; recording. They are separate from the behaviour established by the code.
; ============================================================================

; Object layouts
; Alien (20 bytes): +0 active +1 anim +2 path flags +3 y +4 x +5 state +6 timer
; +7 state initialised +8 step delay +9 delay counter +A vy +B vx +C steps +D heading
; +E duration +F turn direction +10 vertical persistence +11 horizontal persistence
; +13 is shared. Type 0 checks for $FF at $13F3. Type 4 uses it at $195A.
; Ship section (5 bytes): +0 state +3 y +4 x   state: 0 gone 1 flying 2 waiting to dock 3 off screen
; Shot (5 bytes): +0 active +3 y +4 x
; y grows down the (rotated) screen, x grows to the right.

        ORG 0

; ---- hardware ----
VRAM               EQU $9000
COLATTR            EQU $9800
SPRITES            EQU $9840
BULLETS            EQU $9860
IN0_BANK0          EQU $A000
BANK1              EQU $A001
BANK_EN            EQU $A002
LFO0               EQU $A004
LFO1               EQU $A005
LFO2               EQU $A006
LFO3               EQU $A007
IN1_HUM0           EQU $A800
HUM1               EQU $A801
HUM2               EQU $A802
NOISE              EQU $A803
FIRE               EQU $A805
VOL1               EQU $A806
VOL2               EQU $A807
DSW_NMI            EQU $B000
STARS              EQU $B004
FLIPX              EQU $B006
FLIPY              EQU $B007
WDOG_PITCH         EQU $B800

; ---- RAM ----
cur_task           EQU $8000
task_table_ptr     EQU $8002
exclusive          EQU $8004
frame_lo           EQU $8005
frame_hi           EQU $8006
sleep_arg          EQU $8007
task_sp            EQU $8009
task_flags         EQU $801D
task_sleep         EQU $8027
coin_pending       EQU $8031
credits            EQU $8032
life_lost          EQU $8033
game_started       EQU $8034
game_active        EQU $8035
dip_english        EQU $8036
coin_slot          EQU $8037
coins_per_credit   EQU $8038
coin_count         EQU $8039
credits_per_coin   EQU $803A
dip_cocktail       EQU $803C
bonus_at           EQU $803D
two_players        EQU $803F
cur_player         EQU $8040
other_ships_left   EQU $8041
hiscore_tbl        EQU $8042
hiname_tbl         EQU $8051
hiname_1           EQU $8054
ships_left         EQU $8097
score_hi           EQU $8098
score_mid          EQU $8099
score_lo           EQU $809A
stage              EQU $809B
stage_resume       EQU $809C
bonus_earned       EQU $809D
bonus_used         EQU $809E
p1_save            EQU $809F
p1_score           EQU $80A0
p2_save            EQU $80BE
p2_score           EQU $80BF
name_line          EQU $80DD
name_buf           EQU $80E0
name_cursor        EQU $80EB
name_len           EQU $80EC
name_char          EQU $80ED
hiscore_rank       EQU $80EE
tune_ptr           EQU $80EF
tune_count         EQU $80F1
tune_dur           EQU $80F2
tune_rep1          EQU $80F3
tune_rep2          EQU $80F4
tune_loop1         EQU $80F5
tune_loop2         EQU $80F7
tune_tempo         EQU $80F9
tune_flags         EQU $80FA
sfx_ptr            EQU $80FB
sfx_count          EQU $80FD
sfx_rep1           EQU $80FE
sfx_rep2           EQU $80FF
sfx_loop1          EQU $8100
sfx_loop2          EQU $8102
sfx_tempo          EQU $8104
ship1              EQU $8140
ship1_y            EQU $8143
ship1_x            EQU $8144
ship2              EQU $8145
ship2_y            EQU $8148
ship2_x            EQU $8149
ship3              EQU $814A
ship3_y            EQU $814D
ship3_x            EQU $814E
flame              EQU $814F
flame_anim         EQU $8150
dock_flame         EQU $8154
dock_flame_anim    EQU $8155
shots              EQU $8159
shot2              EQU $815E
shot3              EQU $8163
shot4              EQU $8168
shot5              EQU $816D
next_gun           EQU $8172
beam               EQU $8173
aliens             EQU $8182
dock_vel_x         EQU $8222
dock_vel_y         EQU $8223
dock_wait_x        EQU $8224
dock_wait_y        EQU $8225
stage_time_hi      EQU $8226
stage_time_lo      EQU $8227
ship_dx            EQU $8228
ship_dy            EQU $8229
target_dy          EQU $822A
ship_cx            EQU $822B
ship_cy            EQU $822C
slowed             EQU $822D
controls           EQU $822E
demo_idx           EQU $822F
clock_sec          EQU $8230
clock_tenth        EQU $8231
dock_bonus         EQU $8232
fire_held          EQU $8234
shot_y             EQU $8235
shot_x1            EQU $8236
shot_x2            EQU $8237
alien_idx          EQU $8239
alien_type         EQU $823A
stage_kind         EQU $823B
aliens_left        EQU $823C
max_divers         EQU $823D
divers             EQU $823E
alien_colour       EQU $823F
diver_colour       EQU $8240
rnd1               EQU $8241
rnd2               EQU $8242
rnd3               EQU $8243
rnd4               EQU $8244
rnd5               EQU $8245
rnd6               EQU $8246
rnd7               EQU $8247
beam_dx            EQU $824B
ship_as_tiles      EQU $824D
retreat            EQU $824E
stack_top          EQU $8400


; Power-on. NMI off, then clear RAM.
reset:
        XOR A                             ; 0000 af
        LD (DSW_NMI),A                    ; 0001 32 00 b0
        JP cold_start                     ; 0004 c3 ad 00
        DS 95                             ; 0007 unused

; VBLANK interrupt, 60 Hz. Kick watchdog, mask NMI.
nmi:
        PUSH AF                           ; 0066 f5
        LD A,(WDOG_PITCH)                 ; 0067 3a 00 b8
        XOR A                             ; 006A af
        LD (DSW_NMI),A                    ; 006B 32 00 b0
        POP AF                            ; 006E f1
        JP nmi_body                       ; 006F c3 de 00

; Back to attract mode: stars on, forget current task, rebuild scheduler.
warm_start:
        LD A,(WDOG_PITCH)                 ; 0072 3a 00 b8
        LD A,$01                          ; 0075 3e 01
        LD (STARS),A                      ; 0077 32 04 b0
        XOR A                             ; 007A af
        LD (DSW_NMI),A                    ; 007B 32 00 b0
        LD HL,$00FF                       ; 007E 21 ff 00
        LD (cur_task),HL                  ; 0081 22 00 80
        LD SP,stack_top                   ; 0084 31 00 84
        CALL set_task_table               ; 0087 cd 2b 01

; No game running: suspend the game tasks, run only the manager.
idle_start:
        XOR A                             ; 008A af
        LD (exclusive),A                  ; 008B 32 04 80
        CALL suspend_game_tasks           ; 008E cd cf 00
        JP scheduler                      ; 0091 c3 29 02

; Jumped to when play begins: wake tasks 0-3, suspend task 4 (manager).
start_playing:
        XOR A                             ; 0094 af
        LD (DSW_NMI),A                    ; 0095 32 00 b0
        XOR A                             ; 0098 af
        LD (exclusive),A                  ; 0099 32 04 80
        LD HL,task_flags                  ; 009C 21 1d 80
        LD A,$04                          ; 009F 3e 04
L00A1:
        LD (HL),$00                       ; 00A1 36 00
        INC HL                            ; 00A3 23
        DEC A                             ; 00A4 3d
        JP nz,L00A1                       ; 00A5 c2 a1 00
        LD (HL),$20                       ; 00A8 36 20
        JP scheduler                      ; 00AA c3 29 02

; Clear $8000-$83FF, silence sound, read DIP switches.
cold_start:
        LD HL,cur_task                    ; 00AD 21 00 80
        LD DE,$0400                       ; 00B0 11 00 04
L00B3:
        LD (HL),$00                       ; 00B3 36 00
        INC HL                            ; 00B5 23
        DEC DE                            ; 00B6 1b
        LD A,D                            ; 00B7 7a
        OR E                              ; 00B8 b3
        JP nz,L00B3                       ; 00B9 c2 b3 00
        LD SP,stack_top                   ; 00BC 31 00 84
        LD A,$0E                          ; 00BF 3e 0e
        CALL play_tune                    ; 00C1 cd 92 08
        LD A,$02                          ; 00C4 3e 02
        CALL play_sfx                     ; 00C6 cd 32 09
        CALL read_dips                    ; 00C9 cd 38 2f
        JP warm_start                     ; 00CC c3 72 00

; Tasks 0-3 get flag $20 (suspended), task 4 gets $40 (due).
suspend_game_tasks:
        LD HL,task_flags                  ; 00CF 21 1d 80
        LD A,$04                          ; 00D2 3e 04
L00D4:
        LD (HL),$20                       ; 00D4 36 20
        INC HL                            ; 00D6 23
        DEC A                             ; 00D7 3d
        JP nz,L00D4                       ; 00D8 c2 d4 00
        LD (HL),$40                       ; 00DB 36 40
        RET                               ; 00DD c9

; Save interrupted task, then the per-frame work: coins, sound, sleepers, scheduling.
nmi_body:
        PUSH AF                           ; 00DE f5
        PUSH BC                           ; 00DF c5
        PUSH DE                           ; 00E0 d5
        PUSH HL                           ; 00E1 e5
        PUSH IX                           ; 00E2 dd e5
        PUSH IY                           ; 00E4 fd e5
        CALL save_context                 ; 00E6 cd 32 01
        LD A,(WDOG_PITCH)                 ; 00E9 3a 00 b8
        LD SP,stack_top                   ; 00EC 31 00 84
        LD A,(credits_per_coin)           ; 00EF 3a 3a 80
        CP $04                            ; 00F2 fe 04
        JP nz,L00FA                       ; 00F4 c2 fa 00
        LD (credits),A                    ; 00F7 32 32 80
L00FA:
        NOP                               ; 00FA 00
        LD HL,frame_lo                    ; 00FB 21 05 80
        INC (HL)                          ; 00FE 34
        LD A,(HL)                         ; 00FF 7e
        OR A                              ; 0100 b7
        JP nz,L0106                       ; 0101 c2 06 01
        INC HL                            ; 0104 23
        INC (HL)                          ; 0105 34
L0106:
        CALL music_tick                   ; 0106 cd 9f 03
        LD A,(frame_lo)                   ; 0109 3a 05 80
        AND $03                           ; 010C e6 03
        JP nz,L0114                       ; 010E c2 14 01
        CALL sfx_tick                     ; 0111 cd 7a 04
L0114:
        CALL poll_coins                   ; 0114 cd 4d 01
        CALL tick_sleepers                ; 0117 cd d6 01
        LD A,(life_lost)                  ; 011A 3a 33 80
        AND $01                           ; 011D e6 01
        JP nz,idle_start                  ; 011F c2 8a 00
        CALL mark_due                     ; 0122 cd f2 01
        CALL mark_due                     ; 0125 cd f2 01
        JP scheduler                      ; 0128 c3 29 02

set_task_table:
        LD HL,task_table                  ; 012B 21 8b 03
        LD (task_table_ptr),HL            ; 012E 22 02 80
        RET                               ; 0131 c9

; Remember the stack pointer of the task that was interrupted in task_sp[cur_task].
save_context:
        LD (sleep_arg),A                  ; 0132 32 07 80
        LD HL,(cur_task)                  ; 0135 2a 00 80
        LD A,L                            ; 0138 7d
        CP $FF                            ; 0139 fe ff
        RET z                             ; 013B c8
        LD DE,task_sp                     ; 013C 11 09 80
        ADD HL,HL                         ; 013F 29
        ADD HL,DE                         ; 0140 19
        EX DE,HL                          ; 0141 eb
        LD HL,$0000                       ; 0142 21 00 00
        ADD HL,SP                         ; 0145 39
        INC HL                            ; 0146 23
        INC HL                            ; 0147 23
        EX DE,HL                          ; 0148 eb
        LD (HL),E                         ; 0149 73
        INC HL                            ; 014A 23
        LD (HL),D                         ; 014B 72
        RET                               ; 014C c9

; Coin is credited when the switch is RELEASED. Max 50 credits.
poll_coins:
        LD A,(IN0_BANK0)                  ; 014D 3a 00 a0
        AND $01                           ; 0150 e6 01
        JP nz,L01C0                       ; 0152 c2 c0 01
        LD A,(IN0_BANK0)                  ; 0155 3a 00 a0
        AND $02                           ; 0158 e6 02
        JP nz,L01CB                       ; 015A c2 cb 01
        LD A,(coin_pending)               ; 015D 3a 31 80
        OR A                              ; 0160 b7
        RET z                             ; 0161 c8
        LD A,(coin_slot)                  ; 0162 3a 37 80
        OR A                              ; 0165 b7
        JP z,L018D                        ; 0166 ca 8d 01
        LD A,(credits)                    ; 0169 3a 32 80
        CP $50                            ; 016C fe 50
        JP nc,L017A                       ; 016E d2 7a 01
        LD B,A                            ; 0171 47
        LD A,(credits_per_coin)           ; 0172 3a 3a 80
        ADD A,B                           ; 0175 80
        DAA                               ; 0176 27
        LD (credits),A                    ; 0177 32 32 80
L017A:
        XOR A                             ; 017A af
        LD (coin_pending),A               ; 017B 32 31 80
        CALL draw_credit                  ; 017E cd 61 0e
        LD A,(game_active)                ; 0181 3a 35 80
        OR A                              ; 0184 b7
        RET nz                            ; 0185 c0
        XOR A                             ; 0186 af
        LD (exclusive),A                  ; 0187 32 04 80
        JP warm_start                     ; 018A c3 72 00
L018D:
        LD A,(coin_count)                 ; 018D 3a 39 80
        INC A                             ; 0190 3c
        LD (coin_count),A                 ; 0191 32 39 80
        LD B,A                            ; 0194 47
        XOR A                             ; 0195 af
        LD (coin_pending),A               ; 0196 32 31 80
        LD A,(coins_per_credit)           ; 0199 3a 38 80
        CP B                              ; 019C b8
        RET nz                            ; 019D c0
        LD A,$00                          ; 019E 3e 00
        LD (coin_count),A                 ; 01A0 32 39 80
        LD A,(credits)                    ; 01A3 3a 32 80
        CP $50                            ; 01A6 fe 50
        JP nc,L01B1                       ; 01A8 d2 b1 01
        ADD A,$01                         ; 01AB c6 01
        DAA                               ; 01AD 27
        LD (credits),A                    ; 01AE 32 32 80
L01B1:
        CALL draw_credit                  ; 01B1 cd 61 0e
        LD A,(game_active)                ; 01B4 3a 35 80
        OR A                              ; 01B7 b7
        RET nz                            ; 01B8 c0
        XOR A                             ; 01B9 af
        LD (exclusive),A                  ; 01BA 32 04 80
        JP warm_start                     ; 01BD c3 72 00
L01C0:
        LD A,$00                          ; 01C0 3e 00
        LD (coin_slot),A                  ; 01C2 32 37 80
        LD A,$01                          ; 01C5 3e 01
        LD (coin_pending),A               ; 01C7 32 31 80
        RET                               ; 01CA c9
L01CB:
        LD A,$01                          ; 01CB 3e 01
        LD (coin_slot),A                  ; 01CD 32 37 80
        LD A,$01                          ; 01D0 3e 01
        LD (coin_pending),A               ; 01D2 32 31 80
        RET                               ; 01D5 c9

; Count down each task_sleep; at 0 clear the sleeping bit ($10).
tick_sleepers:
        LD B,$0A                          ; 01D6 06 0a
        LD HL,task_sleep                  ; 01D8 21 27 80
        LD DE,task_flags                  ; 01DB 11 1d 80
L01DE:
        XOR A                             ; 01DE af
        CP (HL)                           ; 01DF be
        JP z,L01E7                        ; 01E0 ca e7 01
        DEC (HL)                          ; 01E3 35
        JP nz,L01EB                       ; 01E4 c2 eb 01
L01E7:
        LD A,(DE)                         ; 01E7 1a
        AND $EF                           ; 01E8 e6 ef
        LD (DE),A                         ; 01EA 12
L01EB:
        INC HL                            ; 01EB 23
        INC DE                            ; 01EC 13
        DEC B                             ; 01ED 05
        JP nz,L01DE                       ; 01EE c2 de 01
        RET                               ; 01F1 c9

; Set $40 (due) on tasks 0,1,2 every frame, but on task 3 only when frame bit 0 = 0.
; So collisions are tested at 30 Hz, everything else at 60 Hz.
; (The AND 0 instructions are frame-divider masks left at "every frame".)
mark_due:
        LD HL,task_flags                  ; 01F2 21 1d 80
        LD A,(frame_lo)                   ; 01F5 3a 05 80
        AND $00                           ; 01F8 e6 00
        JP nz,L0201                       ; 01FA c2 01 02
        LD A,(HL)                         ; 01FD 7e
        OR $40                            ; 01FE f6 40
        LD (HL),A                         ; 0200 77
L0201:
        INC HL                            ; 0201 23
        LD A,(frame_lo)                   ; 0202 3a 05 80
        AND $00                           ; 0205 e6 00
        JP nz,L020E                       ; 0207 c2 0e 02
        LD A,(HL)                         ; 020A 7e
        OR $40                            ; 020B f6 40
        LD (HL),A                         ; 020D 77
L020E:
        INC HL                            ; 020E 23
        LD A,(frame_lo)                   ; 020F 3a 05 80
        AND $00                           ; 0212 e6 00
        JP nz,L021B                       ; 0214 c2 1b 02
        LD A,(HL)                         ; 0217 7e
        OR $40                            ; 0218 f6 40
        LD (HL),A                         ; 021A 77
L021B:
        INC HL                            ; 021B 23
        LD A,(frame_lo)                   ; 021C 3a 05 80
        AND $01                           ; 021F e6 01
        JP nz,L0228                       ; 0221 c2 28 02
        LD A,(HL)                         ; 0224 7e
        OR $40                            ; 0225 f6 40
        LD (HL),A                         ; 0227 77
L0228:
        RET                               ; 0228 c9

; Pick the first task that is due, not sleeping and not suspended.
; task_flags: $80 = interrupted, has saved context  $40 = due  $20 = suspended  $10 = sleeping
; If exclusive<>0 only the current task runs: this is how the game "freezes" for explosions.
scheduler:
        LD A,(WDOG_PITCH)                 ; 0229 3a 00 b8
        LD A,(exclusive)                  ; 022C 3a 04 80
        OR A                              ; 022F b7
        JP nz,resume_task                 ; 0230 c2 6c 02
        LD A,$FF                          ; 0233 3e ff
        LD (cur_task),A                   ; 0235 32 00 80

; NMI window: the only place interrupts get in while idle.
sched_idle:
        NOP                               ; 0238 00
        XOR A                             ; 0239 af
        LD (DSW_NMI),A                    ; 023A 32 00 b0
        LD A,$01                          ; 023D 3e 01
        LD (DSW_NMI),A                    ; 023F 32 00 b0
        NOP                               ; 0242 00
        LD BC,$0F00                       ; 0243 01 00 0f
        LD HL,task_flags                  ; 0246 21 1d 80
L0249:
        LD A,(HL)                         ; 0249 7e
        AND $30                           ; 024A e6 30
        JP nz,L0255                       ; 024C c2 55 02
        LD A,(HL)                         ; 024F 7e
        AND $C0                           ; 0250 e6 c0
        JP nz,L025E                       ; 0252 c2 5e 02
L0255:
        INC HL                            ; 0255 23
        INC C                             ; 0256 0c
        DEC B                             ; 0257 05
        JP nz,L0249                       ; 0258 c2 49 02
        JP sched_idle                     ; 025B c3 38 02
L025E:
        XOR A                             ; 025E af
        LD (DSW_NMI),A                    ; 025F 32 00 b0
        LD A,C                            ; 0262 79
        LD (cur_task),A                   ; 0263 32 00 80
        LD A,(HL)                         ; 0266 7e
        AND $80                           ; 0267 e6 80
        JP z,launch_task                  ; 0269 ca 8c 02

; Has a saved context: restore every register and return into the task.
resume_task:
        LD HL,(cur_task)                  ; 026C 2a 00 80
        LD DE,task_sp                     ; 026F 11 09 80
        ADD HL,HL                         ; 0272 29
        ADD HL,DE                         ; 0273 19
        LD E,(HL)                         ; 0274 5e
        INC HL                            ; 0275 23
        LD D,(HL)                         ; 0276 56
        EX DE,HL                          ; 0277 eb
        LD SP,HL                          ; 0278 f9
        POP IY                            ; 0279 fd e1
        POP IX                            ; 027B dd e1
        POP HL                            ; 027D e1
        POP DE                            ; 027E d1
        POP BC                            ; 027F c1
        XOR A                             ; 0280 af
        LD (DSW_NMI),A                    ; 0281 32 00 b0
        LD A,$01                          ; 0284 3e 01
        LD (DSW_NMI),A                    ; 0286 32 00 b0
        POP AF                            ; 0289 f1
        RETN                              ; 028A ed 45

; Fresh start: load the task's own stack and jump to its entry point.
launch_task:
        LD (HL),$80                       ; 028C 36 80
        LD HL,(cur_task)                  ; 028E 2a 00 80
        LD DE,stack_table                 ; 0291 11 95 03
        ADD HL,HL                         ; 0294 29
        ADD HL,DE                         ; 0295 19
        LD E,(HL)                         ; 0296 5e
        INC HL                            ; 0297 23
        LD D,(HL)                         ; 0298 56
        EX DE,HL                          ; 0299 eb
        LD SP,HL                          ; 029A f9
        LD HL,(cur_task)                  ; 029B 2a 00 80
        EX DE,HL                          ; 029E eb
        LD HL,(task_table_ptr)            ; 029F 2a 02 80
        ADD HL,DE                         ; 02A2 19
        ADD HL,DE                         ; 02A3 19
        LD E,(HL)                         ; 02A4 5e
        INC HL                            ; 02A5 23
        LD D,(HL)                         ; 02A6 56
        EX DE,HL                          ; 02A7 eb
        XOR A                             ; 02A8 af
        LD (DSW_NMI),A                    ; 02A9 32 00 b0
        LD A,$01                          ; 02AC 3e 01
        LD (DSW_NMI),A                    ; 02AE 32 00 b0

; The only computed jump in the whole program.
launch_jump:
        JP (HL)                           ; 02B1 e9

; Wait A ticks. The original path at sys_sleep yielded to other tasks, but the test at $02C5
; looks patched to an unconditional JP, so this is now a busy loop (NMIs still run).
sys_wait:
        PUSH AF                           ; 02B2 f5
        XOR A                             ; 02B3 af
        LD (DSW_NMI),A                    ; 02B4 32 00 b0
        POP AF                            ; 02B7 f1
        PUSH AF                           ; 02B8 f5
        PUSH BC                           ; 02B9 c5
        PUSH DE                           ; 02BA d5
        PUSH HL                           ; 02BB e5
        PUSH IX                           ; 02BC dd e5
        PUSH IY                           ; 02BE fd e5
        PUSH AF                           ; 02C0 f5
        LD A,(exclusive)                  ; 02C1 3a 04 80
        OR A                              ; 02C4 b7
        JP wait_busy                      ; 02C5 c3 e8 02

; UNREACHED: the real cooperative sleep.
sys_sleep:
        POP AF                            ; 02C8 f1
        CALL save_context                 ; 02C9 cd 32 01
        LD SP,stack_top                   ; 02CC 31 00 84
        LD HL,(cur_task)                  ; 02CF 2a 00 80
        LD DE,task_sleep                  ; 02D2 11 27 80
        ADD HL,DE                         ; 02D5 19
        LD A,(sleep_arg)                  ; 02D6 3a 07 80
        LD (HL),A                         ; 02D9 77
        LD HL,(cur_task)                  ; 02DA 2a 00 80
        LD DE,task_flags                  ; 02DD 11 1d 80
        ADD HL,DE                         ; 02E0 19
        LD A,(HL)                         ; 02E1 7e
        OR $10                            ; 02E2 f6 10
        LD (HL),A                         ; 02E4 77
        JP scheduler                      ; 02E5 c3 29 02

wait_busy:
        XOR A                             ; 02E8 af
        LD (DSW_NMI),A                    ; 02E9 32 00 b0
        LD A,$01                          ; 02EC 3e 01
        LD (DSW_NMI),A                    ; 02EE 32 00 b0
        POP AF                            ; 02F1 f1
L02F2:
        SUB $01                           ; 02F2 d6 01
        JP c,L0307                        ; 02F4 da 07 03
        PUSH AF                           ; 02F7 f5
        LD HL,$0100                       ; 02F8 21 00 01
L02FB:
        PUSH HL                           ; 02FB e5
        POP HL                            ; 02FC e1
        DEC HL                            ; 02FD 2b
        LD A,H                            ; 02FE 7c
        OR L                              ; 02FF b5
        JP nz,L02FB                       ; 0300 c2 fb 02
        POP AF                            ; 0303 f1
        JP L02F2                          ; 0304 c3 f2 02
L0307:
        POP IY                            ; 0307 fd e1
        POP IX                            ; 0309 dd e1
        POP HL                            ; 030B e1
        POP DE                            ; 030C d1
        POP BC                            ; 030D c1
        POP AF                            ; 030E f1
        RET                               ; 030F c9

; Task is done for this frame: clear $80 and return to the scheduler.
sys_exit:
        XOR A                             ; 0310 af
        LD (DSW_NMI),A                    ; 0311 32 00 b0
        LD HL,(cur_task)                  ; 0314 2a 00 80
        LD DE,task_flags                  ; 0317 11 1d 80
        ADD HL,DE                         ; 031A 19
        LD A,(HL)                         ; 031B 7e
        AND $7F                           ; 031C e6 7f
        LD (HL),A                         ; 031E 77
        JP scheduler                      ; 031F c3 29 02

; UNREACHED.
sys_suspend:
        PUSH AF                           ; 0322 f5
        XOR A                             ; 0323 af
        LD (DSW_NMI),A                    ; 0324 32 00 b0
        PUSH BC                           ; 0327 c5
        PUSH DE                           ; 0328 d5
        PUSH HL                           ; 0329 e5
        PUSH IX                           ; 032A dd e5
        PUSH IY                           ; 032C fd e5
        CALL save_context                 ; 032E cd 32 01
        LD SP,stack_top                   ; 0331 31 00 84
        LD HL,task_flags                  ; 0334 21 1d 80
        LD D,$00                          ; 0337 16 00
        LD A,(sleep_arg)                  ; 0339 3a 07 80
        LD E,A                            ; 033C 5f
        ADD HL,DE                         ; 033D 19
        LD A,(HL)                         ; 033E 7e
        OR $20                            ; 033F f6 20
        LD (HL),A                         ; 0341 77
        JP scheduler                      ; 0342 c3 29 02

; UNREACHED.
sys_set_due:
        PUSH AF                           ; 0345 f5
        XOR A                             ; 0346 af
        LD (DSW_NMI),A                    ; 0347 32 00 b0
        PUSH BC                           ; 034A c5
        PUSH DE                           ; 034B d5
        PUSH HL                           ; 034C e5
        PUSH IX                           ; 034D dd e5
        PUSH IY                           ; 034F fd e5
        CALL save_context                 ; 0351 cd 32 01
        LD SP,stack_top                   ; 0354 31 00 84
        LD HL,task_flags                  ; 0357 21 1d 80
        LD D,$00                          ; 035A 16 00
        LD A,(sleep_arg)                  ; 035C 3a 07 80
        LD E,A                            ; 035F 5f
        ADD HL,DE                         ; 0360 19
        LD A,(HL)                         ; 0361 7e
        OR $40                            ; 0362 f6 40
        LD (HL),A                         ; 0364 77
        JP scheduler                      ; 0365 c3 29 02

; UNREACHED.
sys_resume:
        PUSH AF                           ; 0368 f5
        XOR A                             ; 0369 af
        LD (DSW_NMI),A                    ; 036A 32 00 b0
        PUSH BC                           ; 036D c5
        PUSH DE                           ; 036E d5
        PUSH HL                           ; 036F e5
        PUSH IX                           ; 0370 dd e5
        PUSH IY                           ; 0372 fd e5
        CALL save_context                 ; 0374 cd 32 01
        LD SP,stack_top                   ; 0377 31 00 84
        LD HL,task_flags                  ; 037A 21 1d 80
        LD D,$00                          ; 037D 16 00
        LD A,(sleep_arg)                  ; 037F 3a 07 80
        LD E,A                            ; 0382 5f
        ADD HL,DE                         ; 0383 19
        LD A,(HL)                         ; 0384 7e
        AND $DF                           ; 0385 e6 df
        LD (HL),A                         ; 0387 77
        JP scheduler                      ; 0388 c3 29 02

; Entry points: director, aliens, player, collisions, manager
; Five 16-bit entry addresses begin at $038B, followed by the stack table.
; The order explains why a shot can retire a target before contact is tested.
task_table:
        DW task_director                  ; 038B
        DW task_aliens                    ; 038D
        DW task_player                    ; 038F
        DW task_collisions                ; 0391
        DW task_manager                   ; 0393

; Stack tops (task 4 shares task 0's stack; they never run together)
stack_table:
        DW $83E0                          ; 0395
        DW $83A8                          ; 0397
        DW $8370                          ; 0399
        DW $8338                          ; 039B
        DW $83E0                          ; 039D

; Tune interpreter, called every frame. Script bytes:
;  $F8 v  volume: bit0->VOL1, bit1->VOL2, rest->tune_flags (1 = notes have a duration byte,
;         2/4 = lock out lower-priority tunes)
;  $FA n / $FB  repeat block n times      $FC n / $FD  outer repeat
;  $FE  stop      anything else (including $FF = silence) goes straight to the pitch latch
; PORT game/scripts.py expands the scripts before playback. game/audio.py
; keeps their priority flags on the interrupt clock. See the $0892 request gate.
music_tick:
        NOP                               ; 039F 00
        LD HL,(tune_ptr)                  ; 03A0 2a ef 80
        LD A,(HL)                         ; 03A3 7e
        AND $F8                           ; 03A4 e6 f8
        CP $F8                            ; 03A6 fe f8
        JP nz,L0439                       ; 03A8 c2 39 04
        LD A,(HL)                         ; 03AB 7e
        CP $FF                            ; 03AC fe ff
        JP z,L0439                        ; 03AE ca 39 04
        CP $F8                            ; 03B1 fe f8
        JP nz,L03CA                       ; 03B3 c2 ca 03
        INC HL                            ; 03B6 23
        LD A,(HL)                         ; 03B7 7e
        LD (VOL1),A                       ; 03B8 32 06 a8
        RRCA                              ; 03BB 0f
        LD (VOL2),A                       ; 03BC 32 07 a8
        RRCA                              ; 03BF 0f
        LD (tune_flags),A                 ; 03C0 32 fa 80
        INC HL                            ; 03C3 23
        LD (tune_ptr),HL                  ; 03C4 22 ef 80
        JP L0479                          ; 03C7 c3 79 04
L03CA:
        CP $FA                            ; 03CA fe fa
        JP nz,L03DB                       ; 03CC c2 db 03
        INC HL                            ; 03CF 23
        LD A,(HL)                         ; 03D0 7e
        LD (tune_rep1),A                  ; 03D1 32 f3 80
        INC HL                            ; 03D4 23
        LD (tune_loop1),HL                ; 03D5 22 f5 80
        JP L03F8                          ; 03D8 c3 f8 03
L03DB:
        CP $FB                            ; 03DB fe fb
        JP nz,L0403                       ; 03DD c2 03 04
        LD A,(tune_rep1)                  ; 03E0 3a f3 80
        CP $00                            ; 03E3 fe 00
        JP z,L03F8                        ; 03E5 ca f8 03
        LD HL,(tune_loop1)                ; 03E8 2a f5 80
        LD (tune_ptr),HL                  ; 03EB 22 ef 80
        LD A,(tune_rep1)                  ; 03EE 3a f3 80
        DEC A                             ; 03F1 3d
        LD (tune_rep1),A                  ; 03F2 32 f3 80
        JP L0479                          ; 03F5 c3 79 04
L03F8:
        LD HL,(tune_ptr)                  ; 03F8 2a ef 80
        INC HL                            ; 03FB 23
        INC HL                            ; 03FC 23
        LD (tune_ptr),HL                  ; 03FD 22 ef 80
        JP L0479                          ; 0400 c3 79 04
L0403:
        CP $FC                            ; 0403 fe fc
        JP nz,L0414                       ; 0405 c2 14 04
        INC HL                            ; 0408 23
        LD A,(HL)                         ; 0409 7e
        LD (tune_rep2),A                  ; 040A 32 f4 80
        INC HL                            ; 040D 23
        LD (tune_loop2),HL                ; 040E 22 f7 80
        JP L03F8                          ; 0411 c3 f8 03
L0414:
        CP $FD                            ; 0414 fe fd
        JP nz,L0431                       ; 0416 c2 31 04
        LD A,(tune_rep2)                  ; 0419 3a f4 80
        CP $00                            ; 041C fe 00
        JP z,L03F8                        ; 041E ca f8 03
        LD HL,(tune_loop2)                ; 0421 2a f7 80
        LD (tune_ptr),HL                  ; 0424 22 ef 80
        LD A,(tune_rep2)                  ; 0427 3a f4 80
        DEC A                             ; 042A 3d
        LD (tune_rep2),A                  ; 042B 32 f4 80
        JP L0479                          ; 042E c3 79 04
L0431:
        CP $FE                            ; 0431 fe fe
        JP nz,L03F8                       ; 0433 c2 f8 03
        JP L0479                          ; 0436 c3 79 04
L0439:
        LD A,(HL)                         ; 0439 7e
        LD (WDOG_PITCH),A                 ; 043A 32 00 b8
        LD A,(tune_tempo)                 ; 043D 3a f9 80
        LD B,A                            ; 0440 47
        LD A,(tune_count)                 ; 0441 3a f1 80
        INC A                             ; 0444 3c
        LD (tune_count),A                 ; 0445 32 f1 80
        CP B                              ; 0448 b8
        JP c,L0479                        ; 0449 da 79 04
        XOR A                             ; 044C af
        LD (tune_count),A                 ; 044D 32 f1 80
        LD A,(tune_flags)                 ; 0450 3a fa 80
        AND $01                           ; 0453 e6 01
        JP nz,L0462                       ; 0455 c2 62 04
        LD HL,(tune_ptr)                  ; 0458 2a ef 80
        INC HL                            ; 045B 23
        LD (tune_ptr),HL                  ; 045C 22 ef 80
        JP L0479                          ; 045F c3 79 04
L0462:
        LD A,(tune_dur)                   ; 0462 3a f2 80
        INC A                             ; 0465 3c
        LD (tune_dur),A                   ; 0466 32 f2 80
        INC HL                            ; 0469 23
        LD B,(HL)                         ; 046A 46
        LD A,(tune_dur)                   ; 046B 3a f2 80
        CP B                              ; 046E b8
        JP c,L0479                        ; 046F da 79 04
        XOR A                             ; 0472 af
        LD (tune_dur),A                   ; 0473 32 f2 80
        JP L03F8                          ; 0476 c3 f8 03
L0479:
        RET                               ; 0479 c9

; Effects interpreter, called every 4th frame. Same $FA/$FB/$FE commands; otherwise
;  byte & $90 = $80 -> FIRE trigger, = $90 -> NOISE, else -> LFO + hum outputs.
; BUG: $FD reloads from sfx_loop2 but $FC stores to sfx_loop1. No script uses it.
; One effect step per four refreshes. A trigger posted just after the
; service point must wait for the next eligible frame.
sfx_tick:
        NOP                               ; 047A 00
        LD HL,(sfx_ptr)                   ; 047B 2a fb 80
        LD A,(HL)                         ; 047E 7e
        AND $F0                           ; 047F e6 f0
        CP $F0                            ; 0481 fe f0
        JP nz,L0511                       ; 0483 c2 11 05
        LD A,(HL)                         ; 0486 7e
        CP $FA                            ; 0487 fe fa
        JP nz,L0499                       ; 0489 c2 99 04
        INC HL                            ; 048C 23
        LD A,(HL)                         ; 048D 7e
        LD (sfx_rep1),A                   ; 048E 32 fe 80
        INC HL                            ; 0491 23
        LD (sfx_loop1),HL                 ; 0492 22 00 81
        LD (sfx_ptr),HL                   ; 0495 22 fb 80
        RET                               ; 0498 c9
L0499:
        CP $FB                            ; 0499 fe fb
        JP nz,L04B4                       ; 049B c2 b4 04
        LD A,(sfx_rep1)                   ; 049E 3a fe 80
        CP $00                            ; 04A1 fe 00
        JP z,L04E7                        ; 04A3 ca e7 04
        LD HL,(sfx_loop1)                 ; 04A6 2a 00 81
        LD (sfx_ptr),HL                   ; 04A9 22 fb 80
        LD A,(sfx_rep1)                   ; 04AC 3a fe 80
        DEC A                             ; 04AF 3d
        LD (sfx_rep1),A                   ; 04B0 32 fe 80
        RET                               ; 04B3 c9
L04B4:
        CP $FC                            ; 04B4 fe fc
        JP nz,L04C6                       ; 04B6 c2 c6 04
        INC HL                            ; 04B9 23
        LD A,(HL)                         ; 04BA 7e
        LD (sfx_rep2),A                   ; 04BB 32 ff 80
        INC HL                            ; 04BE 23
        LD (sfx_loop1),HL                 ; 04BF 22 00 81
        LD (sfx_ptr),HL                   ; 04C2 22 fb 80
        RET                               ; 04C5 c9
L04C6:
        CP $FD                            ; 04C6 fe fd
        JP nz,L04E1                       ; 04C8 c2 e1 04
        LD A,(sfx_rep2)                   ; 04CB 3a ff 80
        CP $00                            ; 04CE fe 00
        JP z,L04E7                        ; 04D0 ca e7 04
        LD HL,(sfx_loop2)                 ; 04D3 2a 02 81
        LD (sfx_ptr),HL                   ; 04D6 22 fb 80
        LD A,(sfx_rep2)                   ; 04D9 3a ff 80
        DEC A                             ; 04DC 3d
        LD (sfx_rep2),A                   ; 04DD 32 ff 80
        RET                               ; 04E0 c9
L04E1:
        CP $FE                            ; 04E1 fe fe
        JP nz,L04E7                       ; 04E3 c2 e7 04
        RET                               ; 04E6 c9
L04E7:
        LD HL,(sfx_ptr)                   ; 04E7 2a fb 80
        INC HL                            ; 04EA 23
        LD (sfx_ptr),HL                   ; 04EB 22 fb 80
        RET                               ; 04EE c9
L04EF:
        LD HL,(sfx_ptr)                   ; 04EF 2a fb 80
        LD A,(HL)                         ; 04F2 7e
        LD (LFO0),A                       ; 04F3 32 04 a0
        RRCA                              ; 04F6 0f
        LD (LFO1),A                       ; 04F7 32 05 a0
        RRCA                              ; 04FA 0f
        LD (LFO2),A                       ; 04FB 32 06 a0
        RRCA                              ; 04FE 0f
        LD (LFO3),A                       ; 04FF 32 07 a0
        RRCA                              ; 0502 0f
        LD (IN1_HUM0),A                   ; 0503 32 00 a8
        RRCA                              ; 0506 0f
        LD (HUM1),A                       ; 0507 32 01 a8
        RRCA                              ; 050A 0f
        LD (HUM2),A                       ; 050B 32 02 a8
        JP L052C                          ; 050E c3 2c 05
L0511:
        LD A,(HL)                         ; 0511 7e
        AND $90                           ; 0512 e6 90
        CP $80                            ; 0514 fe 80
        JP nz,L0520                       ; 0516 c2 20 05
        LD A,(HL)                         ; 0519 7e
        LD (FIRE),A                       ; 051A 32 05 a8
        JP L052C                          ; 051D c3 2c 05
L0520:
        LD A,(HL)                         ; 0520 7e
        AND $90                           ; 0521 e6 90
        CP $90                            ; 0523 fe 90
        JP nz,L04EF                       ; 0525 c2 ef 04
        LD A,(HL)                         ; 0528 7e
        LD (NOISE),A                      ; 0529 32 03 a8
L052C:
        LD A,(sfx_tempo)                  ; 052C 3a 04 81
        LD B,A                            ; 052F 47
        LD A,(sfx_count)                  ; 0530 3a fd 80
        INC A                             ; 0533 3c
        LD (sfx_count),A                  ; 0534 32 fd 80
        CP B                              ; 0537 b8
        RET c                             ; 0538 d8
        XOR A                             ; 0539 af
        LD (sfx_count),A                  ; 053A 32 fd 80
        JP L04E7                          ; 053D c3 e7 04

; Tune scripts, see tune_table
tune_data:
; tune $00: alien type 0 appears (tempo 2)
        DB $F8,$02,$FA,$02,$1F,$3F,$5F,$3F; 0540
        DB $5F,$3F,$5F,$3F,$7F,$E0,$F0,$F7; 0548
        DB $F7,$7C,$BC,$DC,$EC,$F4,$F7,$F0; 0550
        DB $E0,$C0,$80,$00,$00,$3F,$5F,$3F; 0558
        DB $5F,$3F,$5F,$3F,$7F,$E0,$F0,$F7; 0560
        DB $F7,$7C,$BC,$DC,$EC,$F4,$F7,$F0; 0568
        DB $E0,$C0,$80,$00,$55,$AA,$A8,$A0; 0570
        DB $80,$00,$FB,$00,$FF,$FE        ; 0578
; tune $01: alien type 1 appears (tempo 1)
        DB $F8,$02,$00,$00,$01,$00,$03,$00; 057E
        DB $06,$00,$0A,$00,$0F,$00,$15,$00; 0586
        DB $1C,$00,$24,$00,$2D,$00,$37,$00; 058E
        DB $42,$00,$FA,$02,$F8,$01,$D5,$D3; 0596
        DB $CD,$C7,$F8,$02,$FC,$02,$D5,$D3; 059E
        DB $CD,$C7,$FD,$00,$FF,$FF,$FF,$FF; 05A6
        DB $FB,$00,$FF,$FE                ; 05AE
; tune $02: alien type 2 appears (tempo 1)
        DB $F8,$01,$FA,$02,$D1,$C9,$C3,$B8; 05B2
        DB $AF,$A0,$94,$87,$6F,$5E,$3F,$28; 05BA
        DB $0D,$FA,$05,$3F,$0D,$5E,$28,$6F; 05C2
        DB $3F,$87,$5E,$3F,$6F,$A0,$87,$AF; 05CA
        DB $94,$B8,$A0,$C3,$AF,$C9,$B8,$D1; 05D2
        DB $C3,$FB,$00,$FF,$FE            ; 05DA
; tune $03: meteor (tempo 1)
        DB $F8,$02,$B8,$B0,$A8,$A0,$98,$90; 05DF
        DB $88,$80,$70,$60,$50,$40,$3C,$34; 05E7
        DB $2C,$24,$1B,$17,$13,$0F,$0B,$07; 05EF
        DB $03,$13,$FA,$03,$1F,$23,$27,$2B; 05F7
        DB $2F,$33,$37,$3B,$3B,$37,$33,$2F; 05FF
        DB $2B,$27,$23,$1F,$FB,$00,$FF,$FE; 0607
; tune $04: alien type 4 appears (tempo 1)
        DB $F8,$01,$80,$81,$82,$83,$84,$85; 060F
        DB $86,$87,$86,$85,$84,$85,$86,$87; 0617
        DB $88,$89,$8A,$8B,$8C,$8D,$8E,$8F; 061F
        DB $8E,$8D,$8C,$8D,$8E,$8F,$90,$91; 0627
        DB $92,$93,$FA,$05,$A0,$B0,$C0,$D0; 062F
        DB $E0,$C0,$80,$7E,$7C,$78,$70,$68; 0637
        DB $60,$58,$50,$48,$40,$18,$10,$08; 063F
        DB $FB,$00,$FF,$FE                ; 0647
; tune $05: type 0 hit (tempo 1)
        DB $F8,$0B,$0D,$D0,$28,$CA,$3F,$C4; 064B
        DB $5E,$B8,$6F,$AF,$87,$A0,$94,$94; 0653
        DB $87,$A0,$6F,$AF,$5E,$B8,$3F,$C4; 065B
        DB $28,$CA,$0D,$D0,$D0,$D0,$CA,$28; 0663
        DB $C4,$3F,$B8,$5E,$AF,$6E,$A0,$87; 066B
        DB $94,$94,$6B,$FF,$F8,$00,$FE    ; 0673
; tune $06: type 1 hit (tempo 2)
        DB $F8,$0B,$80,$9A,$AA,$9A,$80,$9A; 067A
        DB $AA,$9A,$A5,$8E,$A5,$8E,$A5,$8E; 0682
        DB $A5,$8E,$FF,$F8,$00,$FE,$00,$00; 068A
        DS 14                             ; 0692 unused
; tune $07: type 2 hit (tempo 2)
        DB $F8,$0B,$13,$65,$63,$51,$91,$C3; 06A0
        DB $AA,$A9,$A5,$BB,$D5,$6A,$40,$D5; 06A8
        DB $80,$C9,$12,$D3,$D9,$C9,$33,$12; 06B0
        DB $C0,$00,$FF,$F8,$00,$FE,$00,$00; 06B8
        DB $00,$00,$00,$00,$00,$00        ; 06C0
; tune $08: meteor hit (tempo 2)
        DB $F8,$09,$B8,$AF,$A0,$94,$AF,$A0; 06C6
        DB $94,$87,$A0,$94,$87,$6F,$94,$87; 06CE
        DB $6F,$5E,$87,$6F,$54,$3F,$6F,$5E; 06D6
        DB $3F,$28,$5E,$3F,$28,$0D,$FF,$F8; 06DE
        DB $00,$FE                        ; 06E6
; tune $09: type 4 hit (tempo 2)
        DB $F8,$0B,$E0,$C0,$80,$BF,$9F,$8F; 06E8
        DB $87,$83,$7B,$3B,$1B,$0B,$03,$01; 06F0
        DB $00,$00,$FF,$F8,$00,$FE,$00,$00; 06F8
        DS 14                             ; 0700 unused
; tune $0A: launch (tempo 3)
        DB $F8,$07,$FA,$01,$00,$00,$28,$00; 070E
        DB $54,$00,$FF,$02,$54,$01,$80,$10; 0716
        DB $94,$01,$80,$02,$94,$01,$AA,$10; 071E
        DB $FF,$04,$FB,$00                ; 0726
; tune $0F: docking begins (tempo 3)
        DB $F8,$0F,$C0,$00,$FF,$06,$C0,$00; 072A
        DB $FF,$05,$C0,$00,$FF,$04,$C0,$00; 0732
        DB $FF,$03,$C0,$00,$FF,$02,$C0,$00; 073A
        DB $FF,$01,$C0,$00,$FF,$01,$F8,$07; 0742
        DB $F8,$01,$FA,$07,$C0,$FF,$C0,$FF; 074A
        DB $E0,$DF,$DE,$DD,$DC,$DB,$DA,$DC; 0752
        DB $DA,$DB,$DC,$DD,$DE,$DF,$E0,$E1; 075A
        DB $E2,$E3,$E4,$E5,$E6,$E7,$E8,$E9; 0762
        DB $FB,$00,$FF,$FE                ; 076A
; tune $0B: docking success (tempo 2)
        DB $F8,$03,$54,$67,$77,$C7,$D7,$E7; 076E
        DB $F7,$FF,$F8,$07,$FF,$10,$54,$04; 0776
        DB $FF,$04,$54,$04,$77,$04,$8E,$04; 077E
        DB $77,$04,$8E,$04,$77,$04,$67,$04; 0786
        DB $FF,$04,$67,$04,$80,$04,$9A,$0C; 078E
        DB $A5,$04,$8E,$04,$77,$04,$A5,$04; 0796
        DB $8E,$04,$77,$04,$A5,$04,$8E,$04; 079E
        DB $AA,$04,$FF,$04,$A5,$04,$AA,$10; 07A6
        DB $FF,$00,$FE,$00                ; 07AE
; tune $0C: docking failed / timed out (tempo 4)
        DB $F8,$03,$C7,$FF,$D5,$C7,$BC,$FF; 07B2
        DB $C7,$BC,$AA,$FF,$BC,$AA,$8E,$8E; 07BA
        DB $FF,$FF,$8E,$87,$8E,$94,$9A,$94; 07C2
        DB $9A,$A5,$AA,$AA,$FF,$FF,$8E,$FF; 07CA
        DB $8E,$F8,$07,$94,$03,$8E,$05,$FF; 07D2
        DB $02,$A5,$00,$FF,$03,$AA,$00,$FF; 07DA
        DB $00,$FE,$00                    ; 07E2
; tune $0D: far out (end of round) (tempo 1)
        DB $F8,$03,$FC,$01,$1B,$34,$44,$FA; 07E5
        DB $07,$54,$FB,$00,$FF,$54,$FF,$54; 07ED
        DB $FF,$54,$FF,$FA,$07,$54,$FB,$00; 07F5
        DB $44,$54,$67,$FA,$07,$77,$FB,$00; 07FD
        DB $FF,$77,$FF,$77,$FF,$77,$FF,$FA; 0805
        DB $07,$77,$FB,$00,$54,$77,$80,$FA; 080D
        DB $07,$8E,$FB,$00,$FF,$8E,$FF,$8E; 0815
        DB $FF,$8E,$FF,$FA,$07,$8E,$FB,$00; 081D
        DB $77,$8E,$A5,$FA,$07,$AB,$FB,$00; 0825
        DB $FF,$AB,$FF,$AB,$FF,$AB,$FF,$FA; 082D
        DB $07,$AB,$FB,$00,$FD,$00,$FF,$FE; 0835
; tune $0E: silence (tempo 1)
        DB $F8,$00,$FF,$FE                ; 083D
; tune $10: bonus score reached (tempo 2)
        DB $F8,$17,$FA,$0F,$AA,$04,$D5,$01; 0841
        DB $FF,$00,$FB,$00,$F8,$07,$FE,$00; 0849
        DB $30,$31,$32,$33,$34,$35,$36,$37; 0851
        DB $38,$39,$3A,$3B,$3C,$3D,$3E,$3F; 0859
        DB $00,$FE,$00,$00,$00,$00,$00,$00; 0861
        DS 26                             ; 0869 unused

; Effect scripts, see sfx_table
sfx_data:
; effect 0: shot
        DB $81,$80,$FE                    ; 0883
; effect 1: explosion noise
        DB $80,$FA,$08,$91,$FB,$00,$90,$FE; 0886
; effect 2: all off
        DB $80,$90,$00,$FE                ; 088E

; A = tune number. Ignored in attract mode (except $0E = silence) and when a locked tune is playing.
play_tune:
        NOP                               ; 0892 00
        PUSH HL                           ; 0893 e5
        PUSH DE                           ; 0894 d5
        LD D,A                            ; 0895 57
        CP $0E                            ; 0896 fe 0e
        JP z,L08C9                        ; 0898 ca c9 08
        LD A,(game_active)                ; 089B 3a 35 80
        OR A                              ; 089E b7
        JP z,L08EB                        ; 089F ca eb 08
        LD A,(tune_flags)                 ; 08A2 3a fa 80
        AND $04                           ; 08A5 e6 04
        JP nz,L08EB                       ; 08A7 c2 eb 08
        LD A,D                            ; 08AA 7a
        CP $10                            ; 08AB fe 10
        JP z,L08D1                        ; 08AD ca d1 08
        CP $05                            ; 08B0 fe 05
        JP z,L08D1                        ; 08B2 ca d1 08
        CP $06                            ; 08B5 fe 06
        JP z,L08D1                        ; 08B7 ca d1 08
        CP $07                            ; 08BA fe 07
        JP z,L08D1                        ; 08BC ca d1 08
        CP $08                            ; 08BF fe 08
        JP z,L08D1                        ; 08C1 ca d1 08
        CP $09                            ; 08C4 fe 09
        JP z,L08D1                        ; 08C6 ca d1 08
L08C9:
        LD A,(tune_flags)                 ; 08C9 3a fa 80
        AND $02                           ; 08CC e6 02
        JP nz,L08EB                       ; 08CE c2 eb 08
L08D1:
        LD HL,tune_table                  ; 08D1 21 ee 08
        LD A,D                            ; 08D4 7a
        RLCA                              ; 08D5 07
        RLCA                              ; 08D6 07
        AND $FC                           ; 08D7 e6 fc
        LD E,A                            ; 08D9 5f
        LD D,$00                          ; 08DA 16 00
        ADD HL,DE                         ; 08DC 19
        LD A,(HL)                         ; 08DD 7e
        LD (tune_tempo),A                 ; 08DE 32 f9 80
        INC HL                            ; 08E1 23
        LD A,(HL)                         ; 08E2 7e
        LD (tune_ptr),A                   ; 08E3 32 ef 80
        INC HL                            ; 08E6 23
        LD A,(HL)                         ; 08E7 7e
        LD (tune_ptr+1),A                 ; 08E8 32 f0 80
L08EB:
        POP DE                            ; 08EB d1
        POP HL                            ; 08EC e1
        RET                               ; 08ED c9

; 4 bytes each: tempo (frames per step), script pointer, 0
tune_table:
        DB $02,$40,$05,$00                ; 08EE tune $00 -> $0540  alien type 0 appears
        DB $01,$7E,$05,$00                ; 08F2 tune $01 -> $057E  alien type 1 appears
        DB $01,$B2,$05,$00                ; 08F6 tune $02 -> $05B2  alien type 2 appears
        DB $01,$DF,$05,$00                ; 08FA tune $03 -> $05DF  meteor
        DB $01,$0F,$06,$00                ; 08FE tune $04 -> $060F  alien type 4 appears
        DB $01,$4B,$06,$00                ; 0902 tune $05 -> $064B  type 0 hit
        DB $02,$7A,$06,$00                ; 0906 tune $06 -> $067A  type 1 hit
        DB $02,$A0,$06,$00                ; 090A tune $07 -> $06A0  type 2 hit
        DB $02,$C6,$06,$00                ; 090E tune $08 -> $06C6  meteor hit
        DB $02,$E8,$06,$00                ; 0912 tune $09 -> $06E8  type 4 hit
        DB $03,$0E,$07,$00                ; 0916 tune $0A -> $070E  launch
        DB $02,$6E,$07,$00                ; 091A tune $0B -> $076E  docking success
        DB $04,$B2,$07,$00                ; 091E tune $0C -> $07B2  docking failed / timed out
        DB $01,$E5,$07,$00                ; 0922 tune $0D -> $07E5  far out (end of round)
        DB $01,$3D,$08,$00                ; 0926 tune $0E -> $083D  silence
        DB $03,$2A,$07,$00                ; 092A tune $0F -> $072A  docking begins
        DB $02,$41,$08,$00                ; 092E tune $10 -> $0841  bonus score reached

; A = 0 shot, 1 explosion, 2 all off
play_sfx:
        NOP                               ; 0932 00
        PUSH HL                           ; 0933 e5
        PUSH DE                           ; 0934 d5
        LD D,A                            ; 0935 57
        CP $02                            ; 0936 fe 02
        JP z,L0942                        ; 0938 ca 42 09
        LD A,(game_active)                ; 093B 3a 35 80
        OR A                              ; 093E b7
        JP z,L0962                        ; 093F ca 62 09
L0942:
        NOP                               ; 0942 00
        LD HL,sfx_table                   ; 0943 21 65 09
        LD A,D                            ; 0946 7a
        RLCA                              ; 0947 07
        RLCA                              ; 0948 07
        AND $FC                           ; 0949 e6 fc
        LD E,A                            ; 094B 5f
        LD D,$00                          ; 094C 16 00
        ADD HL,DE                         ; 094E 19
        LD A,(HL)                         ; 094F 7e
        LD (sfx_tempo),A                  ; 0950 32 04 81
        INC HL                            ; 0953 23
        LD A,(HL)                         ; 0954 7e
        LD (sfx_ptr),A                    ; 0955 32 fb 80
        INC HL                            ; 0958 23
        LD A,(HL)                         ; 0959 7e
        LD (sfx_ptr+1),A                  ; 095A 32 fc 80
        INC HL                            ; 095D 23
        LD A,(HL)                         ; 095E 7e
        LD (sfx_count),A                  ; 095F 32 fd 80
L0962:
        POP DE                            ; 0962 d1
        POP HL                            ; 0963 e1
        RET                               ; 0964 c9

sfx_table:
        DB $01,$83,$08,$00                ; 0965 effect $00 -> $0883
        DB $01,$86,$08,$00                ; 0969 effect $01 -> $0886
        DB $01,$8E,$08,$00                ; 096D effect $02 -> $088E
        DS 15                             ; 0971 unused

; DE -> colour, column, start row, text..., $FF. Also sets that column's colour.
print_text:
        NOP                               ; 0980 00
        PUSH AF                           ; 0981 f5
        PUSH BC                           ; 0982 c5
        PUSH DE                           ; 0983 d5
        PUSH HL                           ; 0984 e5
        PUSH DE                           ; 0985 d5
        POP IX                            ; 0986 dd e1
        LD A,(IX+$01)                     ; 0988 dd 7e 01
        ADD A,A                           ; 098B 87
        LD B,$00                          ; 098C 06 00
        LD C,A                            ; 098E 4f
        LD IY,COLATTR                     ; 098F fd 21 00 98
        ADD IY,BC                         ; 0993 fd 09
        LD (IY+$00),$00                   ; 0995 fd 36 00 00
        LD A,(IX+$00)                     ; 0999 dd 7e 00
        LD (IY+$01),A                     ; 099C fd 77 01
        LD B,(IX+$02)                     ; 099F dd 46 02
        LD A,$1B                          ; 09A2 3e 1b
        SUB B                             ; 09A4 90
        OR A                              ; 09A5 b7
        JP z,L09B4                        ; 09A6 ca b4 09
        LD HL,$9040                       ; 09A9 21 40 90
        LD BC,$0020                       ; 09AC 01 20 00
L09AF:
        ADD HL,BC                         ; 09AF 09
        DEC A                             ; 09B0 3d
        JP nz,L09AF                       ; 09B1 c2 af 09
L09B4:
        LD C,(IX+$01)                     ; 09B4 dd 4e 01
        LD B,$00                          ; 09B7 06 00
        ADD HL,BC                         ; 09B9 09
        LD BC,$FFE0                       ; 09BA 01 e0 ff
        INC IX                            ; 09BD dd 23
        INC IX                            ; 09BF dd 23
        INC IX                            ; 09C1 dd 23
L09C3:
        LD A,(IX+$00)                     ; 09C3 dd 7e 00
        CP $FF                            ; 09C6 fe ff
        JP z,L09D8                        ; 09C8 ca d8 09
        LD (HL),A                         ; 09CB 77
        ADD HL,BC                         ; 09CC 09
        LD A,H                            ; 09CD 7c
        CP $50                            ; 09CE fe 50
        JP c,L09D8                        ; 09D0 da d8 09
        INC IX                            ; 09D3 dd 23
        JP L09C3                          ; 09D5 c3 c3 09
L09D8:
        POP HL                            ; 09D8 e1
        POP DE                            ; 09D9 d1
        POP BC                            ; 09DA c1
        POP AF                            ; 09DB f1
        RET                               ; 09DC c9

; DE -> colour, column, row, pointer, digit count
print_bcd:
        NOP                               ; 09DD 00
        PUSH AF                           ; 09DE f5
        PUSH BC                           ; 09DF c5
        PUSH DE                           ; 09E0 d5
        PUSH HL                           ; 09E1 e5
        PUSH DE                           ; 09E2 d5
        POP IX                            ; 09E3 dd e1
        LD A,(IX+$01)                     ; 09E5 dd 7e 01
        ADD A,A                           ; 09E8 87
        LD B,$00                          ; 09E9 06 00
        LD C,A                            ; 09EB 4f
        LD IY,COLATTR                     ; 09EC fd 21 00 98
        ADD IY,BC                         ; 09F0 fd 09
        LD (IY+$00),$00                   ; 09F2 fd 36 00 00
        LD A,(IX+$00)                     ; 09F6 dd 7e 00
        LD (IY+$01),A                     ; 09F9 fd 77 01
        LD B,(IX+$02)                     ; 09FC dd 46 02
        LD A,$1B                          ; 09FF 3e 1b
        SUB B                             ; 0A01 90
        OR A                              ; 0A02 b7
        JP z,L0A13                        ; 0A03 ca 13 0a
        LD IY,$9040                       ; 0A06 fd 21 40 90
        LD BC,$0020                       ; 0A0A 01 20 00
L0A0D:
        ADD IY,BC                         ; 0A0D fd 09
        DEC A                             ; 0A0F 3d
        JP nz,L0A0D                       ; 0A10 c2 0d 0a
L0A13:
        LD C,(IX+$01)                     ; 0A13 dd 4e 01
        LD B,$00                          ; 0A16 06 00
        ADD IY,BC                         ; 0A18 fd 09
        LD BC,$FFE0                       ; 0A1A 01 e0 ff
        LD D,(IX+$05)                     ; 0A1D dd 56 05
        LD H,(IX+$04)                     ; 0A20 dd 66 04
        LD L,(IX+$03)                     ; 0A23 dd 6e 03
L0A26:
        BIT 0,D                           ; 0A26 cb 42
        JP z,L0A35                        ; 0A28 ca 35 0a
        LD A,(HL)                         ; 0A2B 7e
        AND $0F                           ; 0A2C e6 0f
        LD (IY+$00),A                     ; 0A2E fd 77 00
        INC HL                            ; 0A31 23
        JP L0A3F                          ; 0A32 c3 3f 0a
L0A35:
        LD A,(HL)                         ; 0A35 7e
        RRCA                              ; 0A36 0f
        RRCA                              ; 0A37 0f
        RRCA                              ; 0A38 0f
        RRCA                              ; 0A39 0f
        AND $0F                           ; 0A3A e6 0f
        LD (IY+$00),A                     ; 0A3C fd 77 00
L0A3F:
        ADD IY,BC                         ; 0A3F fd 09
        DEC D                             ; 0A41 15
        JP nz,L0A26                       ; 0A42 c2 26 0a
        POP HL                            ; 0A45 e1
        POP DE                            ; 0A46 d1
        POP BC                            ; 0A47 c1
        POP AF                            ; 0A48 f1
        RET                               ; 0A49 c9

; Falls through into clear_sprites
clear_screen:
        NOP                               ; 0A4A 00
        LD HL,VRAM                        ; 0A4B 21 00 90
        LD BC,$0400                       ; 0A4E 01 00 04
L0A51:
        LD (HL),$24                       ; 0A51 36 24
        INC HL                            ; 0A53 23
        DEC BC                            ; 0A54 0b
        LD A,B                            ; 0A55 78
        OR C                              ; 0A56 b1
        JP nz,L0A51                       ; 0A57 c2 51 0a

clear_sprites:
        NOP                               ; 0A5A 00
        LD HL,SPRITES                     ; 0A5B 21 40 98
        LD BC,$0040                       ; 0A5E 01 40 00
L0A61:
        LD (HL),$00                       ; 0A61 36 00
        INC HL                            ; 0A63 23
        DEC BC                            ; 0A64 0b
        LD A,B                            ; 0A65 78
        OR C                              ; 0A66 b1
        JP nz,L0A61                       ; 0A67 c2 61 0a
        RET                               ; 0A6A c9

; Clear $8140-$82BF: ships, shots, aliens, stage variables
clear_objects:
        NOP                               ; 0A6B 00
        LD HL,ship1                       ; 0A6C 21 40 81
        LD BC,$0180                       ; 0A6F 01 80 01
L0A72:
        LD (HL),$00                       ; 0A72 36 00
        INC HL                            ; 0A74 23
        DEC BC                            ; 0A75 0b
        LD A,B                            ; 0A76 78
        OR C                              ; 0A77 b1
        JP nz,L0A72                       ; 0A78 c2 72 0a
        RET                               ; 0A7B c9

; TASK 4. Credits, start button, turn changes, game over.
task_manager:
        NOP                               ; 0A7C 00
        LD A,(life_lost)                  ; 0A7D 3a 33 80
        OR A                              ; 0A80 b7
        JP nz,ship_was_lost               ; 0A81 c2 3d 0b
        LD B,$00                          ; 0A84 06 00
        LD A,(credits)                    ; 0A86 3a 32 80
        OR A                              ; 0A89 b7
        JP z,L0A8E                        ; 0A8A ca 8e 0a
        INC B                             ; 0A8D 04
L0A8E:
        LD A,B                            ; 0A8E 78
        LD (game_active),A                ; 0A8F 32 35 80
        CALL attract_or_start             ; 0A92 cd a2 0a
        LD A,$01                          ; 0A95 3e 01
        LD (game_started),A               ; 0A97 32 34 80
        LD A,$01                          ; 0A9A 3e 01
        LD (exclusive),A                  ; 0A9C 32 04 80
        JP start_playing                  ; 0A9F c3 94 00

; No credit: title and high scores. Credit: wait for a start button.
attract_or_start:
        NOP                               ; 0AA2 00
        LD A,$01                          ; 0AA3 3e 01
        LD (two_players),A                ; 0AA5 32 3f 80
        CALL clear_screen                 ; 0AA8 cd 4a 0a
        CALL draw_header                  ; 0AAB cd fc 0c
        CALL draw_credit                  ; 0AAE cd 61 0e
        LD A,(game_active)                ; 0AB1 3a 35 80
        OR A                              ; 0AB4 b7
        JP nz,L0ACF                       ; 0AB5 c2 cf 0a
        CALL title_screen                 ; 0AB8 cd a4 0d
        CALL draw_hiscores                ; 0ABB cd 6f 2d
        LD A,$FF                          ; 0ABE 3e ff
        CALL sys_wait                     ; 0AC0 cd b2 02
        LD A,$FF                          ; 0AC3 3e ff
        CALL sys_wait                     ; 0AC5 cd b2 02
        XOR A                             ; 0AC8 af
        LD (two_players),A                ; 0AC9 32 3f 80
        JP begin_game                     ; 0ACC c3 21 0b
L0ACF:
        CALL draw_hiscores                ; 0ACF cd 6f 2d
L0AD2:
        LD A,(credits)                    ; 0AD2 3a 32 80
        CP $01                            ; 0AD5 fe 01
        JP nz,L0AE0                       ; 0AD7 c2 e0 0a
        CALL prompt_1p                    ; 0ADA cd 9b 0e
        JP L0AE3                          ; 0ADD c3 e3 0a
L0AE0:
        CALL prompt_2p                    ; 0AE0 cd d2 0e
L0AE3:
        NOP                               ; 0AE3 00
        LD A,(IN1_HUM0)                   ; 0AE4 3a 00 a8
        AND $02                           ; 0AE7 e6 02
        CP $02                            ; 0AE9 fe 02
        JP z,L0AFB                        ; 0AEB ca fb 0a
        LD A,(IN1_HUM0)                   ; 0AEE 3a 00 a8
        AND $01                           ; 0AF1 e6 01
        CP $01                            ; 0AF3 fe 01
        JP z,L0B14                        ; 0AF5 ca 14 0b
        JP L0AD2                          ; 0AF8 c3 d2 0a
L0AFB:
        LD A,(credits)                    ; 0AFB 3a 32 80
        CP $02                            ; 0AFE fe 02
        JP c,L0AD2                        ; 0B00 da d2 0a
        LD A,$01                          ; 0B03 3e 01
        LD (two_players),A                ; 0B05 32 3f 80
        LD A,(credits)                    ; 0B08 3a 32 80
        ADD A,$98                         ; 0B0B c6 98
        DAA                               ; 0B0D 27
        LD (credits),A                    ; 0B0E 32 32 80
        JP begin_game                     ; 0B11 c3 21 0b
L0B14:
        XOR A                             ; 0B14 af
        LD (two_players),A                ; 0B15 32 3f 80
        LD A,(credits)                    ; 0B18 3a 32 80
        ADD A,$99                         ; 0B1B c6 99
        DAA                               ; 0B1D 27
        LD (credits),A                    ; 0B1E 32 32 80

begin_game:
        CALL draw_credit                  ; 0B21 cd 61 0e
        CALL clear_objects                ; 0B24 cd 6b 0a
        CALL init_player                  ; 0B27 cd a1 0c
        XOR A                             ; 0B2A af
        CALL save_player                  ; 0B2B cd 1e 0c
        LD A,$01                          ; 0B2E 3e 01
        CALL save_player                  ; 0B30 cd 1e 0c
        LD A,(p2_save)                    ; 0B33 3a be 80
        LD (other_ships_left),A           ; 0B36 32 41 80
        CALL draw_header                  ; 0B39 cd fc 0c
        RET                               ; 0B3C c9

; Lose a ship, save this player, swap to the other one if there is one.
ship_was_lost:
        NOP                               ; 0B3D 00
        XOR A                             ; 0B3E af
        LD (life_lost),A                  ; 0B3F 32 33 80
        CALL clear_sprites                ; 0B42 cd 5a 0a
        LD A,(ships_left)                 ; 0B45 3a 97 80
        DEC A                             ; 0B48 3d
        LD (ships_left),A                 ; 0B49 32 97 80
        LD A,(cur_player)                 ; 0B4C 3a 40 80
        CALL save_player                  ; 0B4F cd 1e 0c
        LD A,(ships_left)                 ; 0B52 3a 97 80
        OR A                              ; 0B55 b7
        JP z,no_ships_left                ; 0B56 ca a1 0b
        LD A,(two_players)                ; 0B59 3a 3f 80
        OR A                              ; 0B5C b7
        JP z,L0B90                        ; 0B5D ca 90 0b
        LD A,(other_ships_left)           ; 0B60 3a 41 80
        OR A                              ; 0B63 b7
        JP z,L0B90                        ; 0B64 ca 90 0b
L0B67:
        LD A,(cur_player)                 ; 0B67 3a 40 80
        INC A                             ; 0B6A 3c
        AND $01                           ; 0B6B e6 01
        LD (cur_player),A                 ; 0B6D 32 40 80
        LD A,(dip_cocktail)               ; 0B70 3a 3c 80
        OR A                              ; 0B73 b7
        JP z,L0B90                        ; 0B74 ca 90 0b
        LD A,(cur_player)                 ; 0B77 3a 40 80
        OR A                              ; 0B7A b7
        JP z,L0B89                        ; 0B7B ca 89 0b
        LD A,$01                          ; 0B7E 3e 01
        LD (FLIPX),A                      ; 0B80 32 06 b0
        LD (FLIPY),A                      ; 0B83 32 07 b0
        JP L0B90                          ; 0B86 c3 90 0b
L0B89:
        XOR A                             ; 0B89 af
        LD (FLIPX),A                      ; 0B8A 32 06 b0
        LD (FLIPY),A                      ; 0B8D 32 07 b0
L0B90:
        CALL clear_objects                ; 0B90 cd 6b 0a
        LD A,(cur_player)                 ; 0B93 3a 40 80
        CALL load_player                  ; 0B96 cd 56 0c
        LD A,$01                          ; 0B99 3e 01
        LD (exclusive),A                  ; 0B9B 32 04 80
        JP start_playing                  ; 0B9E c3 94 00

; If the bonus score was reached: "ENJOY ANOTHER GAME" and 3 new ships on the next round.
no_ships_left:
        LD A,(game_active)                ; 0BA1 3a 35 80
        OR A                              ; 0BA4 b7
        JP z,warm_start                   ; 0BA5 ca 72 00
        CALL msg_player_over              ; 0BA8 cd 0c 0f
        LD A,(bonus_used)                 ; 0BAB 3a 9e 80
        OR A                              ; 0BAE b7
        JP nz,L0BE8                       ; 0BAF c2 e8 0b
        LD A,(bonus_earned)               ; 0BB2 3a 9d 80
        OR A                              ; 0BB5 b7
        JP z,L0BE8                        ; 0BB6 ca e8 0b
        CALL init_player                  ; 0BB9 cd a1 0c
        LD A,(stage)                      ; 0BBC 3a 9b 80
        ADD A,$10                         ; 0BBF c6 10
        OR $01                            ; 0BC1 f6 01
        AND $F1                           ; 0BC3 e6 f1
        LD (stage),A                      ; 0BC5 32 9b 80
        INC A                             ; 0BC8 3c
        LD (stage_resume),A               ; 0BC9 32 9c 80
        LD A,$01                          ; 0BCC 3e 01
        LD (bonus_used),A                 ; 0BCE 32 9e 80
        LD A,(cur_player)                 ; 0BD1 3a 40 80
        CALL save_player                  ; 0BD4 cd 1e 0c
        LD A,(two_players)                ; 0BD7 3a 3f 80
        OR A                              ; 0BDA b7
        JP z,L0B90                        ; 0BDB ca 90 0b
        LD A,(other_ships_left)           ; 0BDE 3a 41 80
        OR A                              ; 0BE1 b7
        JP nz,L0B67                       ; 0BE2 c2 67 0b
        JP L0B90                          ; 0BE5 c3 90 0b
L0BE8:
        XOR A                             ; 0BE8 af
        LD (bonus_earned),A               ; 0BE9 32 9d 80
        CALL check_hiscore                ; 0BEC cd 00 2a
        LD A,(two_players)                ; 0BEF 3a 3f 80
        OR A                              ; 0BF2 b7
        JP z,L0BFD                        ; 0BF3 ca fd 0b
        LD A,(other_ships_left)           ; 0BF6 3a 41 80
        OR A                              ; 0BF9 b7
        JP nz,L0B67                       ; 0BFA c2 67 0b
L0BFD:
        CALL msg_game_over                ; 0BFD cd 78 0f
        XOR A                             ; 0C00 af
        LD (life_lost),A                  ; 0C01 32 33 80
        LD (game_started),A               ; 0C04 32 34 80
        LD (game_active),A                ; 0C07 32 35 80
        LD (cur_player),A                 ; 0C0A 32 40 80
        LD (two_players),A                ; 0C0D 32 3f 80
        LD (FLIPX),A                      ; 0C10 32 06 b0
        LD (FLIPY),A                      ; 0C13 32 07 b0
        LD A,$01                          ; 0C16 3e 01
        LD (exclusive),A                  ; 0C18 32 04 80
        JP warm_start                     ; 0C1B c3 72 00

; A = player
save_player:
        NOP                               ; 0C1E 00
        OR A                              ; 0C1F b7
        JP nz,L0C2A                       ; 0C20 c2 2a 0c
        LD IY,p1_save                     ; 0C23 fd 21 9f 80
        JP L0C2E                          ; 0C27 c3 2e 0c
L0C2A:
        LD IY,p2_save                     ; 0C2A fd 21 be 80
L0C2E:
        LD IX,ships_left                  ; 0C2E dd 21 97 80
        LD BC,$0001                       ; 0C32 01 01 00
        LD DE,$0001                       ; 0C35 11 01 00
        LD H,$08                          ; 0C38 26 08
        CALL copy_strided                 ; 0C3A cd ec 0c
        LD IX,ship1                       ; 0C3D dd 21 40 81
        LD BC,$0001                       ; 0C41 01 01 00
        LD H,$0F                          ; 0C44 26 0f
        CALL copy_strided                 ; 0C46 cd ec 0c
        LD IX,aliens                      ; 0C49 dd 21 82 81
        LD BC,$0014                       ; 0C4D 01 14 00
        LD H,$08                          ; 0C50 26 08
        CALL copy_strided                 ; 0C52 cd ec 0c
        RET                               ; 0C55 c9

; A = player
load_player:
        NOP                               ; 0C56 00
        OR A                              ; 0C57 b7
        JP nz,L0C68                       ; 0C58 c2 68 0c
        LD A,(p2_save)                    ; 0C5B 3a be 80
        LD (other_ships_left),A           ; 0C5E 32 41 80
        LD IX,p1_save                     ; 0C61 dd 21 9f 80
        JP L0C72                          ; 0C65 c3 72 0c
L0C68:
        LD A,(p1_save)                    ; 0C68 3a 9f 80
        LD (other_ships_left),A           ; 0C6B 32 41 80
        LD IX,p2_save                     ; 0C6E dd 21 be 80
L0C72:
        LD IY,ships_left                  ; 0C72 fd 21 97 80
        LD BC,$0001                       ; 0C76 01 01 00
        LD DE,$0001                       ; 0C79 11 01 00
        LD H,$08                          ; 0C7C 26 08
        CALL copy_strided                 ; 0C7E cd ec 0c
        LD IY,ship1                       ; 0C81 fd 21 40 81
        LD DE,$0001                       ; 0C85 11 01 00
        LD H,$0F                          ; 0C88 26 0f
        CALL copy_strided                 ; 0C8A cd ec 0c
        LD IY,aliens                      ; 0C8D fd 21 82 81
        LD DE,$0014                       ; 0C91 11 14 00
        LD H,$08                          ; 0C94 26 08
        CALL copy_strided                 ; 0C96 cd ec 0c
        XOR A                             ; 0C99 af
        LD (stage_time_hi),A              ; 0C9A 32 26 82
        LD (stage_time_lo),A              ; 0C9D 32 27 82
        RET                               ; 0CA0 c9

; 3 ships, stage $11 (round 1, step 1)
init_player:
        NOP                               ; 0CA1 00
        LD A,$03                          ; 0CA2 3e 03
        LD (ships_left),A                 ; 0CA4 32 97 80
        LD A,(bonus_earned)               ; 0CA7 3a 9d 80
        OR A                              ; 0CAA b7
        JP nz,L0CC2                       ; 0CAB c2 c2 0c
        XOR A                             ; 0CAE af
        LD (score_hi),A                   ; 0CAF 32 98 80
        LD (score_mid),A                  ; 0CB2 32 99 80
        LD (score_lo),A                   ; 0CB5 32 9a 80
        LD A,$11                          ; 0CB8 3e 11
        LD (stage),A                      ; 0CBA 32 9b 80
        LD A,$12                          ; 0CBD 3e 12
        LD (stage_resume),A               ; 0CBF 32 9c 80
L0CC2:
        XOR A                             ; 0CC2 af
        LD (bonus_earned),A               ; 0CC3 32 9d 80
        LD (bonus_used),A                 ; 0CC6 32 9e 80
        XOR A                             ; 0CC9 af
        LD (stage_time_hi),A              ; 0CCA 32 26 82
        LD (stage_time_lo),A              ; 0CCD 32 27 82
        LD A,$03                          ; 0CD0 3e 03
        LD (ship1),A                      ; 0CD2 32 40 81
        LD (ship2),A                      ; 0CD5 32 45 81
        LD (ship3),A                      ; 0CD8 32 4a 81
        LD A,$01                          ; 0CDB 3e 01
        LD HL,aliens                      ; 0CDD 21 82 81
        LD DE,$0014                       ; 0CE0 11 14 00
        LD B,$08                          ; 0CE3 06 08
L0CE5:
        LD (HL),A                         ; 0CE5 77
        ADD HL,DE                         ; 0CE6 19
        DEC B                             ; 0CE7 05
        JP nz,L0CE5                       ; 0CE8 c2 e5 0c
        RET                               ; 0CEB c9

; Copy H bytes IX->IY, steps BC and DE
copy_strided:
        NOP                               ; 0CEC 00
L0CED:
        LD A,(IX+$00)                     ; 0CED dd 7e 00
        LD (IY+$00),A                     ; 0CF0 fd 77 00
        ADD IX,BC                         ; 0CF3 dd 09
        ADD IY,DE                         ; 0CF5 fd 19
        DEC H                             ; 0CF7 25
        JP nz,L0CED                       ; 0CF8 c2 ed 0c
        RET                               ; 0CFB c9

; Scores and the maker's name
draw_header:
        NOP                               ; 0CFC 00
        LD DE,txt_0D5F                    ; 0CFD 11 5f 0d
        CALL print_text                   ; 0D00 cd 80 09
        LD DE,num_0D7E                    ; 0D03 11 7e 0d
        CALL print_bcd                    ; 0D06 cd dd 09
        LD DE,num_0D84                    ; 0D09 11 84 0d
        CALL print_bcd                    ; 0D0C cd dd 09
        LD DE,num_0D8A                    ; 0D0F 11 8a 0d
        CALL print_bcd                    ; 0D12 cd dd 09
        LD HL,hiname_1                    ; 0D15 21 54 80
        LD B,$0A                          ; 0D18 06 0a
        LD C,$00                          ; 0D1A 0e 00
L0D1C:
        LD A,(HL)                         ; 0D1C 7e
        CP $24                            ; 0D1D fe 24
        JP nz,L0D23                       ; 0D1F c2 23 0d
        INC C                             ; 0D22 0c
L0D23:
        INC HL                            ; 0D23 23
        DEC B                             ; 0D24 05
        JP nz,L0D1C                       ; 0D25 c2 1c 0d
        LD A,C                            ; 0D28 79
        RRCA                              ; 0D29 0f
        AND $0F                           ; 0D2A e6 0f
        ADD A,$09                         ; 0D2C c6 09
        LD C,A                            ; 0D2E 4f
        LD IX,hiname_tbl                  ; 0D2F dd 21 51 80
        LD (IX+$00),$03                   ; 0D33 dd 36 00 03
        LD (IX+$01),$02                   ; 0D37 dd 36 01 02
        LD (IX+$02),C                     ; 0D3B dd 71 02
        LD (IX+$0D),$FF                   ; 0D3E dd 36 0d ff
        LD DE,hiname_tbl                  ; 0D42 11 51 80
        CALL print_text                   ; 0D45 cd 80 09
        LD A,(two_players)                ; 0D48 3a 3f 80
        OR A                              ; 0D4B b7
        RET nz                            ; 0D4C c0
        LD A,(game_active)                ; 0D4D 3a 35 80
        OR A                              ; 0D50 b7
        RET z                             ; 0D51 c8
        LD DE,txt_0D90                    ; 0D52 11 90 0d
        CALL print_text                   ; 0D55 cd 80 09
        LD DE,txt_0D9A                    ; 0D58 11 9a 0d
        CALL print_text                   ; 0D5B cd 80 09
        RET                               ; 0D5E c9

txt_0D5F:
; " 1'ST     HI-SCORE     2'ND"
        DB $04,$00,$00                    ; 0D5F colour, column, row
        DB $24,$01,$29,$1C,$1D,$24,$24,$24,$24,$24,$11,$12; 0D62
        DB $2B,$1C,$0C,$18,$1B,$0E,$24,$24,$24,$24,$24,$02; 0D6E
        DB $29,$17,$0D,$FF                ; 0D7A

num_0D7E:
        DB $07,$01,$00                    ; 0D7E colour, column, row
        DW p1_score                       ; 0D81
        DB $06                            ; 0D83 digits

num_0D84:
        DB $07,$01,$0B                    ; 0D84 colour, column, row
        DW hiscore_tbl                    ; 0D87
        DB $06                            ; 0D89 digits

num_0D8A:
        DB $07,$01,$16                    ; 0D8A colour, column, row
        DW p2_score                       ; 0D8D
        DB $06                            ; 0D8F digits

txt_0D90:
; "      "
        DB $04,$00,$16                    ; 0D90 colour, column, row
        DB $24,$24,$24,$24,$24,$24,$FF    ; 0D93

txt_0D9A:
; "      "
        DB $07,$01,$16                    ; 0D9A colour, column, row
        DB $24,$24,$24,$24,$24,$24,$FF    ; 0D9D

title_screen:
        NOP                               ; 0DA4 00
        LD A,$01                          ; 0DA5 3e 01
        LD (exclusive),A                  ; 0DA7 32 04 80
        LD A,$40                          ; 0DAA 3e 40
        CALL sys_wait                     ; 0DAC cd b2 02
        LD DE,txt_0DF2                    ; 0DAF 11 f2 0d
        CALL scroll_text                  ; 0DB2 cd 48 2a
        LD A,$40                          ; 0DB5 3e 40
        CALL sys_wait                     ; 0DB7 cd b2 02
        LD DE,txt_0E0B                    ; 0DBA 11 0b 0e
        CALL scroll_text                  ; 0DBD cd 48 2a
        LD A,$40                          ; 0DC0 3e 40
        CALL sys_wait                     ; 0DC2 cd b2 02
        LD DE,txt_0E1A                    ; 0DC5 11 1a 0e
        CALL scroll_text                  ; 0DC8 cd 48 2a
        LD A,$40                          ; 0DCB 3e 40
        CALL sys_wait                     ; 0DCD cd b2 02
        LD DE,txt_0E2B                    ; 0DD0 11 2b 0e
        CALL print_text                   ; 0DD3 cd 80 09
        LD A,$40                          ; 0DD6 3e 40
        CALL sys_wait                     ; 0DD8 cd b2 02
        LD DE,txt_0E40                    ; 0DDB 11 40 0e
        CALL print_text                   ; 0DDE cd 80 09
        LD A,$80                          ; 0DE1 3e 80
        CALL sys_wait                     ; 0DE3 cd b2 02
        LD DE,txt_3FD0                    ; 0DE6 11 d0 3f
        CALL print_text                   ; 0DE9 cd 80 09
        JP patch_title                    ; 0DEC c3 a0 3f
        DB $B2,$02,$C9                    ; 0DEF

txt_0DF2:
; "TRIP TO THE SPACE WAR"
        DB $03,$06,$05                    ; 0DF2 colour, column, row
        DB $1D,$1B,$12,$19,$24,$1D,$18,$24,$1D,$11,$0E,$24; 0DF5
        DB $1C,$19,$0A,$0C,$0E,$24,$20,$0A,$1B,$FF; 0E01

txt_0E0B:
; "MOON CRESTA"
        DB $02,$09,$09                    ; 0E0B colour, column, row
        DB $16,$18,$18,$17,$24,$0C,$1B,$0E,$1C,$1D,$0A,$FF; 0E0E

txt_0E1A:
; "TRY IT NOW !!"
        DB $0E,$0E,$09                    ; 0E1A colour, column, row
        DB $1D,$1B,$22,$24,$12,$1D,$24,$17,$18,$20,$24,$28; 0E1D
        DB $28,$FF                        ; 0E29

txt_0E2B:
; "YOU CAN GET A LOT"
        DB $04,$11,$06                    ; 0E2B colour, column, row
        DB $22,$18,$1E,$24,$0C,$0A,$17,$24,$10,$0E,$1D,$24; 0E2E
        DB $0A,$24,$15,$18,$1D,$FF        ; 0E3A

txt_0E40:
; "OF FUN AND THRILL"
        DB $04,$13,$06                    ; 0E40 colour, column, row
        DB $18,$0F,$24,$0F,$1E,$17,$24,$0A,$17,$0D,$24,$1D; 0E43
        DB $11,$1B,$12,$15,$15,$FF        ; 0E4F
        DB $07,$1B,$0A,$3E,$3C,$3A,$38,$36; 0E55
        DB $34,$32,$30,$FF                ; 0E5D

draw_credit:
        NOP                               ; 0E61 00
        LD A,(credits_per_coin)           ; 0E62 3a 3a 80
        CP $04                            ; 0E65 fe 04
        JP z,L0E77                        ; 0E67 ca 77 0e
        LD DE,txt_0E8B                    ; 0E6A 11 8b 0e
        CALL print_text                   ; 0E6D cd 80 09
        LD DE,num_0E95                    ; 0E70 11 95 0e
        CALL print_bcd                    ; 0E73 cd dd 09
        RET                               ; 0E76 c9
L0E77:
        LD DE,txt_0E7E                    ; 0E77 11 7e 0e
        CALL print_text                   ; 0E7A cd 80 09
        RET                               ; 0E7D c9

txt_0E7E:
; "FREE PLAY"
        DB $05,$1F,$00                    ; 0E7E colour, column, row
        DB $0F,$1B,$0E,$0E,$24,$19,$15,$0A,$22,$FF; 0E81

txt_0E8B:
; "CREDIT"
        DB $05,$1F,$00                    ; 0E8B colour, column, row
        DB $0C,$1B,$0E,$0D,$12,$1D,$FF    ; 0E8E

num_0E95:
        DB $05,$1F,$07                    ; 0E95 colour, column, row
        DW credits                        ; 0E98
        DB $02                            ; 0E9A digits

prompt_1p:
        NOP                               ; 0E9B 00
        LD DE,txt_0EAF                    ; 0E9C 11 af 0e
        CALL print_text                   ; 0E9F cd 80 09
        LD DE,txt_0EB7                    ; 0EA2 11 b7 0e
        CALL print_text                   ; 0EA5 cd 80 09
        LD DE,txt_0ECA                    ; 0EA8 11 ca 0e
        CALL print_text                   ; 0EAB cd 80 09
        RET                               ; 0EAE c9

txt_0EAF:
; "PUSH"
        DB $04,$10,$0C                    ; 0EAF colour, column, row
        DB $19,$1E,$1C,$11,$FF            ; 0EB2

txt_0EB7:
; "1 PLAYER BUTTON"
        DB $04,$12,$07                    ; 0EB7 colour, column, row
        DB $01,$24,$19,$15,$0A,$22,$0E,$1B,$24,$0B,$1E,$1D; 0EBA
        DB $1D,$18,$17,$FF                ; 0EC6

txt_0ECA:
; "ONLY"
        DB $04,$14,$0C                    ; 0ECA colour, column, row
        DB $18,$17,$15,$22,$FF            ; 0ECD

prompt_2p:
        NOP                               ; 0ED2 00
        LD DE,txt_0EE6                    ; 0ED3 11 e6 0e
        CALL print_text                   ; 0ED6 cd 80 09
        LD DE,txt_0EEE                    ; 0ED9 11 ee 0e
        CALL print_text                   ; 0EDC cd 80 09
        LD DE,txt_0F02                    ; 0EDF 11 02 0f
        CALL print_text                   ; 0EE2 cd 80 09
        RET                               ; 0EE5 c9

txt_0EE6:
; "PUSH"
        DB $04,$10,$0C                    ; 0EE6 colour, column, row
        DB $19,$1E,$1C,$11,$FF            ; 0EE9

txt_0EEE:
; "1 OR 2 PLAYERS  "
        DB $04,$12,$07                    ; 0EEE colour, column, row
        DB $01,$24,$18,$1B,$24,$02,$24,$19,$15,$0A,$22,$0E; 0EF1
        DB $1B,$1C,$24,$24,$FF            ; 0EFD

txt_0F02:
; "BUTTON"
        DB $04,$14,$0B                    ; 0F02 colour, column, row
        DB $0B,$1E,$1D,$1D,$18,$17,$FF    ; 0F05

msg_player_over:
        NOP                               ; 0F0C 00
        LD A,(bonus_used)                 ; 0F0D 3a 9e 80
        OR A                              ; 0F10 b7
        JP nz,L0F1B                       ; 0F11 c2 1b 0f
        LD A,(bonus_earned)               ; 0F14 3a 9d 80
        OR A                              ; 0F17 b7
        JP nz,L0F34                       ; 0F18 c2 34 0f
L0F1B:
        LD A,(cur_player)                 ; 0F1B 3a 40 80
        OR A                              ; 0F1E b7
        JP nz,L0F28                       ; 0F1F c2 28 0f
        LD DE,txt_0F40                    ; 0F22 11 40 0f
        JP L0F2B                          ; 0F25 c3 2b 0f
L0F28:
        LD DE,txt_0F51                    ; 0F28 11 51 0f
L0F2B:
        CALL print_text                   ; 0F2B cd 80 09
        LD A,$80                          ; 0F2E 3e 80
        CALL sys_wait                     ; 0F30 cd b2 02
        RET                               ; 0F33 c9
L0F34:
        LD DE,txt_0F62                    ; 0F34 11 62 0f
        CALL print_text                   ; 0F37 cd 80 09
        LD A,$80                          ; 0F3A 3e 80
        CALL sys_wait                     ; 0F3C cd b2 02
        RET                               ; 0F3F c9

txt_0F40:
; "PLAYER 1 OVER"
        DB $00,$0D,$07                    ; 0F40 colour, column, row
        DB $19,$15,$0A,$22,$0E,$1B,$24,$01,$24,$18,$1F,$0E; 0F43
        DB $1B,$FF                        ; 0F4F

txt_0F51:
; "PLAYER 2 OVER"
        DB $00,$0D,$07                    ; 0F51 colour, column, row
        DB $19,$15,$0A,$22,$0E,$1B,$24,$02,$24,$18,$1F,$0E; 0F54
        DB $1B,$FF                        ; 0F60

txt_0F62:
; "ENJOY ANOTHER GAME"
        DB $00,$0D,$04                    ; 0F62 colour, column, row
        DB $0E,$17,$13,$18,$22,$24,$0A,$17,$18,$1D,$11,$0E; 0F65
        DB $1B,$24,$10,$0A,$16,$0E,$FF    ; 0F71

msg_game_over:
        NOP                               ; 0F78 00
        LD DE,txt_0F8E                    ; 0F79 11 8e 0f
        CALL print_text                   ; 0F7C cd 80 09
        LD A,$01                          ; 0F7F 3e 01
        LD (exclusive),A                  ; 0F81 32 04 80
        LD A,$80                          ; 0F84 3e 80
        CALL sys_wait                     ; 0F86 cd b2 02
        XOR A                             ; 0F89 af
        LD (exclusive),A                  ; 0F8A 32 04 80
        RET                               ; 0F8D c9

txt_0F8E:
; "GAME OVER"
        DB $00,$11,$09                    ; 0F8E colour, column, row
        DB $10,$0A,$16,$0E,$24,$18,$1F,$0E,$1B,$FF; 0F91
        DS 101                            ; 0F9B unused

; TASK 1. Normally every 2nd frame; every frame for the last alien from round 3 on,
; and always for type 4.
; Slot n starts at $8182 + 20*n. At $104F all eight slots are visited,
; then the old beam moves before the next pair can be selected. Type 3
; takes a separate path through $1067. Frame parity and stage time differ.
task_aliens:
        NOP                               ; 1000 00
        LD A,(alien_type)                 ; 1001 3a 3a 82
        CP $04                            ; 1004 fe 04
        JP z,L1023                        ; 1006 ca 23 10
        LD A,(stage)                      ; 1009 3a 9b 80
        AND $F0                           ; 100C e6 f0
        CP $30                            ; 100E fe 30
        JP c,L101B                        ; 1010 da 1b 10
        LD A,(aliens_left)                ; 1013 3a 3c 82
        CP $01                            ; 1016 fe 01
        JP z,L1023                        ; 1018 ca 23 10
L101B:
        LD A,(frame_lo)                   ; 101B 3a 05 80
        AND $01                           ; 101E e6 01
        JP nz,L107F                       ; 1020 c2 7f 10
L1023:
        LD A,(stage_kind)                 ; 1023 3a 3b 82
        CP $04                            ; 1026 fe 04
        JP c,L107F                        ; 1028 da 7f 10
        LD A,(aliens_left)                ; 102B 3a 3c 82
        OR A                              ; 102E b7
        JP z,L107F                        ; 102F ca 7f 10
        LD A,(stage_time_hi)              ; 1032 3a 26 82
        OR A                              ; 1035 b7
        JP nz,L1041                       ; 1036 c2 41 10
        LD A,(stage_time_lo)              ; 1039 3a 27 82
        CP $20                            ; 103C fe 20
        JP c,L107F                        ; 103E da 7f 10
L1041:
        LD A,(alien_type)                 ; 1041 3a 3a 82
        CP $03                            ; 1044 fe 03
        JP z,L1067                        ; 1046 ca 67 10
        LD B,$08                          ; 1049 06 08
        XOR A                             ; 104B af
        LD (alien_idx),A                  ; 104C 32 39 82
L104F:
        NOP                               ; 104F 00
        CALL update_alien                 ; 1050 cd 6b 11
        LD A,(alien_idx)                  ; 1053 3a 39 82
        INC A                             ; 1056 3c
        LD (alien_idx),A                  ; 1057 32 39 82
        DEC B                             ; 105A 05
        JP nz,L104F                       ; 105B c2 4f 10
        CALL move_beam                    ; 105E cd e7 10
        CALL fire_beam                    ; 1061 cd 82 10
        JP L107F                          ; 1064 c3 7f 10
L1067:
        LD A,(aliens_left)                ; 1067 3a 3c 82
        DEC A                             ; 106A 3d
        RRCA                              ; 106B 0f
        AND $03                           ; 106C e6 03
        LD (alien_idx),A                  ; 106E 32 39 82
        CALL update_alien                 ; 1071 cd 6b 11
        LD A,(alien_idx)                  ; 1074 3a 39 82
        ADD A,$04                         ; 1077 c6 04
        LD (alien_idx),A                  ; 1079 32 39 82
        CALL update_alien                 ; 107C cd 6b 11
L107F:
        CALL sys_exit                     ; 107F cd 10 03

; *** CUT FEATURE - the RET below was patched over the first instruction ***
; When two halves of a type-0 alien are exactly lined up, freeze them and fire a beam.
; Released program returns immediately here and at $216B. See also $1142.
; The firing check contains no input read. Bits 4 and 5 of stage_time_lo
; choose pair 0..3. Stride $14 twice per pair. Only the first slot is
; tested for state 2. Both active flags and BOTH coordinates must match.
; Offsets +$13 and +$27 are the same field in successive slots.
; The beam starts with the first slot's X and its Y plus eight.
fire_beam:
        RET                               ; 1082 c9
        LD A,(alien_type)                 ; 1083 3a 3a 82
        OR A                              ; 1086 b7
        RET nz                            ; 1087 c0
        LD IY,beam                        ; 1088 fd 21 73 81
        LD A,(IY+$00)                     ; 108C fd 7e 00
        OR A                              ; 108F b7
        RET nz                            ; 1090 c0
        LD IX,aliens                      ; 1091 dd 21 82 81
        LD DE,$0014                       ; 1095 11 14 00
        LD A,(stage_time_lo)              ; 1098 3a 27 82
        RRCA                              ; 109B 0f
        RRCA                              ; 109C 0f
        RRCA                              ; 109D 0f
        RRCA                              ; 109E 0f
        AND $03                           ; 109F e6 03
        LD B,A                            ; 10A1 47
        OR A                              ; 10A2 b7
        JP z,L10AE                        ; 10A3 ca ae 10
L10A6:
        ADD IX,DE                         ; 10A6 dd 19
        ADD IX,DE                         ; 10A8 dd 19
        DEC B                             ; 10AA 05
        JP nz,L10A6                       ; 10AB c2 a6 10
L10AE:
        LD A,(IX+$00)                     ; 10AE dd 7e 00
        OR A                              ; 10B1 b7
        RET z                             ; 10B2 c8
        LD A,(IX+$05)                     ; 10B3 dd 7e 05
        CP $02                            ; 10B6 fe 02
        RET nz                            ; 10B8 c0
        LD A,(IX+$14)                     ; 10B9 dd 7e 14
        OR A                              ; 10BC b7
        RET z                             ; 10BD c8
        LD H,(IX+$03)                     ; 10BE dd 66 03
        LD L,(IX+$04)                     ; 10C1 dd 6e 04
        LD A,(IX+$17)                     ; 10C4 dd 7e 17
        SUB H                             ; 10C7 94
        RET nz                            ; 10C8 c0
        LD A,(IX+$18)                     ; 10C9 dd 7e 18
        SUB L                             ; 10CC 95
        RET nz                            ; 10CD c0
        LD (IX+$13),$FF                   ; 10CE dd 36 13 ff
        LD (IX+$27),$FF                   ; 10D2 dd 36 27 ff
        LD (IY+$00),$01                   ; 10D6 fd 36 00 01
        LD A,H                            ; 10DA 7c
        ADD A,$08                         ; 10DB c6 08
        LD (IY+$03),A                     ; 10DD fd 77 03
        LD A,L                            ; 10E0 7d
        ADD A,$00                         ; 10E1 c6 00
        LD (IY+$04),A                     ; 10E3 fd 77 04
        RET                               ; 10E6 c9

; Called at $105E on eligible non-type-3 passes. No active beam in normal play.
; Advance Y by eight. The $F7 threshold ends the shot. Clearing 32 cells
; at $93E0 removes the whole trail. $1128 finds and frees the marked pair.
; PORT game/beam.py assumes zero drift. $824B has no direct store identified.
move_beam:
        NOP                               ; 10E7 00
        LD IX,beam                        ; 10E8 dd 21 73 81
        LD A,(IX+$00)                     ; 10EC dd 7e 00
        OR A                              ; 10EF b7
        RET z                             ; 10F0 c8
        LD A,(beam_dx)                    ; 10F1 3a 4b 82
        ADD A,(IX+$04)                    ; 10F4 dd 86 04
        LD (IX+$04),A                     ; 10F7 dd 77 04
        LD A,(IX+$03)                     ; 10FA dd 7e 03
        ADD A,$08                         ; 10FD c6 08
        LD (IX+$03),A                     ; 10FF dd 77 03
        CALL draw_beam                    ; 1102 cd 42 11
        LD A,(IX+$03)                     ; 1105 dd 7e 03
        CP $F7                            ; 1108 fe f7
        RET c                             ; 110A d8
        LD HL,$93E0                       ; 110B 21 e0 93
        LD B,$20                          ; 110E 06 20
L1110:
        LD (HL),$24                       ; 1110 36 24
        INC HL                            ; 1112 23
        DEC B                             ; 1113 05
        JP nz,L1110                       ; 1114 c2 10 11
        LD (IX+$00),$00                   ; 1117 dd 36 00 00
        XOR A                             ; 111B af
        LD (ship_as_tiles),A              ; 111C 32 4d 82
        LD IY,aliens                      ; 111F fd 21 82 81
        LD DE,$0014                       ; 1123 11 14 00
        LD B,$04                          ; 1126 06 04
L1128:
        LD A,(IY+$13)                     ; 1128 fd 7e 13
        CP $FF                            ; 112B fe ff
        JP nz,L1139                       ; 112D c2 39 11
        LD (IY+$13),$00                   ; 1130 fd 36 13 00
        LD (IY+$27),$00                   ; 1134 fd 36 27 00
        RET                               ; 1138 c9
L1139:
        ADD IY,DE                         ; 1139 fd 19
        ADD IY,DE                         ; 113B fd 19
        DEC B                             ; 113D 05
        JP nz,L1128                       ; 113E c2 28 11
        RET                               ; 1141 c9

; Uses tile $81, which now holds "AY" from the "(C) MAY" lettering: the beam's own art seems to be gone.
; The display accumulates cells. Collision uses only the moving tip.
; PORT game/video.py draws a replacement cyan and white tile. The original
; appearance of this disabled attack cannot be inferred from tile $81.
draw_beam:
        NOP                               ; 1142 00
        LD A,(IX+$04)                     ; 1143 dd 7e 04
        ADD A,$04                         ; 1146 c6 04
        LD B,A                            ; 1148 47
        LD A,(IX+$03)                     ; 1149 dd 7e 03
        RRCA                              ; 114C 0f
        RRCA                              ; 114D 0f
        AND $3E                           ; 114E e6 3e
        LD HL,COLATTR                     ; 1150 21 00 98
        LD E,A                            ; 1153 5f
        LD D,$00                          ; 1154 16 00
        ADD HL,DE                         ; 1156 19
        LD (HL),B                         ; 1157 70
        INC HL                            ; 1158 23
        LD (HL),$07                       ; 1159 36 07
        LD IY,$93E0                       ; 115B fd 21 e0 93
        LD A,E                            ; 115F 7b
        RRCA                              ; 1160 0f
        AND $1F                           ; 1161 e6 1f
        LD E,A                            ; 1163 5f
        ADD IY,DE                         ; 1164 fd 19
        LD (IY+$00),$81                   ; 1166 fd 36 00 81
        RET                               ; 116A c9

; Dispatch on alien state +5
update_alien:
        NOP                               ; 116B 00
        PUSH BC                           ; 116C c5
        LD IX,aliens                      ; 116D dd 21 82 81
        LD DE,$0014                       ; 1171 11 14 00
        LD A,(alien_idx)                  ; 1174 3a 39 82
        OR A                              ; 1177 b7
        JP z,L1181                        ; 1178 ca 81 11
L117B:
        ADD IX,DE                         ; 117B dd 19
        DEC A                             ; 117D 3d
        JP nz,L117B                       ; 117E c2 7b 11
L1181:
        LD A,(IX+$00)                     ; 1181 dd 7e 00
        OR A                              ; 1184 b7
        JP z,L11E3                        ; 1185 ca e3 11
        LD A,(retreat)                    ; 1188 3a 4e 82
        OR A                              ; 118B b7
        JP z,L1197                        ; 118C ca 97 11
        LD (IX+$05),$05                   ; 118F dd 36 05 05
        LD (IX+$07),$00                   ; 1193 dd 36 07 00
L1197:
        LD A,(IX+$05)                     ; 1197 dd 7e 05
        OR A                              ; 119A b7
        JP z,L11B6                        ; 119B ca b6 11
        DEC A                             ; 119E 3d
        JP z,L11BC                        ; 119F ca bc 11
        DEC A                             ; 11A2 3d
        JP z,L11C2                        ; 11A3 ca c2 11
        DEC A                             ; 11A6 3d
        JP z,L11C8                        ; 11A7 ca c8 11
        DEC A                             ; 11AA 3d
        JP z,L11CE                        ; 11AB ca ce 11
        DEC A                             ; 11AE 3d
        JP z,L11D4                        ; 11AF ca d4 11
        DEC A                             ; 11B2 3d
        JP z,L11DA                        ; 11B3 ca da 11
L11B6:
        CALL alien_enter                  ; 11B6 cd 0e 12
        JP L11E0                          ; 11B9 c3 e0 11
L11BC:
        CALL alien_hover                  ; 11BC cd 89 13
        JP L11E0                          ; 11BF c3 e0 11
L11C2:
        CALL alien_wander                 ; 11C2 cd c7 13
        JP L11E0                          ; 11C5 c3 e0 11
L11C8:
        CALL alien_attack                 ; 11C8 cd a2 14
        JP L11E0                          ; 11CB c3 e0 11
L11CE:
        CALL alien_reenter                ; 11CE cd 14 16
        JP L11E0                          ; 11D1 c3 e0 11
L11D4:
        CALL alien_retreat                ; 11D4 cd dc 16
        JP L11E0                          ; 11D7 c3 e0 11
L11DA:
        CALL alien_retreat_wait           ; 11DA cd cd 17
        JP L11E0                          ; 11DD c3 e0 11
L11E0:
        CALL draw_alien                   ; 11E0 cd 88 18
L11E3:
        POP BC                            ; 11E3 c1
        RET                               ; 11E4 c9

; Off the edge -> state 4 (re-enter)
leave_screen:
        NOP                               ; 11E5 00
        LD A,(IX+$03)                     ; 11E6 dd 7e 03
        CP $08                            ; 11E9 fe 08
        JP c,L11F7                        ; 11EB da f7 11
        LD A,(IX+$04)                     ; 11EE dd 7e 04
        CP $F4                            ; 11F1 fe f4
        RET c                             ; 11F3 d8
        CP $FC                            ; 11F4 fe fc
        RET nc                            ; 11F6 d0
L11F7:
        LD (IX+$05),$04                   ; 11F7 dd 36 05 04
        LD (IX+$07),$00                   ; 11FB dd 36 07 00
        LD (IX+$02),$00                   ; 11FF dd 36 02 00
        LD A,(alien_type)                 ; 1203 3a 3a 82
        CP $03                            ; 1206 fe 03
        RET nz                            ; 1208 c0
        LD (IX+$03),$00                   ; 1209 dd 36 03 00
        RET                               ; 120D c9

; State 0: enter in formation
alien_enter:
        NOP                               ; 120E 00
        LD A,(alien_type)                 ; 120F 3a 3a 82
        OR A                              ; 1212 b7
        JP z,L1228                        ; 1213 ca 28 12
        CP $01                            ; 1216 fe 01
        JP z,L1241                        ; 1218 ca 41 12
        CP $02                            ; 121B fe 02
        JP z,L1266                        ; 121D ca 66 12
        CP $03                            ; 1220 fe 03
        JP z,L128B                        ; 1222 ca 8b 12
        JP L12A4                          ; 1225 c3 a4 12
L1228:
        LD A,(IX+$07)                     ; 1228 dd 7e 07
        OR A                              ; 122B b7
        JP nz,L123D                       ; 122C c2 3d 12
        LD A,(alien_type)                 ; 122F 3a 3a 82
        CALL play_tune                    ; 1232 cd 92 08
        LD IY,formation_0                 ; 1235 fd 21 29 13
        CALL set_formation                ; 1239 cd bd 12
        RET                               ; 123C c9
L123D:
        CALL fly_straight                 ; 123D cd ef 12
        RET                               ; 1240 c9
L1241:
        LD A,(IX+$07)                     ; 1241 dd 7e 07
        OR A                              ; 1244 b7
        JP nz,L1262                       ; 1245 c2 62 12
        LD A,(alien_type)                 ; 1248 3a 3a 82
        CALL play_tune                    ; 124B cd 92 08
        LD A,(alien_idx)                  ; 124E 3a 39 82
        ADD A,$08                         ; 1251 c6 08
        CALL load_path                    ; 1253 cd 20 18
        LD (IX+$04),$78                   ; 1256 dd 36 04 78
        LD (IX+$03),$80                   ; 125A dd 36 03 80
        LD (IX+$01),$24                   ; 125E dd 36 01 24
L1262:
        CALL step_path                    ; 1262 cd 20 1a
        RET                               ; 1265 c9
L1266:
        LD A,(IX+$07)                     ; 1266 dd 7e 07
        OR A                              ; 1269 b7
        JP nz,L1287                       ; 126A c2 87 12
        LD A,(alien_type)                 ; 126D 3a 3a 82
        CALL play_tune                    ; 1270 cd 92 08
        LD A,(alien_idx)                  ; 1273 3a 39 82
        ADD A,$10                         ; 1276 c6 10
        CALL load_path                    ; 1278 cd 20 18
        LD (IX+$04),$78                   ; 127B dd 36 04 78
        LD (IX+$03),$80                   ; 127F dd 36 03 80
        LD (IX+$01),$24                   ; 1283 dd 36 01 24
L1287:
        CALL step_path                    ; 1287 cd 20 1a
        RET                               ; 128A c9
L128B:
        LD A,(IX+$07)                     ; 128B dd 7e 07
        OR A                              ; 128E b7
        JP nz,L12A0                       ; 128F c2 a0 12
        LD A,(alien_type)                 ; 1292 3a 3a 82
        CALL play_tune                    ; 1295 cd 92 08
        LD IY,formation_3                 ; 1298 fd 21 49 13
        CALL set_formation                ; 129C cd bd 12
        RET                               ; 129F c9
L12A0:
        CALL fly_straight                 ; 12A0 cd ef 12
        RET                               ; 12A3 c9
L12A4:
        LD A,(IX+$07)                     ; 12A4 dd 7e 07
        OR A                              ; 12A7 b7
        JP nz,L12B9                       ; 12A8 c2 b9 12
        LD A,(alien_type)                 ; 12AB 3a 3a 82
        CALL play_tune                    ; 12AE cd 92 08
        LD IY,formation_4                 ; 12B1 fd 21 69 13
        CALL set_formation                ; 12B5 cd bd 12
        RET                               ; 12B8 c9
L12B9:
        CALL fly_straight                 ; 12B9 cd ef 12
        RET                               ; 12BC c9

set_formation:
        NOP                               ; 12BD 00
        LD A,(alien_idx)                  ; 12BE 3a 39 82
        RLCA                              ; 12C1 07
        RLCA                              ; 12C2 07
        AND $1C                           ; 12C3 e6 1c
        LD E,A                            ; 12C5 5f
        LD D,$00                          ; 12C6 16 00
        ADD IY,DE                         ; 12C8 fd 19
        LD A,(IY+$00)                     ; 12CA fd 7e 00
        LD (IX+$03),A                     ; 12CD dd 77 03
        LD A,(IY+$01)                     ; 12D0 fd 7e 01
        LD (IX+$04),A                     ; 12D3 dd 77 04
        LD A,(IY+$02)                     ; 12D6 fd 7e 02
        LD (IX+$0A),A                     ; 12D9 dd 77 0a
        LD A,(IY+$03)                     ; 12DC fd 7e 03
        LD (IX+$0B),A                     ; 12DF dd 77 0b
        LD (IX+$01),$24                   ; 12E2 dd 36 01 24
        LD (IX+$06),$10                   ; 12E6 dd 36 06 10
        LD (IX+$07),$01                   ; 12EA dd 36 07 01
        RET                               ; 12EE c9

fly_straight:
        LD A,(IX+$06)                     ; 12EF dd 7e 06
        AND $01                           ; 12F2 e6 01
        JP z,L12FA                        ; 12F4 ca fa 12
        DEC (IX+$01)                      ; 12F7 dd 35 01
L12FA:
        LD A,(IX+$03)                     ; 12FA dd 7e 03
        ADD A,(IX+$0A)                    ; 12FD dd 86 0a
        LD (IX+$03),A                     ; 1300 dd 77 03
        LD A,(IX+$04)                     ; 1303 dd 7e 04
        ADD A,(IX+$0B)                    ; 1306 dd 86 0b
        LD (IX+$04),A                     ; 1309 dd 77 04
        DEC (IX+$06)                      ; 130C dd 35 06
        RET nz                            ; 130F c0
        LD A,(alien_type)                 ; 1310 3a 3a 82
        OR A                              ; 1313 b7
        JP z,L1320                        ; 1314 ca 20 13
        LD (IX+$05),$01                   ; 1317 dd 36 05 01
        LD (IX+$07),$00                   ; 131B dd 36 07 00
        RET                               ; 131F c9
L1320:
        LD (IX+$05),$02                   ; 1320 dd 36 05 02
        LD (IX+$07),$00                   ; 1324 dd 36 07 00
        RET                               ; 1328 c9

; 8 aliens x (y, x, dy, dx)
formation_0:
        DB $60,$70,$FE,$FE                ; 1329  eye slot 0, pair 0
        DB $60,$70,$FE,$FE                ; 132D  eye slot 1, pair 0
        DB $60,$78,$FF,$00                ; 1331  eye slot 2, pair 1
        DB $60,$78,$FF,$00                ; 1335  eye slot 3, pair 1
        DB $60,$80,$FE,$02                ; 1339  eye slot 4, pair 2
        DB $60,$80,$FE,$02                ; 133D  eye slot 5, pair 2
        DB $58,$78,$FE,$00                ; 1341  eye slot 6, pair 3
        DB $58,$78,$FE,$00                ; 1345  eye slot 7, pair 3

; Meteors
formation_3:
        DB $30,$20,$06,$04                ; 1349
        DB $20,$B0,$06,$FD                ; 134D
        DB $20,$40,$06,$03                ; 1351
        DB $50,$90,$06,$FC                ; 1355
        DB $60,$A0,$06,$FD                ; 1359
        DB $40,$50,$04,$02                ; 135D
        DB $70,$C0,$05,$FC                ; 1361
        DB $80,$50,$06,$04                ; 1365

formation_4:
        DB $00,$20,$02,$00                ; 1369
        DB $00,$38,$03,$00                ; 136D
        DB $00,$50,$02,$00                ; 1371
        DB $00,$68,$03,$00                ; 1375
        DB $00,$88,$03,$00                ; 1379
        DB $00,$A0,$02,$00                ; 137D
        DB $00,$B8,$03,$00                ; 1381
        DB $00,$D0,$02,$00                ; 1385

; State 1
alien_hover:
        NOP                               ; 1389 00
        LD A,(alien_type)                 ; 138A 3a 3a 82
        CP $03                            ; 138D fe 03
        JP z,L13BE                        ; 138F ca be 13
        CP $04                            ; 1392 fe 04
        JP z,L13BE                        ; 1394 ca be 13
        LD A,(IX+$07)                     ; 1397 dd 7e 07
        OR A                              ; 139A b7
        JP nz,L13B7                       ; 139B c2 b7 13
        LD HL,rnd1                        ; 139E 21 41 82
        LD B,$01                          ; 13A1 06 01
        LD C,$00                          ; 13A3 0e 00
        LD A,(alien_type)                 ; 13A5 3a 3a 82
        CP $01                            ; 13A8 fe 01
        JP nz,L13AF                       ; 13AA c2 af 13
        LD C,$50                          ; 13AD 0e 50
L13AF:
        CALL next_path                    ; 13AF cd 08 18
        XOR $01                           ; 13B2 ee 01
        CALL load_path                    ; 13B4 cd 20 18
L13B7:
        CALL step_path                    ; 13B7 cd 20 1a
        CALL leave_screen                 ; 13BA cd e5 11
        RET                               ; 13BD c9
L13BE:
        LD (IX+$05),$02                   ; 13BE dd 36 05 02
        LD (IX+$07),$00                   ; 13C2 dd 36 07 00
        RET                               ; 13C6 c9

; State 2
alien_wander:
        NOP                               ; 13C7 00
        LD A,(alien_type)                 ; 13C8 3a 3a 82
        OR A                              ; 13CB b7
        JP z,L13E1                        ; 13CC ca e1 13
        CP $01                            ; 13CF fe 01
        JP z,L142E                        ; 13D1 ca 2e 14
        CP $02                            ; 13D4 fe 02
        JP z,L142E                        ; 13D6 ca 2e 14
        CP $03                            ; 13D9 fe 03
        JP z,L1466                        ; 13DB ca 66 14
        JP L147C                          ; 13DE c3 7c 14
L13E1:
        LD A,(IX+$07)                     ; 13E1 dd 7e 07
        OR A                              ; 13E4 b7
        JP nz,L13F3                       ; 13E5 c2 f3 13
        LD A,(stage_time_lo)              ; 13E8 3a 27 82
        RRCA                              ; 13EB 0f
        AND $01                           ; 13EC e6 01
        ADD A,$02                         ; 13EE c6 02
        CALL load_path                    ; 13F0 cd 20 18
; The $FF marker suppresses step_path and the subsequent dive decision.
; Only the wandering pair waits. Other slots continue to run.
L13F3:
        LD A,(IX+$13)                     ; 13F3 dd 7e 13
        CP $FF                            ; 13F6 fe ff
        RET z                             ; 13F8 c8
        CALL step_path                    ; 13F9 cd 20 1a
        CALL leave_screen                 ; 13FC cd e5 11
        LD A,(alien_idx)                  ; 13FF 3a 39 82
        AND $01                           ; 1402 e6 01
        JP z,L141F                        ; 1404 ca 1f 14
        LD A,(stage)                      ; 1407 3a 9b 80
        AND $F0                           ; 140A e6 f0
        JP z,L141F                        ; 140C ca 1f 14
        PUSH IX                           ; 140F dd e5
        POP IY                            ; 1411 fd e1
        LD DE,$FFEC                       ; 1413 11 ec ff
        ADD IY,DE                         ; 1416 fd 19
        LD A,(IY+$00)                     ; 1418 fd 7e 00
        OR A                              ; 141B b7
        JP z,L1425                        ; 141C ca 25 14
L141F:
        JP patch_wander                   ; 141F c3 00 1f
L1422:
        CP $05                            ; 1422 fe 05
        RET nc                            ; 1424 d0
L1425:
        LD (IX+$05),$03                   ; 1425 dd 36 05 03
        LD (IX+$07),$00                   ; 1429 dd 36 07 00
        RET                               ; 142D c9
L142E:
        LD A,(IX+$07)                     ; 142E dd 7e 07
        OR A                              ; 1431 b7
        JP nz,L144F                       ; 1432 c2 4f 14
        LD A,(max_divers)                 ; 1435 3a 3d 82
        LD B,A                            ; 1438 47
        LD A,(divers)                     ; 1439 3a 3e 82
        CP B                              ; 143C b8
        JP c,L1456                        ; 143D da 56 14
        LD HL,rnd2                        ; 1440 21 42 82
        LD B,$07                          ; 1443 06 07
        LD C,$30                          ; 1445 0e 30
        CALL next_path                    ; 1447 cd 08 18
        XOR $01                           ; 144A ee 01
        CALL load_path                    ; 144C cd 20 18
L144F:
        CALL step_path                    ; 144F cd 20 1a
        CALL leave_screen                 ; 1452 cd e5 11
        RET                               ; 1455 c9
L1456:
        LD A,(divers)                     ; 1456 3a 3e 82
        INC A                             ; 1459 3c
        LD (divers),A                     ; 145A 32 3e 82
        LD (IX+$05),$03                   ; 145D dd 36 05 03
        LD (IX+$07),$00                   ; 1461 dd 36 07 00
        RET                               ; 1465 c9
L1466:
        LD A,(IX+$03)                     ; 1466 dd 7e 03
        ADD A,(IX+$0A)                    ; 1469 dd 86 0a
        LD (IX+$03),A                     ; 146C dd 77 03
        LD A,(IX+$04)                     ; 146F dd 7e 04
        ADD A,(IX+$0B)                    ; 1472 dd 86 0b
        LD (IX+$04),A                     ; 1475 dd 77 04
        CALL leave_screen                 ; 1478 cd e5 11
        RET                               ; 147B c9
L147C:
        LD A,(IX+$07)                     ; 147C dd 7e 07
        OR A                              ; 147F b7
        JP nz,L1490                       ; 1480 c2 90 14
        LD HL,rnd2                        ; 1483 21 42 82
        LD B,$01                          ; 1486 06 01
        LD C,$52                          ; 1488 0e 52
        CALL next_path                    ; 148A cd 08 18
        CALL load_path                    ; 148D cd 20 18
L1490:
        CALL step_path                    ; 1490 cd 20 1a
        CALL leave_screen                 ; 1493 cd e5 11
        LD A,(max_divers)                 ; 1496 3a 3d 82
        LD B,A                            ; 1499 47
        LD A,(divers)                     ; 149A 3a 3e 82
        CP B                              ; 149D b8
        JP c,L1456                        ; 149E da 56 14
        RET                               ; 14A1 c9

; State 3: dive. Path chosen from where the ship is.
alien_attack:
        NOP                               ; 14A2 00
        LD A,(alien_type)                 ; 14A3 3a 3a 82
        OR A                              ; 14A6 b7
        JP z,L14BA                        ; 14A7 ca ba 14
        CP $01                            ; 14AA fe 01
        JP z,L14BA                        ; 14AC ca ba 14
        CP $02                            ; 14AF fe 02
        JP z,L14BA                        ; 14B1 ca ba 14
        CP $03                            ; 14B4 fe 03
        RET z                             ; 14B6 c8
        JP L1559                          ; 14B7 c3 59 15
L14BA:
        LD A,(stage)                      ; 14BA 3a 9b 80
        AND $F0                           ; 14BD e6 f0
        CP $10                            ; 14BF fe 10
        JP c,L14CC                        ; 14C1 da cc 14
        LD A,(aliens_left)                ; 14C4 3a 3c 82
        CP $01                            ; 14C7 fe 01
        JP z,L159B                        ; 14C9 ca 9b 15
L14CC:
        LD A,(IX+$07)                     ; 14CC dd 7e 07
        OR A                              ; 14CF b7
        JP nz,L1545                       ; 14D0 c2 45 15
        LD A,(ship_cx)                    ; 14D3 3a 2b 82
        SUB $20                           ; 14D6 d6 20
        LD B,A                            ; 14D8 47
        LD A,(ship_cx)                    ; 14D9 3a 2b 82
        ADD A,$20                         ; 14DC c6 20
        LD C,A                            ; 14DE 4f
        LD A,(IX+$04)                     ; 14DF dd 7e 04
        CP B                              ; 14E2 b8
        JP c,L1507                        ; 14E3 da 07 15
        CP C                              ; 14E6 b9
        JP nc,L1507                       ; 14E7 d2 07 15
        LD A,(IX+$03)                     ; 14EA dd 7e 03
        CP $80                            ; 14ED fe 80
        JP c,L14FA                        ; 14EF da fa 14
        CP $A0                            ; 14F2 fe a0
        JP nc,L14FA                       ; 14F4 d2 fa 14
        JP L1525                          ; 14F7 c3 25 15
L14FA:
        CP $60                            ; 14FA fe 60
        JP c,L1511                        ; 14FC da 11 15
        CP $80                            ; 14FF fe 80
        JP nc,L1511                       ; 1501 d2 11 15
        JP L151B                          ; 1504 c3 1b 15
L1507:
        LD HL,rnd3                        ; 1507 21 43 82
        LD B,$0F                          ; 150A 06 0f
        LD C,$40                          ; 150C 0e 40
        JP L152F                          ; 150E c3 2f 15
L1511:
        LD HL,rnd4                        ; 1511 21 44 82
        LD B,$0F                          ; 1514 06 0f
        LD C,$20                          ; 1516 0e 20
        JP L152F                          ; 1518 c3 2f 15
L151B:
        LD HL,rnd5                        ; 151B 21 45 82
        LD B,$03                          ; 151E 06 03
        LD C,$20                          ; 1520 0e 20
        JP L152F                          ; 1522 c3 2f 15
L1525:
        LD HL,rnd6                        ; 1525 21 46 82
        LD B,$03                          ; 1528 06 03
        LD C,$1C                          ; 152A 0e 1c
        JP L152F                          ; 152C c3 2f 15
L152F:
        CALL next_path                    ; 152F cd 08 18
        LD B,A                            ; 1532 47
        LD A,(IX+$05)                     ; 1533 dd 7e 05
        CP $02                            ; 1536 fe 02
        JP nz,L1541                       ; 1538 c2 41 15
        LD A,B                            ; 153B 78
        XOR $01                           ; 153C ee 01
        JP L1542                          ; 153E c3 42 15
L1541:
        LD A,B                            ; 1541 78
L1542:
        CALL load_path                    ; 1542 cd 20 18
L1545:
        CALL step_path                    ; 1545 cd 20 1a
        CALL leave_screen                 ; 1548 cd e5 11
        LD A,(IX+$05)                     ; 154B dd 7e 05
        CP $04                            ; 154E fe 04
        RET nz                            ; 1550 c0
        LD A,(divers)                     ; 1551 3a 3e 82
        DEC A                             ; 1554 3d
        LD (divers),A                     ; 1555 32 3e 82
        RET                               ; 1558 c9
L1559:
        LD A,(IX+$07)                     ; 1559 dd 7e 07
        OR A                              ; 155C b7
        JP nz,L1578                       ; 155D c2 78 15
        LD (IX+$0B),$00                   ; 1560 dd 36 0b 00
        LD A,(stage)                      ; 1564 3a 9b 80
        RRCA                              ; 1567 0f
        RRCA                              ; 1568 0f
        RRCA                              ; 1569 0f
        RRCA                              ; 156A 0f
        RRCA                              ; 156B 0f
        RRCA                              ; 156C 0f
        AND $03                           ; 156D e6 03
        ADD A,$04                         ; 156F c6 04
        LD (IX+$0A),A                     ; 1571 dd 77 0a
        LD (IX+$07),$01                   ; 1574 dd 36 07 01
L1578:
        LD A,(IX+$04)                     ; 1578 dd 7e 04
        ADD A,(IX+$0B)                    ; 157B dd 86 0b
        LD (IX+$04),A                     ; 157E dd 77 04
        LD A,(IX+$03)                     ; 1581 dd 7e 03
        ADD A,(IX+$0A)                    ; 1584 dd 86 0a
        LD (IX+$03),A                     ; 1587 dd 77 03
        CALL leave_screen                 ; 158A cd e5 11
        LD A,(IX+$05)                     ; 158D dd 7e 05
        CP $04                            ; 1590 fe 04
        RET nz                            ; 1592 c0
        LD A,(divers)                     ; 1593 3a 3e 82
        DEC A                             ; 1596 3d
        LD (divers),A                     ; 1597 32 3e 82
        RET                               ; 159A c9
L159B:
        LD A,(alien_type)                 ; 159B 3a 3a 82
        CP $01                            ; 159E fe 01
        JP z,L15F9                        ; 15A0 ca f9 15
        LD A,(IX+$07)                     ; 15A3 dd 7e 07
        OR A                              ; 15A6 b7
        JP nz,L15F6                       ; 15A7 c2 f6 15
        LD A,(rnd6)                       ; 15AA 3a 46 82
        INC A                             ; 15AD 3c
        LD (rnd6),A                       ; 15AE 32 46 82
        LD A,(ship_cx)                    ; 15B1 3a 2b 82
        LD B,A                            ; 15B4 47
        LD A,(IX+$04)                     ; 15B5 dd 7e 04
        SUB B                             ; 15B8 90
        JP c,L15CA                        ; 15B9 da ca 15
        LD B,A                            ; 15BC 47
        LD A,(rnd6)                       ; 15BD 3a 46 82
        OR $54                            ; 15C0 f6 54
        AND $55                           ; 15C2 e6 55
        LD (rnd6),A                       ; 15C4 32 46 82
        JP L15D7                          ; 15C7 c3 d7 15
L15CA:
        CPL                               ; 15CA 2f
        INC A                             ; 15CB 3c
        LD B,A                            ; 15CC 47
        LD A,(rnd6)                       ; 15CD 3a 46 82
        OR $56                            ; 15D0 f6 56
        AND $57                           ; 15D2 e6 57
        LD (rnd6),A                       ; 15D4 32 46 82
L15D7:
        CALL load_path                    ; 15D7 cd 20 18
        LD A,(rnd6)                       ; 15DA 3a 46 82
        AND $01                           ; 15DD e6 01
        JP nz,L15F6                       ; 15DF c2 f6 15
        LD A,B                            ; 15E2 78
        RRCA                              ; 15E3 0f
        RRCA                              ; 15E4 0f
        RRCA                              ; 15E5 0f
        RRCA                              ; 15E6 0f
        RRCA                              ; 15E7 0f
        AND $07                           ; 15E8 e6 07
        ADD A,$00                         ; 15EA c6 00
        CP $02                            ; 15EC fe 02
        JP nc,L15F3                       ; 15EE d2 f3 15
        LD A,$01                          ; 15F1 3e 01
L15F3:
        LD (IX+$11),A                     ; 15F3 dd 77 11
L15F6:
        JP L1545                          ; 15F6 c3 45 15
L15F9:
        LD A,(IX+$07)                     ; 15F9 dd 7e 07
        OR A                              ; 15FC b7
        JP nz,L160D                       ; 15FD c2 0d 16
        LD HL,rnd6                        ; 1600 21 46 82
        LD B,$07                          ; 1603 06 07
        LD C,$58                          ; 1605 0e 58
        CALL next_path                    ; 1607 cd 08 18
        CALL load_path                    ; 160A cd 20 18
L160D:
        JP L1545                          ; 160D c3 45 15
        CALL leave_screen                 ; 1610 cd e5 11
        RET                               ; 1613 c9

; State 4
alien_reenter:
        NOP                               ; 1614 00
        LD A,(alien_type)                 ; 1615 3a 3a 82
        OR A                              ; 1618 b7
        JP z,L162E                        ; 1619 ca 2e 16
        CP $01                            ; 161C fe 01
        JP z,L1658                        ; 161E ca 58 16
        CP $02                            ; 1621 fe 02
        JP z,L162E                        ; 1623 ca 2e 16
        CP $03                            ; 1626 fe 03
        JP z,L166D                        ; 1628 ca 6d 16
        JP L1681                          ; 162B c3 81 16
L162E:
        LD A,(IX+$07)                     ; 162E dd 7e 07
        OR A                              ; 1631 b7
        JP nz,L1654                       ; 1632 c2 54 16
        LD A,(alien_type)                 ; 1635 3a 3a 82
        CALL play_tune                    ; 1638 cd 92 08
        LD HL,rnd7                        ; 163B 21 47 82
        LD B,$03                          ; 163E 06 03
        LD C,$18                          ; 1640 0e 18
        CALL next_path                    ; 1642 cd 08 18
        LD (IX+$04),$78                   ; 1645 dd 36 04 78
        LD (IX+$03),$50                   ; 1649 dd 36 03 50
        LD (IX+$01),$24                   ; 164D dd 36 01 24
        CALL load_path                    ; 1651 cd 20 18
L1654:
        CALL step_path                    ; 1654 cd 20 1a
        RET                               ; 1657 c9
L1658:
        LD A,(IX+$07)                     ; 1658 dd 7e 07
        OR A                              ; 165B b7
        JP nz,L1669                       ; 165C c2 69 16
        LD A,(alien_type)                 ; 165F 3a 3a 82
        CALL play_tune                    ; 1662 cd 92 08
        CALL teleport_in                  ; 1665 cd a3 16
        RET                               ; 1668 c9
L1669:
        CALL fly_straight                 ; 1669 cd ef 12
        RET                               ; 166C c9
L166D:
        LD (IX+$05),$00                   ; 166D dd 36 05 00
        LD (IX+$07),$00                   ; 1671 dd 36 07 00
        LD A,(aliens_left)                ; 1675 3a 3c 82
        DEC A                             ; 1678 3d
        LD (aliens_left),A                ; 1679 32 3c 82
        LD (IX+$00),$00                   ; 167C dd 36 00 00
        RET                               ; 1680 c9
L1681:
        LD A,(alien_type)                 ; 1681 3a 3a 82
        CALL play_tune                    ; 1684 cd 92 08
        LD (IX+$05),$02                   ; 1687 dd 36 05 02
        LD (IX+$07),$00                   ; 168B dd 36 07 00
        LD IY,formation_4                 ; 168F fd 21 69 13
        LD A,(ship_cx)                    ; 1693 3a 2b 82
        LD B,A                            ; 1696 47
        LD A,(stage_time_lo)              ; 1697 3a 27 82
        AND $3F                           ; 169A e6 3f
        SUB $20                           ; 169C d6 20
        ADD A,B                           ; 169E 80
        LD (IX+$04),A                     ; 169F dd 77 04
        RET                               ; 16A2 c9

; Type 1 reappears in the middle of the screen
teleport_in:
        NOP                               ; 16A3 00
        LD A,(IX+$03)                     ; 16A4 dd 7e 03
        AND $3F                           ; 16A7 e6 3f
        ADD A,$40                         ; 16A9 c6 40
        LD (IX+$03),A                     ; 16AB dd 77 03
        LD A,(aliens_left)                ; 16AE 3a 3c 82
        CP $01                            ; 16B1 fe 01
        JP nz,L16BD                       ; 16B3 c2 bd 16
        LD A,(IX+$03)                     ; 16B6 dd 7e 03
        AND $3F                           ; 16B9 e6 3f
        ADD A,$10                         ; 16BB c6 10
L16BD:
        LD A,(IX+$04)                     ; 16BD dd 7e 04
        AND $3F                           ; 16C0 e6 3f
        ADD A,$50                         ; 16C2 c6 50
        LD (IX+$04),A                     ; 16C4 dd 77 04
        LD (IX+$0A),$00                   ; 16C7 dd 36 0a 00
        LD (IX+$0B),$00                   ; 16CB dd 36 0b 00
        LD (IX+$01),$24                   ; 16CF dd 36 01 24
        LD (IX+$06),$10                   ; 16D3 dd 36 06 10
        LD (IX+$07),$01                   ; 16D7 dd 36 07 01
        RET                               ; 16DB c9

; State 5 after a loss. Types 0-2 converge, types 3 and 4 branch separately.
alien_retreat:
        NOP                               ; 16DC 00
        LD A,(alien_type)                 ; 16DD 3a 3a 82
        CP $03                            ; 16E0 fe 03
        JP z,L1736                        ; 16E2 ca 36 17
        CP $04                            ; 16E5 fe 04
        JP z,L174C                        ; 16E7 ca 4c 17
        LD A,(IX+$07)                     ; 16EA dd 7e 07
        OR A                              ; 16ED b7
        JP nz,L1700                       ; 16EE c2 00 17
        LD (IX+$06),$40                   ; 16F1 dd 36 06 40
        LD (IX+$07),$01                   ; 16F5 dd 36 07 01
        LD A,(retreat)                    ; 16F9 3a 4e 82
        DEC A                             ; 16FC 3d
        LD (retreat),A                    ; 16FD 32 4e 82
; For each unsigned coordinate p the adjustment is 7 - (p >> 4).
; The high nibble of the complement is 15 - (p >> 4). Subtract eight.
; Every value from 112 to 127 is stationary. The image stops at $24
; independently of the $40 countdown, so a motionless tail is expected.
; CAPTURE First demo loss held the final pattern for 53 display refreshes.
; PORT The corresponding sequence held for 54. These are example lengths.
L1700:
        LD A,(IX+$01)                     ; 1700 dd 7e 01
        CP $24                            ; 1703 fe 24
        JP z,L170B                        ; 1705 ca 0b 17
        INC (IX+$01)                      ; 1708 dd 34 01
L170B:
        LD A,(IX+$04)                     ; 170B dd 7e 04
        CPL                               ; 170E 2f
        RRCA                              ; 170F 0f
        RRCA                              ; 1710 0f
        RRCA                              ; 1711 0f
        RRCA                              ; 1712 0f
        AND $0F                           ; 1713 e6 0f
        SUB $08                           ; 1715 d6 08
        ADD A,(IX+$04)                    ; 1717 dd 86 04
        LD (IX+$04),A                     ; 171A dd 77 04
        LD A,(IX+$03)                     ; 171D dd 7e 03
        CPL                               ; 1720 2f
        RRCA                              ; 1721 0f
        RRCA                              ; 1722 0f
        RRCA                              ; 1723 0f
        RRCA                              ; 1724 0f
        AND $0F                           ; 1725 e6 0f
        SUB $08                           ; 1727 d6 08
        ADD A,(IX+$03)                    ; 1729 dd 86 03
        LD (IX+$03),A                     ; 172C dd 77 03
        DEC (IX+$06)                      ; 172F dd 35 06
        JP z,end_of_life                  ; 1732 ca 8a 17
        RET                               ; 1735 c9
L1736:
        LD A,(IX+$07)                     ; 1736 dd 7e 07
        OR A                              ; 1739 b7
        JP nz,L176E                       ; 173A c2 6e 17
        LD (IX+$06),$80                   ; 173D dd 36 06 80
        LD (IX+$07),$01                   ; 1741 dd 36 07 01
        XOR A                             ; 1745 af
        LD (retreat),A                    ; 1746 32 4e 82
        JP L176E                          ; 1749 c3 6e 17
L174C:
        LD A,(IX+$07)                     ; 174C dd 7e 07
        OR A                              ; 174F b7
        JP nz,L176E                       ; 1750 c2 6e 17
        LD (IX+$07),$01                   ; 1753 dd 36 07 01
        LD A,(retreat)                    ; 1757 3a 4e 82
        DEC A                             ; 175A 3d
        LD (retreat),A                    ; 175B 32 4e 82
        LD (IX+$06),$80                   ; 175E dd 36 06 80
        LD (IX+$0A),$02                   ; 1762 dd 36 0a 02
        LD (IX+$0B),$00                   ; 1766 dd 36 0b 00
        LD (IX+$07),$01                   ; 176A dd 36 07 01
L176E:
        LD A,(IX+$04)                     ; 176E dd 7e 04
        ADD A,(IX+$0B)                    ; 1771 dd 86 0b
        LD (IX+$04),A                     ; 1774 dd 77 04
        LD A,(IX+$03)                     ; 1777 dd 7e 03
        ADD A,(IX+$0A)                    ; 177A dd 86 0a
        LD (IX+$03),A                     ; 177D dd 77 03
        CALL retreat_edge                 ; 1780 cd b2 17
        DEC (IX+$06)                      ; 1783 dd 35 06
        JP z,end_of_life                  ; 1786 ca 8a 17
        RET                               ; 1789 c9

; Everything has left: tell the manager a ship was lost.
end_of_life:
        LD A,$01                          ; 178A 3e 01
        LD (exclusive),A                  ; 178C 32 04 80
        LD A,(stage)                      ; 178F 3a 9b 80
        LD (stage_resume),A               ; 1792 32 9c 80
        AND $F0                           ; 1795 e6 f0
        OR $01                            ; 1797 f6 01
        LD (stage),A                      ; 1799 32 9b 80
        XOR A                             ; 179C af
        LD (stage_time_hi),A              ; 179D 32 26 82
        LD (stage_time_lo),A              ; 17A0 32 27 82
        LD A,$01                          ; 17A3 3e 01
        LD (life_lost),A                  ; 17A5 32 33 80
        LD A,$40                          ; 17A8 3e 40
        CALL sys_wait                     ; 17AA cd b2 02
        XOR A                             ; 17AD af
        LD (exclusive),A                  ; 17AE 32 04 80
        RET                               ; 17B1 c9

retreat_edge:
        NOP                               ; 17B2 00
        LD A,(IX+$03)                     ; 17B3 dd 7e 03
        CP $02                            ; 17B6 fe 02
        JP c,L17C4                        ; 17B8 da c4 17
        LD A,(IX+$04)                     ; 17BB dd 7e 04
        CP $F4                            ; 17BE fe f4
        RET c                             ; 17C0 d8
        CP $FC                            ; 17C1 fe fc
        RET nc                            ; 17C3 d0
L17C4:
        LD (IX+$05),$06                   ; 17C4 dd 36 05 06
        LD (IX+$07),$00                   ; 17C8 dd 36 07 00
        RET                               ; 17CC c9

; State 6
alien_retreat_wait:
        NOP                               ; 17CD 00
        LD A,(IX+$07)                     ; 17CE dd 7e 07
        OR A                              ; 17D1 b7
        JP nz,L17DD                       ; 17D2 c2 dd 17
        LD (IX+$06),$80                   ; 17D5 dd 36 06 80
        LD (IX+$07),$01                   ; 17D9 dd 36 07 01
L17DD:
        DEC (IX+$06)                      ; 17DD dd 35 06
        JP z,L17E4                        ; 17E0 ca e4 17
        RET                               ; 17E3 c9
L17E4:
        LD A,$01                          ; 17E4 3e 01
        LD (exclusive),A                  ; 17E6 32 04 80
        LD A,(stage)                      ; 17E9 3a 9b 80
        LD (stage_resume),A               ; 17EC 32 9c 80
        AND $F0                           ; 17EF e6 f0
        OR $01                            ; 17F1 f6 01
        LD (stage),A                      ; 17F3 32 9b 80
        XOR A                             ; 17F6 af
        LD (stage_time_hi),A              ; 17F7 32 26 82
        LD (stage_time_lo),A              ; 17FA 32 27 82
        LD A,$01                          ; 17FD 3e 01
        LD (life_lost),A                  ; 17FF 32 33 80
        LD A,$40                          ; 1802 3e 40
        CALL sys_wait                     ; 1804 cd b2 02
        RET                               ; 1807 c9

; Cycle a counter through a group of paths (not random: always the next one)
next_path:
        NOP                               ; 1808 00
        LD A,(HL)                         ; 1809 7e
        ADD A,$06                         ; 180A c6 06
        AND B                             ; 180C a0
        LD (HL),A                         ; 180D 77
        AND $FE                           ; 180E e6 fe
        ADD A,C                           ; 1810 81
        LD C,A                            ; 1811 4f
        LD A,(IX+$0F)                     ; 1812 dd 7e 0f
        CP $01                            ; 1815 fe 01
        JP z,L181C                        ; 1817 ca 1c 18
        LD A,C                            ; 181A 79
        RET                               ; 181B c9
L181C:
        LD A,C                            ; 181C 79
        OR $01                            ; 181D f6 01
        RET                               ; 181F c9

; A indexes delay, heading, duration, turn, vertical count, horizontal count, flags.
; IY = $1C00 + 8*A. The eighth byte is skipped. Delay and persistence
; are separate counters. The velocity vector comes from $19E8.
; At $183D-$185F types 0 and 2 can force delay 2 if section I is inactive
; AND the high stage nibble is zero. Normal initialisation loads $11
; at $0CB8. Losing section I alone is insufficient to take this branch.
; PORT Alien.load retains the table value in this exceptional case.
load_path:
        NOP                               ; 1820 00
        LD IY,path_table                  ; 1821 fd 21 00 1c
        LD D,A                            ; 1825 57
        RLCA                              ; 1826 07
        RLCA                              ; 1827 07
        RLCA                              ; 1828 07
        AND $F8                           ; 1829 e6 f8
        LD E,A                            ; 182B 5f
        LD A,D                            ; 182C 7a
        RRCA                              ; 182D 0f
        RRCA                              ; 182E 0f
        RRCA                              ; 182F 0f
        RRCA                              ; 1830 0f
        RRCA                              ; 1831 0f
        AND $03                           ; 1832 e6 03
        LD D,A                            ; 1834 57
        ADD IY,DE                         ; 1835 fd 19
        LD A,(IY+$00)                     ; 1837 fd 7e 00
        LD (IX+$08),A                     ; 183A dd 77 08
        LD A,(alien_type)                 ; 183D 3a 3a 82
        CP $01                            ; 1840 fe 01
        JP z,L1863                        ; 1842 ca 63 18
        CP $03                            ; 1845 fe 03
        JP z,L1863                        ; 1847 ca 63 18
        CP $04                            ; 184A fe 04
        JP z,L1863                        ; 184C ca 63 18
        LD A,(ship1)                      ; 184F 3a 40 81
        CP $01                            ; 1852 fe 01
        JP z,L1863                        ; 1854 ca 63 18
        LD A,(stage)                      ; 1857 3a 9b 80
        AND $F0                           ; 185A e6 f0
        JP nz,L1863                       ; 185C c2 63 18
        LD (IX+$08),$02                   ; 185F dd 36 08 02
L1863:
        LD A,(IY+$01)                     ; 1863 fd 7e 01
        LD (IX+$0D),A                     ; 1866 dd 77 0d
        LD A,(IY+$02)                     ; 1869 fd 7e 02
        LD (IX+$0E),A                     ; 186C dd 77 0e
        LD A,(IY+$03)                     ; 186F fd 7e 03
        LD (IX+$0F),A                     ; 1872 dd 77 0f
        LD A,(IY+$04)                     ; 1875 fd 7e 04
        LD (IX+$10),A                     ; 1878 dd 77 10
        LD A,(IY+$05)                     ; 187B fd 7e 05
        LD (IX+$11),A                     ; 187E dd 77 11
        LD A,(IY+$06)                     ; 1881 fd 7e 06
        LD (IX+$02),A                     ; 1884 dd 77 02
        RET                               ; 1887 c9

draw_alien:
        NOP                               ; 1888 00
        LD HL,heading_sprites             ; 1889 21 a8 19
        LD A,(IX+$01)                     ; 188C dd 7e 01
        LD D,A                            ; 188F 57
        LD A,(alien_type)                 ; 1890 3a 3a 82
        CP $04                            ; 1893 fe 04
        JP nz,L18A2                       ; 1895 c2 a2 18
        LD A,(IX+$05)                     ; 1898 dd 7e 05
        CP $02                            ; 189B fe 02
        JP c,L18A2                        ; 189D da a2 18
        LD D,$01                          ; 18A0 16 01
L18A2:
        LD A,(alien_type)                 ; 18A2 3a 3a 82
        CP $03                            ; 18A5 fe 03
        JP nz,L18B2                       ; 18A7 c2 b2 18
        LD A,D                            ; 18AA 7a
        CP $1D                            ; 18AB fe 1d
        JP nc,L18B2                       ; 18AD d2 b2 18
        LD D,$1D                          ; 18B0 16 1d
L18B2:
        LD A,D                            ; 18B2 7a
        LD E,A                            ; 18B3 5f
        LD D,$00                          ; 18B4 16 00
        ADD HL,DE                         ; 18B6 19
        LD IY,SPRITES                     ; 18B7 fd 21 40 98
        LD A,(alien_type)                 ; 18BB 3a 3a 82
        CP $03                            ; 18BE fe 03
        JP z,L18D2                        ; 18C0 ca d2 18
        LD A,(alien_idx)                  ; 18C3 3a 39 82
        RLCA                              ; 18C6 07
        RLCA                              ; 18C7 07
        AND $FC                           ; 18C8 e6 fc
        LD E,A                            ; 18CA 5f
        LD D,$00                          ; 18CB 16 00
        ADD IY,DE                         ; 18CD fd 19
        JP L18DE                          ; 18CF c3 de 18
L18D2:
        LD A,(alien_idx)                  ; 18D2 3a 39 82
        AND $FC                           ; 18D5 e6 fc
        JP z,L18DE                        ; 18D7 ca de 18
        LD IY,$9850                       ; 18DA fd 21 50 98
L18DE:
        LD A,(IX+$04)                     ; 18DE dd 7e 04
        LD (IY+$00),A                     ; 18E1 fd 77 00
        LD A,(HL)                         ; 18E4 7e
        LD D,A                            ; 18E5 57
        LD A,(alien_type)                 ; 18E6 3a 3a 82
        CP $01                            ; 18E9 fe 01
        JP nz,L190F                       ; 18EB c2 0f 19
        LD A,(IX+$02)                     ; 18EE dd 7e 02
        AND $F0                           ; 18F1 e6 f0
        CP $50                            ; 18F3 fe 50
        JP nz,L190F                       ; 18F5 c2 0f 19
        LD A,D                            ; 18F8 7a
        ADD A,$08                         ; 18F9 c6 08
        XOR $07                           ; 18FB ee 07
        LD D,A                            ; 18FD 57
        LD A,(IX+$0E)                     ; 18FE dd 7e 0e
        AND $18                           ; 1901 e6 18
        CP $00                            ; 1903 fe 00
        JP z,L190F                        ; 1905 ca 0f 19
        CP $18                            ; 1908 fe 18
        JP z,L190F                        ; 190A ca 0f 19
        LD D,$E9                          ; 190D 16 e9
L190F:
        LD A,(alien_type)                 ; 190F 3a 3a 82
        OR A                              ; 1912 b7
        JP nz,L1924                       ; 1913 c2 24 19
        LD A,(alien_idx)                  ; 1916 3a 39 82
        AND $01                           ; 1919 e6 01
        JP z,L1924                        ; 191B ca 24 19
        LD A,D                            ; 191E 7a
        XOR $40                           ; 191F ee 40
        XOR $80                           ; 1921 ee 80
        LD D,A                            ; 1923 57
L1924:
        LD A,(alien_type)                 ; 1924 3a 3a 82
        CP $04                            ; 1927 fe 04
        JP nz,L1934                       ; 1929 c2 34 19
        LD A,D                            ; 192C 7a
        OR $40                            ; 192D f6 40
        AND $F7                           ; 192F e6 f7
        ADD A,$08                         ; 1931 c6 08
        LD D,A                            ; 1933 57
L1934:
        LD A,D                            ; 1934 7a
        ADD A,$20                         ; 1935 c6 20
        LD (IY+$01),A                     ; 1937 fd 77 01
        LD A,(alien_colour)               ; 193A 3a 3f 82
        LD (IY+$02),A                     ; 193D fd 77 02
        LD A,(IX+$05)                     ; 1940 dd 7e 05
        CP $03                            ; 1943 fe 03
        JP nz,L194E                       ; 1945 c2 4e 19
        LD A,(diver_colour)               ; 1948 3a 40 82
        LD (IY+$02),A                     ; 194B fd 77 02
L194E:
        LD A,(IX+$03)                     ; 194E dd 7e 03
        LD (IY+$03),A                     ; 1951 fd 77 03
        LD A,(alien_type)                 ; 1954 3a 3a 82
        CP $04                            ; 1957 fe 04
        RET nz                            ; 1959 c0
        LD A,(IX+$13)                     ; 195A dd 7e 13
        OR A                              ; 195D b7
        RET z                             ; 195E c8
        CPL                               ; 195F 2f
        PUSH IX                           ; 1960 dd e5
        LD IX,SPRITES                     ; 1962 dd 21 40 98
        RLCA                              ; 1966 07
        RLCA                              ; 1967 07
        AND $FC                           ; 1968 e6 fc
        LD E,A                            ; 196A 5f
        LD D,$00                          ; 196B 16 00
        ADD IX,DE                         ; 196D dd 19
        LD (IX+$02),$01                   ; 196F dd 36 02 01
        LD A,(IY+$02)                     ; 1973 fd 7e 02
        CP $02                            ; 1976 fe 02
        JP nz,L197F                       ; 1978 c2 7f 19
        LD (IX+$02),$03                   ; 197B dd 36 02 03
L197F:
        LD A,(IY+$01)                     ; 197F fd 7e 01
        SUB $08                           ; 1982 d6 08
        LD (IX+$01),A                     ; 1984 dd 77 01
        LD A,(IY+$00)                     ; 1987 fd 7e 00
        LD (IX+$00),A                     ; 198A dd 77 00
        LD A,(IY+$03)                     ; 198D fd 7e 03
        ADD A,$10                         ; 1990 c6 10
        LD (IX+$03),A                     ; 1992 dd 77 03
        POP IY                            ; 1995 fd e1
        PUSH IY                           ; 1997 fd e5
        LD A,(IY+$05)                     ; 1999 fd 7e 05
        CP $03                            ; 199C fe 03
        JP z,L19A5                        ; 199E ca a5 19
        LD (IX+$01),$09                   ; 19A1 dd 36 01 09
L19A5:
        POP IX                            ; 19A5 dd e1
        RET                               ; 19A7 c9

; Sprite code + flip bits for each heading / animation step
heading_sprites:
        DB $00,$C1,$C2,$C3,$C4,$C5,$C6,$C7; 19A8
        DB $87,$86,$85,$84,$83,$82,$81,$01; 19B0
        DB $02,$03,$04,$05,$06,$07,$47,$46; 19B8
        DB $45,$44,$43,$42,$41,$08,$09,$0A; 19C0
        DB $0B,$0C,$0D,$0E,$0F            ; 19C8

; The heading index is one-based. For heading 1 the first two bytes are
; $00,$FD. Negating $FD gives screen motion (0,+3).
heading_to_velocity:
        NOP                               ; 19CD 00
        LD IY,velocity_table              ; 19CE fd 21 e8 19
        DEC A                             ; 19D2 3d
        ADD A,A                           ; 19D3 87
        LD E,A                            ; 19D4 5f
        LD D,$00                          ; 19D5 16 00
        ADD IY,DE                         ; 19D7 fd 19
        LD A,(IY+$01)                     ; 19D9 fd 7e 01
        CPL                               ; 19DC 2f
        INC A                             ; 19DD 3c
        LD (IX+$0A),A                     ; 19DE dd 77 0a
        LD A,(IY+$00)                     ; 19E1 fd 7e 00
        LD (IX+$0B),A                     ; 19E4 dd 77 0b
        RET                               ; 19E7 c9

; 28 headings x (dx, -dy). The second byte is negated by CPL and INC at $19DC.
velocity_table:
        DB $00,$FD                        ; 19E8
        DB $FF,$FC                        ; 19EA
        DB $FD,$FB                        ; 19EC
        DB $FC,$FC                        ; 19EE
        DB $FB,$FD                        ; 19F0
        DB $FC,$FF                        ; 19F2
        DB $FD,$00                        ; 19F4
        DB $FD,$00                        ; 19F6
        DB $FC,$01                        ; 19F8
        DB $FB,$03                        ; 19FA
        DB $FC,$04                        ; 19FC
        DB $FD,$05                        ; 19FE
        DB $FF,$04                        ; 1A00
        DB $00,$03                        ; 1A02
        DB $00,$03                        ; 1A04
        DB $01,$04                        ; 1A06
        DB $03,$05                        ; 1A08
        DB $04,$04                        ; 1A0A
        DB $05,$03                        ; 1A0C
        DB $04,$01                        ; 1A0E
        DB $03,$00                        ; 1A10
        DB $03,$00                        ; 1A12
        DB $04,$FF                        ; 1A14
        DB $05,$FD                        ; 1A16
        DB $04,$FC                        ; 1A18
        DB $03,$FB                        ; 1A1A
        DB $01,$FC                        ; 1A1C
        DB $00,$FD                        ; 1A1E

; Advance an alien along its path
; Follow the initial step separately. Later calls first exhaust the delay,
; then the heading persistence. Only then does duration count down.
; PORT Alien.step and Alien.bend preserve these byte counters separately.
step_path:
        NOP                               ; 1A20 00
        LD A,(IX+$07)                     ; 1A21 dd 7e 07
        OR A                              ; 1A24 b7
        JP nz,L1A35                       ; 1A25 c2 35 1a
        LD A,(IX+$08)                     ; 1A28 dd 7e 08
        LD (IX+$09),A                     ; 1A2B dd 77 09
        LD (IX+$07),$01                   ; 1A2E dd 36 07 01
        JP L1B38                          ; 1A32 c3 38 1b
L1A35:
        LD A,(IX+$09)                     ; 1A35 dd 7e 09
        DEC A                             ; 1A38 3d
        LD (IX+$09),A                     ; 1A39 dd 77 09
        RET nz                            ; 1A3C c0
        LD A,(IX+$08)                     ; 1A3D dd 7e 08
        LD (IX+$09),A                     ; 1A40 dd 77 09
        LD A,(IX+$12)                     ; 1A43 dd 7e 12
        DEC A                             ; 1A46 3d
        LD (IX+$12),A                     ; 1A47 dd 77 12
        JP nz,L1B64                       ; 1A4A c2 64 1b
        DEC (IX+$0E)                      ; 1A4D dd 35 0e
        JP nz,L1A71                       ; 1A50 c2 71 1a
        LD (IX+$07),$00                   ; 1A53 dd 36 07 00
        LD A,(IX+$05)                     ; 1A57 dd 7e 05
        CP $00                            ; 1A5A fe 00
        JP z,L1A6C                        ; 1A5C ca 6c 1a
        CP $01                            ; 1A5F fe 01
        JP z,L1A6C                        ; 1A61 ca 6c 1a
        CP $04                            ; 1A64 fe 04
        RET nz                            ; 1A66 c0
        LD (IX+$05),$01                   ; 1A67 dd 36 05 01
        RET                               ; 1A6B c9
L1A6C:
        INC A                             ; 1A6C 3c
        LD (IX+$05),A                     ; 1A6D dd 77 05
        RET                               ; 1A70 c9
L1A71:
        LD A,(IX+$0E)                     ; 1A71 dd 7e 0e
        AND $07                           ; 1A74 e6 07
        CP $02                            ; 1A76 fe 02
        JP nz,L1A8B                       ; 1A78 c2 8b 1a
        LD A,(IX+$02)                     ; 1A7B dd 7e 02
        AND $0F                           ; 1A7E e6 0f
        JP z,L1A8B                        ; 1A80 ca 8b 1a
        CP $05                            ; 1A83 fe 05
        JP nc,L1A8B                       ; 1A85 d2 8b 1a
        DEC (IX+$0E)                      ; 1A88 dd 35 0e
L1A8B:
        LD A,(IX+$0D)                     ; 1A8B dd 7e 0d
        ADD A,(IX+$0F)                    ; 1A8E dd 86 0f
        JP nz,L1A96                       ; 1A91 c2 96 1a
        LD A,$1C                          ; 1A94 3e 1c
L1A96:
        CP $1D                            ; 1A96 fe 1d
        JP nz,L1A9D                       ; 1A98 c2 9d 1a
        LD A,$01                          ; 1A9B 3e 01
L1A9D:
        LD (IX+$0D),A                     ; 1A9D dd 77 0d
        LD A,(IX+$0E)                     ; 1AA0 dd 7e 0e
        AND $03                           ; 1AA3 e6 03
        JP nz,L1B1D                       ; 1AA5 c2 1d 1b
        LD A,(IX+$0E)                     ; 1AA8 dd 7e 0e
        AND $07                           ; 1AAB e6 07
        JP nz,L1B10                       ; 1AAD c2 10 1b
        LD A,(IX+$0E)                     ; 1AB0 dd 7e 0e
        AND $0F                           ; 1AB3 e6 0f
        JP nz,L1AEC                       ; 1AB5 c2 ec 1a
        LD A,(IX+$02)                     ; 1AB8 dd 7e 02
        AND $0F                           ; 1ABB e6 0f
        CP $02                            ; 1ABD fe 02
        JP z,L1ACF                        ; 1ABF ca cf 1a
        CP $03                            ; 1AC2 fe 03
        JP z,L1AD8                        ; 1AC4 ca d8 1a
        CP $04                            ; 1AC7 fe 04
        JP z,L1AE1                        ; 1AC9 ca e1 1a
        JP L1AEC                          ; 1ACC c3 ec 1a
L1ACF:
        INC (IX+$10)                      ; 1ACF dd 34 10
        INC (IX+$11)                      ; 1AD2 dd 34 11
        JP L1AEC                          ; 1AD5 c3 ec 1a
L1AD8:
        DEC (IX+$10)                      ; 1AD8 dd 35 10
        DEC (IX+$11)                      ; 1ADB dd 35 11
        JP L1AEC                          ; 1ADE c3 ec 1a
L1AE1:
        LD A,(IX+$0F)                     ; 1AE1 dd 7e 0f
        CPL                               ; 1AE4 2f
        INC A                             ; 1AE5 3c
        LD (IX+$0F),A                     ; 1AE6 dd 77 0f
        JP L1AEC                          ; 1AE9 c3 ec 1a
L1AEC:
        LD A,(IX+$02)                     ; 1AEC dd 7e 02
        AND $0F                           ; 1AEF e6 0f
        CP $06                            ; 1AF1 fe 06
        JP z,L1AFE                        ; 1AF3 ca fe 1a
        CP $07                            ; 1AF6 fe 07
        JP z,L1B07                        ; 1AF8 ca 07 1b
        JP L1B10                          ; 1AFB c3 10 1b
L1AFE:
        INC (IX+$10)                      ; 1AFE dd 34 10
        INC (IX+$11)                      ; 1B01 dd 34 11
        JP L1B10                          ; 1B04 c3 10 1b
L1B07:
        DEC (IX+$10)                      ; 1B07 dd 35 10
        DEC (IX+$11)                      ; 1B0A dd 35 11
        JP L1B10                          ; 1B0D c3 10 1b
L1B10:
        LD A,(IX+$02)                     ; 1B10 dd 7e 02
        AND $F0                           ; 1B13 e6 f0
        CP $20                            ; 1B15 fe 20
        JP nz,L1B1D                       ; 1B17 c2 1d 1b
        DEC (IX+$01)                      ; 1B1A dd 35 01
L1B1D:
        LD A,(IX+$02)                     ; 1B1D dd 7e 02
        AND $F0                           ; 1B20 e6 f0
        CP $10                            ; 1B22 fe 10
        JP z,L1B35                        ; 1B24 ca 35 1b
        CP $20                            ; 1B27 fe 20
        JP z,L1B38                        ; 1B29 ca 38 1b
        LD A,(IX+$0D)                     ; 1B2C dd 7e 0d
        LD (IX+$01),A                     ; 1B2F dd 77 01
        JP L1B38                          ; 1B32 c3 38 1b
L1B35:
        DEC (IX+$01)                      ; 1B35 dd 35 01
L1B38:
        LD A,(IX+$0D)                     ; 1B38 dd 7e 0d
        CALL heading_to_velocity          ; 1B3B cd cd 19
        LD A,(IX+$0D)                     ; 1B3E dd 7e 0d
        SUB $04                           ; 1B41 d6 04
        JP c,L1B55                        ; 1B43 da 55 1b
        SUB $07                           ; 1B46 d6 07
        JP c,L1B5E                        ; 1B48 da 5e 1b
        SUB $07                           ; 1B4B d6 07
        JP c,L1B55                        ; 1B4D da 55 1b
        SUB $07                           ; 1B50 d6 07
        JP c,L1B5E                        ; 1B52 da 5e 1b
L1B55:
        LD A,(IX+$10)                     ; 1B55 dd 7e 10
        LD (IX+$12),A                     ; 1B58 dd 77 12
        JP L1B64                          ; 1B5B c3 64 1b
L1B5E:
        LD A,(IX+$11)                     ; 1B5E dd 7e 11
        LD (IX+$12),A                     ; 1B61 dd 77 12
L1B64:
        LD A,(IX+$03)                     ; 1B64 dd 7e 03
        ADD A,(IX+$0A)                    ; 1B67 dd 86 0a
        LD (IX+$03),A                     ; 1B6A dd 77 03
        LD A,(IX+$04)                     ; 1B6D dd 7e 04
        ADD A,(IX+$0B)                    ; 1B70 dd 86 0b
        LD (IX+$04),A                     ; 1B73 dd 77 04
        RET                               ; 1B76 c9
        DS 137                            ; 1B77 unused

; 96 flight paths x 8 bytes, see load_path
; Record n occupies $1C00 + 8*n through $1C07 + 8*n.
; Rows 2 and 3 differ at offset +3 only. $01 turns towards heading 2,
; $FF wraps heading 1 around to 28. See the flight plot in the guide.
path_table:
        DB $01,$0F,$09,$01,$03,$03,$00,$00; 1C00  path 00
        DB $01,$0F,$09,$FF,$03,$03,$00,$00; 1C08  path 01
        DB $01,$01,$1E,$01,$01,$02,$00,$00; 1C10  path 02
        DB $01,$01,$1E,$FF,$01,$02,$00,$00; 1C18  path 03
        DB $02,$08,$09,$01,$01,$01,$10,$00; 1C20  path 04
        DB $02,$16,$09,$FF,$01,$01,$10,$00; 1C28  path 05
        DB $01,$08,$09,$01,$02,$02,$10,$00; 1C30  path 06
        DB $01,$16,$09,$FF,$02,$02,$10,$00; 1C38  path 07
        DB $04,$08,$09,$01,$01,$01,$10,$00; 1C40  path 08
        DB $04,$16,$09,$FF,$01,$01,$10,$00; 1C48  path 09
        DB $02,$08,$09,$01,$02,$02,$10,$00; 1C50  path 10
        DB $02,$16,$09,$FF,$02,$02,$10,$00; 1C58  path 11
        DB $01,$08,$09,$01,$03,$03,$10,$00; 1C60  path 12
        DB $01,$16,$09,$FF,$03,$03,$10,$00; 1C68  path 13
        DB $01,$08,$09,$01,$04,$04,$10,$00; 1C70  path 14
        DB $01,$16,$09,$FF,$04,$04,$10,$00; 1C78  path 15
        DB $04,$08,$09,$01,$01,$01,$10,$00; 1C80  path 16
        DB $04,$16,$09,$FF,$01,$01,$10,$00; 1C88  path 17
        DB $02,$08,$09,$01,$02,$02,$10,$00; 1C90  path 18
        DB $02,$16,$09,$FF,$02,$02,$10,$00; 1C98  path 19
        DB $02,$08,$09,$01,$01,$03,$10,$00; 1CA0  path 20
        DB $02,$16,$09,$FF,$01,$03,$10,$00; 1CA8  path 21
        DB $02,$08,$09,$01,$02,$04,$10,$00; 1CB0  path 22
        DB $02,$16,$09,$FF,$02,$04,$10,$00; 1CB8  path 23
        DB $01,$0F,$1F,$01,$01,$01,$22,$00; 1CC0  path 24
        DB $01,$0F,$1F,$FF,$01,$01,$22,$00; 1CC8  path 25
        DB $01,$01,$2F,$01,$01,$01,$22,$00; 1CD0  path 26
        DB $01,$01,$2F,$FF,$01,$01,$22,$00; 1CD8  path 27
        DB $01,$16,$3F,$01,$04,$04,$03,$00; 1CE0  path 28
        DB $01,$08,$3F,$FF,$04,$04,$03,$00; 1CE8  path 29
        DB $01,$16,$3F,$01,$04,$04,$03,$00; 1CF0  path 30
        DB $01,$08,$3F,$FF,$04,$04,$03,$00; 1CF8  path 31
        DB $01,$16,$1F,$01,$04,$04,$07,$00; 1D00  path 32
        DB $01,$08,$1F,$FF,$04,$04,$07,$00; 1D08  path 33
        DB $01,$16,$1F,$01,$04,$04,$07,$00; 1D10  path 34
        DB $01,$08,$1F,$FF,$04,$04,$07,$00; 1D18  path 35
        DB $01,$16,$7F,$01,$01,$01,$04,$00; 1D20  path 36
        DB $01,$08,$7F,$FF,$01,$01,$04,$00; 1D28  path 37
        DB $01,$16,$7F,$01,$01,$01,$04,$00; 1D30  path 38
        DB $01,$08,$7F,$FF,$01,$01,$04,$00; 1D38  path 39
        DB $01,$16,$7F,$01,$02,$01,$04,$00; 1D40  path 40
        DB $01,$08,$7F,$FF,$02,$01,$04,$00; 1D48  path 41
        DB $01,$16,$7F,$01,$02,$01,$04,$00; 1D50  path 42
        DB $01,$08,$7F,$FF,$02,$01,$04,$00; 1D58  path 43
        DB $01,$16,$7F,$01,$03,$01,$04,$00; 1D60  path 44
        DB $01,$08,$7F,$FF,$03,$01,$04,$00; 1D68  path 45
        DB $01,$16,$7F,$01,$03,$01,$04,$00; 1D70  path 46
        DB $01,$08,$7F,$FF,$03,$01,$04,$00; 1D78  path 47
        DB $01,$08,$1D,$01,$02,$02,$00,$00; 1D80  path 48
        DB $01,$08,$1D,$FF,$02,$02,$00,$00; 1D88  path 49
        DB $01,$16,$1D,$01,$02,$02,$00,$00; 1D90  path 50
        DB $01,$08,$1D,$FF,$02,$02,$00,$00; 1D98  path 51
        DB $01,$16,$1D,$01,$03,$02,$00,$00; 1DA0  path 52
        DB $01,$08,$1D,$FF,$03,$02,$00,$00; 1DA8  path 53
        DB $01,$16,$1D,$01,$03,$02,$00,$00; 1DB0  path 54
        DB $01,$08,$1D,$FF,$03,$02,$00,$00; 1DB8  path 55
        DB $01,$16,$1D,$01,$04,$03,$00,$00; 1DC0  path 56
        DB $01,$08,$1D,$FF,$04,$03,$00,$00; 1DC8  path 57
        DB $01,$16,$1D,$01,$04,$03,$00,$00; 1DD0  path 58
        DB $01,$08,$1D,$FF,$04,$03,$00,$00; 1DD8  path 59
        DB $01,$16,$1D,$01,$05,$03,$00,$00; 1DE0  path 60
        DB $01,$08,$1D,$FF,$05,$03,$00,$00; 1DE8  path 61
        DB $01,$16,$1D,$01,$05,$03,$00,$00; 1DF0  path 62
        DB $01,$08,$1D,$FF,$05,$03,$00,$00; 1DF8  path 63
        DB $01,$16,$0F,$01,$01,$01,$06,$00; 1E00  path 64
        DB $01,$08,$0F,$FF,$01,$01,$06,$00; 1E08  path 65
        DB $01,$16,$0F,$01,$02,$01,$06,$00; 1E10  path 66
        DB $01,$08,$0F,$FF,$02,$01,$06,$00; 1E18  path 67
        DB $01,$16,$0F,$01,$02,$02,$07,$00; 1E20  path 68
        DB $01,$08,$0F,$FF,$02,$02,$07,$00; 1E28  path 69
        DB $01,$16,$0F,$01,$04,$02,$07,$00; 1E30  path 70
        DB $01,$08,$0F,$FF,$04,$02,$07,$00; 1E38  path 71
        DB $01,$16,$0F,$01,$01,$02,$06,$00; 1E40  path 72
        DB $01,$08,$0F,$FF,$01,$02,$06,$00; 1E48  path 73
        DB $01,$16,$0F,$01,$01,$03,$06,$00; 1E50  path 74
        DB $01,$08,$0F,$FF,$01,$03,$06,$00; 1E58  path 75
        DB $01,$16,$0F,$01,$02,$04,$07,$00; 1E60  path 76
        DB $01,$08,$0F,$FF,$02,$04,$07,$00; 1E68  path 77
        DB $01,$16,$0F,$01,$02,$06,$07,$00; 1E70  path 78
        DB $01,$08,$0F,$FF,$02,$06,$07,$00; 1E78  path 79
        DB $01,$0F,$09,$01,$01,$01,$00,$00; 1E80  path 80
        DB $01,$0F,$09,$01,$01,$01,$00,$00; 1E88  path 81
        DB $02,$04,$08,$01,$02,$02,$60,$00; 1E90  path 82
        DB $02,$1A,$08,$FF,$02,$02,$60,$00; 1E98  path 83
        DB $01,$19,$11,$01,$03,$03,$00,$00; 1EA0  path 84
        DB $01,$0F,$07,$01,$01,$01,$00,$00; 1EA8  path 85
        DB $01,$08,$15,$FF,$03,$03,$00,$00; 1EB0  path 86
        DB $01,$01,$07,$FF,$01,$01,$00,$00; 1EB8  path 87
        DB $01,$16,$1F,$01,$02,$03,$54,$00; 1EC0  path 88
        DB $01,$16,$1F,$01,$01,$03,$54,$00; 1EC8  path 89
        DB $01,$16,$1F,$01,$01,$01,$54,$00; 1ED0  path 90
        DB $01,$16,$1F,$01,$02,$03,$54,$00; 1ED8  path 91
        DB $01,$16,$1F,$01,$02,$04,$54,$00; 1EE0  path 92
        DB $01,$16,$1F,$01,$01,$04,$54,$00; 1EE8  path 93
        DB $01,$16,$1F,$01,$02,$02,$54,$00; 1EF0  path 94
        DB $01,$16,$1F,$01,$01,$02,$54,$00; 1EF8  path 95

; Patch: only peel off to attack once the wave has been running a while
patch_wander:
        LD A,(stage_time_hi)              ; 1F00 3a 26 82
        CP $05                            ; 1F03 fe 05
        JP nc,L1425                       ; 1F05 d2 25 14
        LD A,(aliens_left)                ; 1F08 3a 3c 82
        JP L1422                          ; 1F0B c3 22 14
        DS 242                            ; 1F0E unused

; TASK 3 (every 2nd frame).
; Order at $2009 matters. Shots, direct contact, then disabled beam test.
; Stage kind 3 reaches docking_test independently of the combat checks.
task_collisions:
        NOP                               ; 2000 00
        LD A,(stage_kind)                 ; 2001 3a 3b 82
        CP $04                            ; 2004 fe 04
        JP c,L2012                        ; 2006 da 12 20
        CALL shots_vs_aliens              ; 2009 cd dd 23
        CALL ship_vs_aliens               ; 200C cd 20 20
        CALL ship_vs_beam                 ; 200F cd 6b 21
L2012:
        LD A,(stage_kind)                 ; 2012 3a 3b 82
        CP $03                            ; 2015 fe 03
        JP nz,L201D                       ; 2017 c2 1d 20
        CALL docking_test                 ; 201A cd 50 22
L201D:
        CALL sys_exit                     ; 201D cd 10 03

; Box test for each ship section
ship_vs_aliens:
        NOP                               ; 2020 00
        LD DE,$0014                       ; 2021 11 14 00
        LD BC,$0404                       ; 2024 01 04 04
        LD IX,ship1                       ; 2027 dd 21 40 81
        LD A,(IX+$00)                     ; 202B dd 7e 00
        CP $01                            ; 202E fe 01
        JP nz,L207B                       ; 2030 c2 7b 20
        LD IY,aliens                      ; 2033 fd 21 82 81
        LD H,$08                          ; 2037 26 08
        LD L,$01                          ; 2039 2e 01
L203B:
        LD A,(IY+$00)                     ; 203B fd 7e 00
        OR A                              ; 203E b7
        JP z,L2075                        ; 203F ca 75 20
        LD A,(IX+$04)                     ; 2042 dd 7e 04
        SUB $0E                           ; 2045 d6 0e
        ADD A,B                           ; 2047 80
        CP (IY+$04)                       ; 2048 fd be 04
        JP nc,L2075                       ; 204B d2 75 20
        LD A,(IX+$04)                     ; 204E dd 7e 04
        ADD A,$0F                         ; 2051 c6 0f
        SUB B                             ; 2053 90
        CP (IY+$04)                       ; 2054 fd be 04
        JP c,L2075                        ; 2057 da 75 20
        LD A,(IX+$03)                     ; 205A dd 7e 03
        SUB $08                           ; 205D d6 08
        ADD A,C                           ; 205F 81
        CP (IY+$03)                       ; 2060 fd be 03
        JP nc,L2075                       ; 2063 d2 75 20
        LD A,(IX+$03)                     ; 2066 dd 7e 03
        ADD A,$10                         ; 2069 c6 10
        SUB C                             ; 206B 91
        CP (IY+$03)                       ; 206C fd be 03
        JP c,L2075                        ; 206F da 75 20
        JP ship_destroyed                 ; 2072 c3 24 21
L2075:
        ADD IY,DE                         ; 2075 fd 19
        DEC H                             ; 2077 25
        JP nz,L203B                       ; 2078 c2 3b 20
L207B:
        LD IX,ship2                       ; 207B dd 21 45 81
        LD A,(IX+$00)                     ; 207F dd 7e 00
        CP $01                            ; 2082 fe 01
        JP nz,L20CF                       ; 2084 c2 cf 20
        LD IY,aliens                      ; 2087 fd 21 82 81
        LD H,$08                          ; 208B 26 08
        LD L,$02                          ; 208D 2e 02
L208F:
        LD A,(IY+$00)                     ; 208F fd 7e 00
        OR A                              ; 2092 b7
        JP z,L20C9                        ; 2093 ca c9 20
        LD A,(IX+$04)                     ; 2096 dd 7e 04
        SUB $0A                           ; 2099 d6 0a
        ADD A,B                           ; 209B 80
        CP (IY+$04)                       ; 209C fd be 04
        JP nc,L20C9                       ; 209F d2 c9 20
        LD A,(IX+$04)                     ; 20A2 dd 7e 04
        ADD A,$1B                         ; 20A5 c6 1b
        SUB B                             ; 20A7 90
        CP (IY+$04)                       ; 20A8 fd be 04
        JP c,L20C9                        ; 20AB da c9 20
        LD A,(IX+$03)                     ; 20AE dd 7e 03
        SUB $08                           ; 20B1 d6 08
        ADD A,C                           ; 20B3 81
        CP (IY+$03)                       ; 20B4 fd be 03
        JP nc,L20C9                       ; 20B7 d2 c9 20
        LD A,(IX+$03)                     ; 20BA dd 7e 03
        ADD A,$10                         ; 20BD c6 10
        SUB C                             ; 20BF 91
        CP (IY+$03)                       ; 20C0 fd be 03
        JP c,L20C9                        ; 20C3 da c9 20
        JP ship_destroyed                 ; 20C6 c3 24 21
L20C9:
        ADD IY,DE                         ; 20C9 fd 19
        DEC H                             ; 20CB 25
        JP nz,L208F                       ; 20CC c2 8f 20
L20CF:
        LD IX,ship3                       ; 20CF dd 21 4a 81
        LD A,(IX+$00)                     ; 20D3 dd 7e 00
        CP $01                            ; 20D6 fe 01
        JP nz,L2123                       ; 20D8 c2 23 21
        LD IY,aliens                      ; 20DB fd 21 82 81
        LD H,$08                          ; 20DF 26 08
        LD L,$03                          ; 20E1 2e 03
L20E3:
        LD A,(IY+$00)                     ; 20E3 fd 7e 00
        OR A                              ; 20E6 b7
        JP z,L211D                        ; 20E7 ca 1d 21
        LD A,(IX+$04)                     ; 20EA dd 7e 04
        SUB $0F                           ; 20ED d6 0f
        ADD A,B                           ; 20EF 80
        CP (IY+$04)                       ; 20F0 fd be 04
        JP nc,L211D                       ; 20F3 d2 1d 21
        LD A,(IX+$04)                     ; 20F6 dd 7e 04
        ADD A,$20                         ; 20F9 c6 20
        SUB B                             ; 20FB 90
        CP (IY+$04)                       ; 20FC fd be 04
        JP c,L211D                        ; 20FF da 1d 21
        LD A,(IX+$03)                     ; 2102 dd 7e 03
        SUB $10                           ; 2105 d6 10
        ADD A,C                           ; 2107 81
        CP (IY+$03)                       ; 2108 fd be 03
        JP nc,L211D                       ; 210B d2 1d 21
        LD A,(IX+$03)                     ; 210E dd 7e 03
        ADD A,$10                         ; 2111 c6 10
        SUB C                             ; 2113 91
        CP (IY+$03)                       ; 2114 fd be 03
        JP c,L211D                        ; 2117 da 1d 21
        JP ship_destroyed                 ; 211A c3 24 21
L211D:
        ADD IY,DE                         ; 211D fd 19
        DEC H                             ; 211F 25
        JP nz,L20E3                       ; 2120 c2 e3 20
L2123:
        RET                               ; 2123 c9

ship_destroyed:
        LD A,$01                          ; 2124 3e 01
        LD (exclusive),A                  ; 2126 32 04 80
        LD (IY+$02),$00                   ; 2129 fd 36 02 00
        LD A,L                            ; 212D 7d
        CALL explode_ship                 ; 212E cd 0a 27
        LD A,(ship1)                      ; 2131 3a 40 81
        CP $01                            ; 2134 fe 01
        JP nz,L213E                       ; 2136 c2 3e 21
        LD A,$03                          ; 2139 3e 03
        LD (ship1),A                      ; 213B 32 40 81
L213E:
        LD A,(ship2)                      ; 213E 3a 45 81
        CP $01                            ; 2141 fe 01
        JP nz,L214B                       ; 2143 c2 4b 21
        LD A,$03                          ; 2146 3e 03
        LD (ship2),A                      ; 2148 32 45 81
L214B:
        LD A,(ship3)                      ; 214B 3a 4a 81
        CP $01                            ; 214E fe 01
        JP nz,L2158                       ; 2150 c2 58 21
        LD A,$03                          ; 2153 3e 03
        LD (ship3),A                      ; 2155 32 4a 81
L2158:
        NOP                               ; 2158 00
        XOR A                             ; 2159 af
        LD (ship_dx),A                    ; 215A 32 28 82
        LD (ship_dy),A                    ; 215D 32 29 82
        LD A,(aliens_left)                ; 2160 3a 3c 82
        LD (retreat),A                    ; 2163 32 4e 82
        XOR A                             ; 2166 af
        LD (exclusive),A                  ; 2167 32 04 80
        RET                               ; 216A c9

; *** CUT FEATURE - RET patched over the first instruction ***
; Box test beam against each ship section.
; Second early return. Below it, bounds are lower-exclusive, upper-inclusive.
; Offsets relative to each section's origin, X then Y, decimal
;   I   (2,15]  (4,16]     II  (6,27]  (4,16]     III (1,32] (-4,16]
; Each positive test leads to $2246. The trail behind the tip is harmless.
ship_vs_beam:
        RET                               ; 216B c9
        LD IY,beam                        ; 216C fd 21 73 81
        LD BC,$0000                       ; 2170 01 00 00
        LD IX,ship1                       ; 2173 dd 21 40 81
        LD A,(IX+$00)                     ; 2177 dd 7e 00
        CP $01                            ; 217A fe 01
        JP nz,L21B9                       ; 217C c2 b9 21
        LD A,(IY+$00)                     ; 217F fd 7e 00
        OR A                              ; 2182 b7
        JP z,L21B9                        ; 2183 ca b9 21
        LD A,(IX+$04)                     ; 2186 dd 7e 04
        ADD A,$02                         ; 2189 c6 02
        ADD A,B                           ; 218B 80
        CP (IY+$04)                       ; 218C fd be 04
        JP nc,L21B9                       ; 218F d2 b9 21
        LD A,(IX+$04)                     ; 2192 dd 7e 04
        ADD A,$0F                         ; 2195 c6 0f
        SUB B                             ; 2197 90
        CP (IY+$04)                       ; 2198 fd be 04
        JP c,L21B9                        ; 219B da b9 21
        LD A,(IX+$03)                     ; 219E dd 7e 03
        ADD A,$04                         ; 21A1 c6 04
        ADD A,C                           ; 21A3 81
        CP (IY+$03)                       ; 21A4 fd be 03
        JP nc,L21B9                       ; 21A7 d2 b9 21
        LD A,(IX+$03)                     ; 21AA dd 7e 03
        ADD A,$10                         ; 21AD c6 10
        SUB C                             ; 21AF 91
        CP (IY+$03)                       ; 21B0 fd be 03
        JP c,L21B9                        ; 21B3 da b9 21
        JP ship_hit_by_beam               ; 21B6 c3 46 22
L21B9:
        LD IX,ship2                       ; 21B9 dd 21 45 81
        LD A,(IX+$00)                     ; 21BD dd 7e 00
        CP $01                            ; 21C0 fe 01
        JP nz,L21FF                       ; 21C2 c2 ff 21
        LD A,(IY+$00)                     ; 21C5 fd 7e 00
        OR A                              ; 21C8 b7
        JP z,L21FF                        ; 21C9 ca ff 21
        LD A,(IX+$04)                     ; 21CC dd 7e 04
        ADD A,$06                         ; 21CF c6 06
        ADD A,B                           ; 21D1 80
        CP (IY+$04)                       ; 21D2 fd be 04
        JP nc,L21FF                       ; 21D5 d2 ff 21
        LD A,(IX+$04)                     ; 21D8 dd 7e 04
        ADD A,$1B                         ; 21DB c6 1b
        SUB B                             ; 21DD 90
        CP (IY+$04)                       ; 21DE fd be 04
        JP c,L21FF                        ; 21E1 da ff 21
        LD A,(IX+$03)                     ; 21E4 dd 7e 03
        ADD A,$04                         ; 21E7 c6 04
        ADD A,C                           ; 21E9 81
        CP (IY+$03)                       ; 21EA fd be 03
        JP nc,L21FF                       ; 21ED d2 ff 21
        LD A,(IX+$03)                     ; 21F0 dd 7e 03
        ADD A,$10                         ; 21F3 c6 10
        SUB C                             ; 21F5 91
        CP (IY+$03)                       ; 21F6 fd be 03
        JP c,L21FF                        ; 21F9 da ff 21
        JP ship_hit_by_beam               ; 21FC c3 46 22
L21FF:
        LD IX,ship3                       ; 21FF dd 21 4a 81
        LD A,(IX+$00)                     ; 2203 dd 7e 00
        CP $01                            ; 2206 fe 01
        JP nz,L2245                       ; 2208 c2 45 22
        LD A,(IY+$00)                     ; 220B fd 7e 00
        OR A                              ; 220E b7
        JP z,L2245                        ; 220F ca 45 22
        LD A,(IX+$04)                     ; 2212 dd 7e 04
        ADD A,$01                         ; 2215 c6 01
        ADD A,B                           ; 2217 80
        CP (IY+$04)                       ; 2218 fd be 04
        JP nc,L2245                       ; 221B d2 45 22
        LD A,(IX+$04)                     ; 221E dd 7e 04
        ADD A,$20                         ; 2221 c6 20
        SUB B                             ; 2223 90
        CP (IY+$04)                       ; 2224 fd be 04
        JP c,L2245                        ; 2227 da 45 22
        LD A,(IX+$03)                     ; 222A dd 7e 03
        SUB $04                           ; 222D d6 04
        ADD A,C                           ; 222F 81
        CP (IY+$03)                       ; 2230 fd be 03
        JP nc,L2245                       ; 2233 d2 45 22
        LD A,(IX+$03)                     ; 2236 dd 7e 03
        ADD A,$10                         ; 2239 c6 10
        SUB C                             ; 223B 91
        CP (IY+$03)                       ; 223C fd be 03
        JP c,L2245                        ; 223F da 45 22
        JP ship_hit_by_beam               ; 2242 c3 46 22
L2245:
        RET                               ; 2245 c9

; slowed = 255: read_steering then uses 1 pixel per frame instead of 2.
; A second contact reloads $FF. The countdown is in run_stage at $382B.
; Only steering reads the reduced step at $3058 and $306B. No life is
; subtracted here. PORT The optional mode is confined to player games.
ship_hit_by_beam:
        XOR A                             ; 2246 af
        LD (ship_as_tiles),A              ; 2247 32 4d 82
        LD A,$FF                          ; 224A 3e ff
        LD (slowed),A                     ; 224C 32 2d 82
        RET                               ; 224F c9

; Dispatch by the rear flying section and the waiting target.
; I -> II at $2289, II -> III at $22EF, I -> III at $237C.
; Check crash before join. PORT Dock.contact uses rear minus target.
; For I -> II with dx=8, dy=-4 joins whereas dy=-3 crashes.
docking_test:
        LD A,(ship3)                      ; 2250 3a 4a 81
        CP $01                            ; 2253 fe 01
        JP z,L23DC                        ; 2255 ca dc 23
        LD A,(ship2)                      ; 2258 3a 45 81
        CP $01                            ; 225B fe 01
        JP z,L226B                        ; 225D ca 6b 22
        LD A,(ship1)                      ; 2260 3a 40 81
        CP $01                            ; 2263 fe 01
        JP z,L2276                        ; 2265 ca 76 22
        JP L23DC                          ; 2268 c3 dc 23
L226B:
        LD A,(ship3)                      ; 226B 3a 4a 81
        CP $02                            ; 226E fe 02
        JP z,L22EF                        ; 2270 ca ef 22
        JP L23DC                          ; 2273 c3 dc 23
L2276:
        LD A,(ship2)                      ; 2276 3a 45 81
        CP $02                            ; 2279 fe 02
        JP z,L2289                        ; 227B ca 89 22
        LD A,(ship3)                      ; 227E 3a 4a 81
        CP $02                            ; 2281 fe 02
        JP z,L237C                        ; 2283 ca 7c 23
        JP L23DC                          ; 2286 c3 dc 23
L2289:
        LD B,$06                          ; 2289 06 06
        LD C,$1B                          ; 228B 0e 1b
        LD D,$02                          ; 228D 16 02
        LD E,$0F                          ; 228F 1e 0f
        LD H,$0A                          ; 2291 26 0a
        LD L,$0A                          ; 2293 2e 0a
        LD IX,ship2                       ; 2295 dd 21 45 81
        LD IY,ship1                       ; 2299 fd 21 40 81
        CALL docked_crash                 ; 229D cd 40 25
        OR A                              ; 22A0 b7
        JP nz,L22BA                       ; 22A1 c2 ba 22
        LD B,$0D                          ; 22A4 06 0d
        LD C,$13                          ; 22A6 0e 13
        LD D,$05                          ; 22A8 16 05
        LD E,$0B                          ; 22AA 1e 0b
        LD H,$08                          ; 22AC 26 08
        LD L,$10                          ; 22AE 2e 10
        CALL docked_ok                    ; 22B0 cd fc 24
        OR A                              ; 22B3 b7
        JP nz,L22D2                       ; 22B4 c2 d2 22
        JP L23DC                          ; 22B7 c3 dc 23
L22BA:
        XOR A                             ; 22BA af
        LD (ship1),A                      ; 22BB 32 40 81
        LD A,(ships_left)                 ; 22BE 3a 97 80
        DEC A                             ; 22C1 3d
        LD (ships_left),A                 ; 22C2 32 97 80
        LD A,$01                          ; 22C5 3e 01
        CALL docking_failed               ; 22C7 cd 84 25
        LD A,$01                          ; 22CA 3e 01
        LD (ship2),A                      ; 22CC 32 45 81
        JP L23DC                          ; 22CF c3 dc 23
L22D2:
        LD A,$01                          ; 22D2 3e 01
        LD (ship2),A                      ; 22D4 32 45 81
        LD A,(ship2_y)                    ; 22D7 3a 48 81
        SUB $08                           ; 22DA d6 08
        LD (ship1_y),A                    ; 22DC 32 43 81
        LD A,(ship2_x)                    ; 22DF 3a 49 81
        ADD A,$08                         ; 22E2 c6 08
        LD (ship1_x),A                    ; 22E4 32 44 81
        LD A,$01                          ; 22E7 3e 01
        CALL docking_success              ; 22E9 cd e5 25
        JP L23DC                          ; 22EC c3 dc 23
L22EF:
        LD B,$01                          ; 22EF 06 01
        LD C,$20                          ; 22F1 0e 20
        LD D,$06                          ; 22F3 16 06
        LD E,$1B                          ; 22F5 1e 1b
        LD H,$02                          ; 22F7 26 02
        LD L,$0A                          ; 22F9 2e 0a
        LD IX,ship3                       ; 22FB dd 21 4a 81
        LD IY,ship2                       ; 22FF fd 21 45 81
        CALL docked_crash                 ; 2303 cd 40 25
        OR A                              ; 2306 b7
        JP nz,L2320                       ; 2307 c2 20 23
        LD B,$0D                          ; 230A 06 0d
        LD C,$13                          ; 230C 0e 13
        LD D,$0D                          ; 230E 16 0d
        LD E,$13                          ; 2310 1e 13
        LD H,$00                          ; 2312 26 00
        LD L,$10                          ; 2314 2e 10
        CALL docked_ok                    ; 2316 cd fc 24
        OR A                              ; 2319 b7
        JP nz,L234A                       ; 231A c2 4a 23
        JP L23DC                          ; 231D c3 dc 23
L2320:
        LD A,(ship1)                      ; 2320 3a 40 81
        CP $01                            ; 2323 fe 01
        JP nz,L232F                       ; 2325 c2 2f 23
        LD A,(ships_left)                 ; 2328 3a 97 80
        DEC A                             ; 232B 3d
        LD (ships_left),A                 ; 232C 32 97 80
L232F:
        XOR A                             ; 232F af
        LD (ship1),A                      ; 2330 32 40 81
        LD (ship2),A                      ; 2333 32 45 81
        LD A,(ships_left)                 ; 2336 3a 97 80
        DEC A                             ; 2339 3d
        LD (ships_left),A                 ; 233A 32 97 80
        LD A,$02                          ; 233D 3e 02
        CALL docking_failed               ; 233F cd 84 25
        LD A,$01                          ; 2342 3e 01
        LD (ship3),A                      ; 2344 32 4a 81
        JP L23DC                          ; 2347 c3 dc 23
L234A:
        LD A,$01                          ; 234A 3e 01
        LD (ship3),A                      ; 234C 32 4a 81
        LD A,(ship3_y)                    ; 234F 3a 4d 81
        SUB $10                           ; 2352 d6 10
        LD (ship2_y),A                    ; 2354 32 48 81
        SUB $08                           ; 2357 d6 08
        LD (ship1_y),A                    ; 2359 32 43 81
        LD A,(ship3_x)                    ; 235C 3a 4e 81
        LD (ship2_x),A                    ; 235F 32 49 81
        ADD A,$08                         ; 2362 c6 08
        LD (ship1_x),A                    ; 2364 32 44 81
        LD A,(ship1)                      ; 2367 3a 40 81
        CP $01                            ; 236A fe 01
        JP z,L2374                        ; 236C ca 74 23
        LD A,$02                          ; 236F 3e 02
        JP L2376                          ; 2371 c3 76 23
L2374:
        LD A,$03                          ; 2374 3e 03
L2376:
        CALL docking_success              ; 2376 cd e5 25
        JP L23DC                          ; 2379 c3 dc 23
L237C:
        LD B,$01                          ; 237C 06 01
        LD C,$20                          ; 237E 0e 20
        LD D,$02                          ; 2380 16 02
        LD E,$0F                          ; 2382 1e 0f
        LD H,$02                          ; 2384 26 02
        LD L,$0A                          ; 2386 2e 0a
        LD IX,ship3                       ; 2388 dd 21 4a 81
        LD IY,ship1                       ; 238C fd 21 40 81
        CALL docked_crash                 ; 2390 cd 40 25
        OR A                              ; 2393 b7
        JP nz,L23C7                       ; 2394 c2 c7 23
        LD B,$0D                          ; 2397 06 0d
        LD C,$13                          ; 2399 0e 13
        LD D,$05                          ; 239B 16 05
        LD E,$0B                          ; 239D 1e 0b
        LD H,$00                          ; 239F 26 00
        LD L,$10                          ; 23A1 2e 10
        CALL docked_ok                    ; 23A3 cd fc 24
        OR A                              ; 23A6 b7
        JP z,L23DC                        ; 23A7 ca dc 23
        LD A,$01                          ; 23AA 3e 01
        LD (ship3),A                      ; 23AC 32 4a 81
        LD A,(ship3_y)                    ; 23AF 3a 4d 81
        SUB $10                           ; 23B2 d6 10
        LD (ship1_y),A                    ; 23B4 32 43 81
        LD A,(ship3_x)                    ; 23B7 3a 4e 81
        ADD A,$08                         ; 23BA c6 08
        LD (ship1_x),A                    ; 23BC 32 44 81
        LD A,$02                          ; 23BF 3e 02
        CALL docking_success              ; 23C1 cd e5 25
        JP L23DC                          ; 23C4 c3 dc 23
L23C7:
        XOR A                             ; 23C7 af
        LD (ship1),A                      ; 23C8 32 40 81
        LD A,(ships_left)                 ; 23CB 3a 97 80
        DEC A                             ; 23CE 3d
        LD (ships_left),A                 ; 23CF 32 97 80
        LD A,$01                          ; 23D2 3e 01
        CALL docking_failed               ; 23D4 cd 84 25
        LD A,$01                          ; 23D7 3e 01
        LD (ship3),A                      ; 23D9 32 4a 81
L23DC:
        RET                               ; 23DC c9

shots_vs_aliens:
        NOP                               ; 23DD 00
        LD H,$05                          ; 23DE 26 05
        LD IX,shots                       ; 23E0 dd 21 59 81
L23E4:
        LD L,$08                          ; 23E4 2e 08
        LD IY,aliens                      ; 23E6 fd 21 82 81
        LD DE,$0014                       ; 23EA 11 14 00
        LD A,(IX+$00)                     ; 23ED dd 7e 00
        OR A                              ; 23F0 b7
        JP z,L2444                        ; 23F1 ca 44 24
L23F4:
        LD A,(IY+$00)                     ; 23F4 fd 7e 00
        OR A                              ; 23F7 b7
        JP z,L243E                        ; 23F8 ca 3e 24
        LD A,(alien_type)                 ; 23FB 3a 3a 82
        CP $04                            ; 23FE fe 04
        JP z,L2417                        ; 2400 ca 17 24
        LD A,(IX+$04)                     ; 2403 dd 7e 04
        CP (IY+$04)                       ; 2406 fd be 04
        JP c,L243E                        ; 2409 da 3e 24
        SUB $10                           ; 240C d6 10
        CP (IY+$04)                       ; 240E fd be 04
        JP nc,L243E                       ; 2411 d2 3e 24
        JP L242A                          ; 2414 c3 2a 24
L2417:
        LD A,(IX+$04)                     ; 2417 dd 7e 04
        SUB $04                           ; 241A d6 04
        CP (IY+$04)                       ; 241C fd be 04
        JP c,L243E                        ; 241F da 3e 24
        SUB $08                           ; 2422 d6 08
        CP (IY+$04)                       ; 2424 fd be 04
        JP nc,L243E                       ; 2427 d2 3e 24
L242A:
        LD A,(IX+$03)                     ; 242A dd 7e 03
        CP (IY+$03)                       ; 242D fd be 03
        JP c,L243E                        ; 2430 da 3e 24
        SUB $0C                           ; 2433 d6 0c
        CP (IY+$03)                       ; 2435 fd be 03
        JP nc,L243E                       ; 2438 d2 3e 24
        JP alien_hit                      ; 243B c3 4e 24
L243E:
        ADD IY,DE                         ; 243E fd 19
        DEC L                             ; 2440 2d
        JP nz,L23F4                       ; 2441 c2 f4 23
L2444:
        LD DE,$0005                       ; 2444 11 05 00
        ADD IX,DE                         ; 2447 dd 19
        DEC H                             ; 2449 25
        JP nz,L23E4                       ; 244A c2 e4 23
        RET                               ; 244D c9

; Award points. Type 0 and 1: 50/60. Type 2: 30. Meteor 200. Type 4: 100.
alien_hit:
        LD (IX+$04),$00                   ; 244E dd 36 04 00
        LD A,(IY+$05)                     ; 2452 fd 7e 05
        CP $03                            ; 2455 fe 03
        JP nz,L2461                       ; 2457 c2 61 24
        LD A,(divers)                     ; 245A 3a 3e 82
        DEC A                             ; 245D 3d
        LD (divers),A                     ; 245E 32 3e 82
L2461:
        LD A,(alien_type)                 ; 2461 3a 3a 82
        ADD A,$05                         ; 2464 c6 05
        CALL play_tune                    ; 2466 cd 92 08
        LD A,(alien_type)                 ; 2469 3a 3a 82
        OR A                              ; 246C b7
        JP nz,L247E                       ; 246D c2 7e 24
        LD A,L                            ; 2470 7d
        AND $01                           ; 2471 e6 01
        JP nz,L247E                       ; 2473 c2 7e 24
        LD (IY+$19),$02                   ; 2476 fd 36 19 02
        LD (IY+$1B),$00                   ; 247A fd 36 1b 00
L247E:
        LD A,(alien_type)                 ; 247E 3a 3a 82
        CP $03                            ; 2481 fe 03
        JP z,L24B9                        ; 2483 ca b9 24
        LD A,$08                          ; 2486 3e 08
        SUB L                             ; 2488 95
        CALL explode_alien                ; 2489 cd 3a 28
        LD BC,$0100                       ; 248C 01 00 01
        LD A,(alien_type)                 ; 248F 3a 3a 82
        CP $00                            ; 2492 fe 00
        JP z,L24A7                        ; 2494 ca a7 24
        CP $01                            ; 2497 fe 01
        JP z,L24AD                        ; 2499 ca ad 24
        CP $02                            ; 249C fe 02
        JP z,L24B3                        ; 249E ca b3 24
        LD BC,$0100                       ; 24A1 01 00 01
        JP L24C2                          ; 24A4 c3 c2 24
L24A7:
        LD BC,$0050                       ; 24A7 01 50 00
        JP L24C2                          ; 24AA c3 c2 24
L24AD:
        LD BC,$0060                       ; 24AD 01 60 00
        JP L24C2                          ; 24B0 c3 c2 24
L24B3:
        LD BC,$0030                       ; 24B3 01 30 00
        JP L24C2                          ; 24B6 c3 c2 24
L24B9:
        LD A,$08                          ; 24B9 3e 08
        SUB L                             ; 24BB 95
        CALL explode_meteor               ; 24BC cd bb 28
        LD BC,$0200                       ; 24BF 01 00 02
L24C2:
        CALL add_score                    ; 24C2 cd c9 24
        CALL draw_score                   ; 24C5 cd e8 26
        RET                               ; 24C8 c9

; BC = BCD points. Reaching bonus_at x 10000 sets bonus_earned.
add_score:
        NOP                               ; 24C9 00
        LD A,(game_active)                ; 24CA 3a 35 80
        OR A                              ; 24CD b7
        RET z                             ; 24CE c8
        LD HL,score_lo                    ; 24CF 21 9a 80
        LD A,C                            ; 24D2 79
        ADD A,(HL)                        ; 24D3 86
        DAA                               ; 24D4 27
        LD (HL),A                         ; 24D5 77
        DEC HL                            ; 24D6 2b
        LD A,B                            ; 24D7 78
        ADC A,(HL)                        ; 24D8 8e
        DAA                               ; 24D9 27
        LD (HL),A                         ; 24DA 77
        DEC HL                            ; 24DB 2b
        LD A,$00                          ; 24DC 3e 00
        ADC A,(HL)                        ; 24DE 8e
        DAA                               ; 24DF 27
        LD (HL),A                         ; 24E0 77
        LD B,A                            ; 24E1 47
        LD A,(bonus_at)                   ; 24E2 3a 3d 80
        CP B                              ; 24E5 b8
        RET nz                            ; 24E6 c0
        LD A,(bonus_used)                 ; 24E7 3a 9e 80
        OR A                              ; 24EA b7
        RET nz                            ; 24EB c0
        LD A,(bonus_earned)               ; 24EC 3a 9d 80
        OR A                              ; 24EF b7
        RET nz                            ; 24F0 c0
        LD A,$10                          ; 24F1 3e 10
        CALL play_tune                    ; 24F3 cd 92 08
        LD A,$01                          ; 24F6 3e 01
        LD (bonus_earned),A               ; 24F8 32 9d 80
        RET                               ; 24FB c9

; A=1 if within the tight box
docked_ok:
        NOP                               ; 24FC 00
        LD A,(IX+$00)                     ; 24FD dd 7e 00
        CP $02                            ; 2500 fe 02
        JP nz,L253E                       ; 2502 c2 3e 25
        LD A,(IY+$00)                     ; 2505 fd 7e 00
        CP $01                            ; 2508 fe 01
        JP nz,L253E                       ; 250A c2 3e 25
        LD A,(IX+$04)                     ; 250D dd 7e 04
        ADD A,B                           ; 2510 80
        SUB E                             ; 2511 93
        CP (IY+$04)                       ; 2512 fd be 04
        JP nc,L253E                       ; 2515 d2 3e 25
        LD A,(IX+$04)                     ; 2518 dd 7e 04
        ADD A,C                           ; 251B 81
        SUB D                             ; 251C 92
        CP (IY+$04)                       ; 251D fd be 04
        JP c,L253E                        ; 2520 da 3e 25
        LD A,(IX+$03)                     ; 2523 dd 7e 03
        ADD A,H                           ; 2526 84
        SUB $0F                           ; 2527 d6 0f
        CP (IY+$03)                       ; 2529 fd be 03
        JP nc,L253E                       ; 252C d2 3e 25
        LD A,(IX+$03)                     ; 252F dd 7e 03
        ADD A,$11                         ; 2532 c6 11
        SUB L                             ; 2534 95
        CP (IY+$03)                       ; 2535 fd be 03
        JP c,L253E                        ; 2538 da 3e 25
        LD A,$01                          ; 253B 3e 01
        RET                               ; 253D c9
L253E:
        XOR A                             ; 253E af
        RET                               ; 253F c9

; A=1 if touching but misaligned
docked_crash:
        NOP                               ; 2540 00
        LD A,(IX+$00)                     ; 2541 dd 7e 00
        CP $02                            ; 2544 fe 02
        JP nz,L2582                       ; 2546 c2 82 25
        LD A,(IY+$00)                     ; 2549 fd 7e 00
        CP $01                            ; 254C fe 01
        JP nz,L2582                       ; 254E c2 82 25
        LD A,(IX+$04)                     ; 2551 dd 7e 04
        ADD A,B                           ; 2554 80
        SUB E                             ; 2555 93
        CP (IY+$04)                       ; 2556 fd be 04
        JP nc,L2582                       ; 2559 d2 82 25
        LD A,(IX+$04)                     ; 255C dd 7e 04
        ADD A,C                           ; 255F 81
        SUB D                             ; 2560 92
        CP (IY+$04)                       ; 2561 fd be 04
        JP c,L2582                        ; 2564 da 82 25
        LD A,(IX+$03)                     ; 2567 dd 7e 03
        ADD A,H                           ; 256A 84
        SUB $0E                           ; 256B d6 0e
        CP (IY+$03)                       ; 256D fd be 03
        JP nc,L2582                       ; 2570 d2 82 25
        LD A,(IX+$03)                     ; 2573 dd 7e 03
        ADD A,$0E                         ; 2576 c6 0e
        SUB L                             ; 2578 95
        CP (IY+$03)                       ; 2579 fd be 03
        JP c,L2582                        ; 257C da 82 25
        LD A,$01                          ; 257F 3e 01
        RET                               ; 2581 c9
L2582:
        XOR A                             ; 2582 af
        RET                               ; 2583 c9

; A = ship to blow up
docking_failed:
        NOP                               ; 2584 00
        PUSH AF                           ; 2585 f5
        LD A,$01                          ; 2586 3e 01
        LD (exclusive),A                  ; 2588 32 04 80
        POP AF                            ; 258B f1
        CALL explode_ship                 ; 258C cd 0a 27
        LD A,$0C                          ; 258F 3e 0c
        CALL play_tune                    ; 2591 cd 92 08
        LD DE,txt_25CD                    ; 2594 11 cd 25
        CALL print_text                   ; 2597 cd 80 09
        JP L2970                          ; 259A c3 70 29
        DB $B2,$02,$3E,$FF,$CD,$B2,$02    ; 259D
L25A4:
        LD A,$06                          ; 25A4 3e 06
        CALL clear_line                   ; 25A6 cd c3 2a
        LD A,$08                          ; 25A9 3e 08
        CALL clear_line                   ; 25AB cd c3 2a
        LD A,$17                          ; 25AE 3e 17
        CALL clear_line                   ; 25B0 cd c3 2a
        XOR A                             ; 25B3 af
        LD (ship_dx),A                    ; 25B4 32 28 82
        LD (ship_dy),A                    ; 25B7 32 29 82
        LD A,(stage)                      ; 25BA 3a 9b 80
        INC A                             ; 25BD 3c
        LD (stage),A                      ; 25BE 32 9b 80
        XOR A                             ; 25C1 af
        LD (stage_time_hi),A              ; 25C2 32 26 82
        LD (stage_time_lo),A              ; 25C5 32 27 82
        XOR A                             ; 25C8 af
        LD (exclusive),A                  ; 25C9 32 04 80
        RET                               ; 25CC c9

txt_25CD:
; "SORRY NO BONUS      "
        DB $0C,$06,$07                    ; 25CD colour, column, row
        DB $1C,$18,$1B,$1B,$22,$24,$17,$18,$24,$0B,$18,$17; 25D0
        DB $1E,$1C,$24,$24,$24,$24,$24,$24,$FF; 25DC

; A = multiplier. Bonus = whole seconds left x 100 x A.
docking_success:
        NOP                               ; 25E5 00
        LD (dock_bonus),A                 ; 25E6 32 32 82
        LD A,$01                          ; 25E9 3e 01
        LD (exclusive),A                  ; 25EB 32 04 80
        LD A,(ship1)                      ; 25EE 3a 40 81
        CP $01                            ; 25F1 fe 01
        JP nz,L25FB                       ; 25F3 c2 fb 25
        LD A,$01                          ; 25F6 3e 01
        CALL draw_ship                    ; 25F8 cd 87 34
L25FB:
        LD A,(ship2)                      ; 25FB 3a 45 81
        CP $01                            ; 25FE fe 01
        JP nz,L2608                       ; 2600 c2 08 26
        LD A,$02                          ; 2603 3e 02
        CALL draw_ship                    ; 2605 cd 87 34
L2608:
        LD A,(ship3)                      ; 2608 3a 4a 81
        CP $01                            ; 260B fe 01
        JP nz,L2615                       ; 260D c2 15 26
        LD A,$03                          ; 2610 3e 03
        CALL draw_ship                    ; 2612 cd 87 34
L2615:
        NOP                               ; 2615 00
        LD A,$0B                          ; 2616 3e 0b
        CALL play_tune                    ; 2618 cd 92 08
        LD DE,txt_26AD                    ; 261B 11 ad 26
        CALL print_text                   ; 261E cd 80 09
        LD DE,txt_26BB                    ; 2621 11 bb 26
        CALL print_text                   ; 2624 cd 80 09
        LD DE,txt_26CF                    ; 2627 11 cf 26
        CALL print_text                   ; 262A cd 80 09
        LD DE,num_26DB                    ; 262D 11 db 26
        CALL print_bcd                    ; 2630 cd dd 09
        LD A,(clock_sec)                  ; 2633 3a 30 82
        OR A                              ; 2636 b7
        JP z,L2655                        ; 2637 ca 55 26
        LD B,A                            ; 263A 47
        LD A,(dock_bonus)                 ; 263B 3a 32 82
        LD C,A                            ; 263E 4f
        XOR A                             ; 263F af
        LD (dock_bonus),A                 ; 2640 32 32 82
L2643:
        LD A,(dock_bonus)                 ; 2643 3a 32 82
        ADD A,C                           ; 2646 81
        DAA                               ; 2647 27
        LD (dock_bonus),A                 ; 2648 32 32 82
        LD A,B                            ; 264B 78
        DEC A                             ; 264C 3d
        DAA                               ; 264D 27
        LD B,A                            ; 264E 47
        JP nz,L2643                       ; 264F c2 43 26
        JP L2659                          ; 2652 c3 59 26
L2655:
        XOR A                             ; 2655 af
        LD (dock_bonus),A                 ; 2656 32 32 82
L2659:
        LD DE,num_26E1                    ; 2659 11 e1 26
        CALL print_bcd                    ; 265C cd dd 09
        LD A,$FF                          ; 265F 3e ff
        CALL sys_wait                     ; 2661 cd b2 02
        LD A,$FF                          ; 2664 3e ff
        CALL sys_wait                     ; 2666 cd b2 02
        LD A,$FF                          ; 2669 3e ff
        CALL sys_wait                     ; 266B cd b2 02
        LD A,$FF                          ; 266E 3e ff
        CALL sys_wait                     ; 2670 cd b2 02
        LD A,$FF                          ; 2673 3e ff
        CALL sys_wait                     ; 2675 cd b2 02
        LD A,$06                          ; 2678 3e 06
        CALL clear_line                   ; 267A cd c3 2a
        LD A,$08                          ; 267D 3e 08
        CALL clear_line                   ; 267F cd c3 2a
        LD A,$17                          ; 2682 3e 17
        CALL clear_line                   ; 2684 cd c3 2a
        LD A,(dock_bonus)                 ; 2687 3a 32 82
        LD B,A                            ; 268A 47
        LD C,$00                          ; 268B 0e 00
        CALL add_score                    ; 268D cd c9 24
        CALL draw_score                   ; 2690 cd e8 26
        LD A,(stage)                      ; 2693 3a 9b 80
        INC A                             ; 2696 3c
        LD (stage),A                      ; 2697 32 9b 80
        XOR A                             ; 269A af
        LD (stage_time_hi),A              ; 269B 32 26 82
        LD (stage_time_lo),A              ; 269E 32 27 82
        XOR A                             ; 26A1 af
        LD (ship_dx),A                    ; 26A2 32 28 82
        LD (ship_dy),A                    ; 26A5 32 29 82
        XOR A                             ; 26A8 af
        LD (exclusive),A                  ; 26A9 32 04 80
        RET                               ; 26AC c9

txt_26AD:
; "RIGHT ON !"
        DB $02,$17,$09                    ; 26AD colour, column, row
        DB $1B,$12,$10,$11,$1D,$24,$18,$17,$24,$28,$FF; 26B0

txt_26BB:
; "DOCKING BONUS   "
        DB $04,$06,$07                    ; 26BB colour, column, row
        DB $0D,$18,$0C,$14,$12,$17,$10,$24,$0B,$18,$17,$1E; 26BE
        DB $1C,$24,$24,$24,$FF            ; 26CA

txt_26CF:
; " .     ~"  (~ = graphic tile)
        DB $04,$08,$0C                    ; 26CF colour, column, row
        DB $24,$2A,$24,$24,$24,$24,$24,$2E,$FF; 26D2

num_26DB:
        DB $04,$08,$0F                    ; 26DB colour, column, row
        DW dock_bonus                     ; 26DE
        DB $03                            ; 26E0 digits

num_26E1:
        DB $04,$08,$15                    ; 26E1 colour, column, row
        DW dock_bonus                     ; 26E4
        DB $04                            ; 26E6 digits
        DB $C9                            ; 26E7

draw_score:
        NOP                               ; 26E8 00
        LD A,(cur_player)                 ; 26E9 3a 40 80
        OR A                              ; 26EC b7
        JP nz,L26F7                       ; 26ED c2 f7 26
        LD DE,num_26FE                    ; 26F0 11 fe 26
        CALL print_bcd                    ; 26F3 cd dd 09
        RET                               ; 26F6 c9
L26F7:
        LD DE,num_2704                    ; 26F7 11 04 27
        CALL print_bcd                    ; 26FA cd dd 09
        RET                               ; 26FD c9

num_26FE:
        DB $07,$01,$00                    ; 26FE colour, column, row
        DW score_hi                       ; 2701
        DB $06                            ; 2703 digits

num_2704:
        DB $07,$01,$16                    ; 2704 colour, column, row
        DW score_hi                       ; 2707
        DB $06                            ; 2709 digits

; A = section 1-3
explode_ship:
        NOP                               ; 270A 00
        DEC A                             ; 270B 3d
        JP z,L2717                        ; 270C ca 17 27
        DEC A                             ; 270F 3d
        JP z,L272A                        ; 2710 ca 2a 27
        DEC A                             ; 2713 3d
        JP z,L2735                        ; 2714 ca 35 27
L2717:
        LD IX,ship1                       ; 2717 dd 21 40 81
        LD A,(IX+$04)                     ; 271B dd 7e 04
        SUB $08                           ; 271E d6 08
        LD (IX+$04),A                     ; 2720 dd 77 04
        LD IY,SPRITES                     ; 2723 fd 21 40 98
        JP L273D                          ; 2727 c3 3d 27
L272A:
        LD IX,ship2                       ; 272A dd 21 45 81
        LD IY,$9844                       ; 272E fd 21 44 98
        JP L273D                          ; 2732 c3 3d 27
L2735:
        LD IX,ship3                       ; 2735 dd 21 4a 81
        LD IY,$984C                       ; 2739 fd 21 4c 98
L273D:
        CALL clear_bullets                ; 273D cd 50 29
        XOR A                             ; 2740 af
        LD (flame),A                      ; 2741 32 4f 81
        LD (shots),A                      ; 2744 32 59 81
        LD (shot2),A                      ; 2747 32 5e 81
        LD (shot3),A                      ; 274A 32 63 81
        LD (shot4),A                      ; 274D 32 68 81
        LD (shot5),A                      ; 2750 32 6d 81
        CALL clear_playfield2             ; 2753 cd 21 28
        CALL hide_sprites                 ; 2756 cd 10 28
        LD A,$01                          ; 2759 3e 01
        CALL play_sfx                     ; 275B cd 32 09
        LD A,(ship_as_tiles)              ; 275E 3a 4d 82
        CP $01                            ; 2761 fe 01
        JP z,L276A                        ; 2763 ca 6a 27
        LD IY,$9850                       ; 2766 fd 21 50 98
L276A:
        LD A,(IX+$03)                     ; 276A dd 7e 03
        SUB $08                           ; 276D d6 08
        LD (IX+$03),A                     ; 276F dd 77 03
        LD (IX+$00),$00                   ; 2772 dd 36 00 00
        LD HL,$27FC                       ; 2776 21 fc 27
        LD B,$05                          ; 2779 06 05
L277B:
        NOP                               ; 277B 00
        LD IY,$9850                       ; 277C fd 21 50 98
        LD A,(IX+$04)                     ; 2780 dd 7e 04
        LD (IY+$00),A                     ; 2783 fd 77 00
        LD A,(HL)                         ; 2786 7e
        LD (IY+$01),A                     ; 2787 fd 77 01
        LD (IY+$02),$0C                   ; 278A fd 36 02 0c
        LD A,(IX+$03)                     ; 278E dd 7e 03
        LD (IY+$03),A                     ; 2791 fd 77 03
        LD IY,$9854                       ; 2794 fd 21 54 98
        LD A,(IX+$04)                     ; 2798 dd 7e 04
        ADD A,$10                         ; 279B c6 10
        LD (IY+$00),A                     ; 279D fd 77 00
        INC HL                            ; 27A0 23
        LD A,(HL)                         ; 27A1 7e
        LD (IY+$01),A                     ; 27A2 fd 77 01
        LD (IY+$02),$0C                   ; 27A5 fd 36 02 0c
        LD A,(IX+$03)                     ; 27A9 dd 7e 03
        LD (IY+$03),A                     ; 27AC fd 77 03
        LD IY,$9858                       ; 27AF fd 21 58 98
        LD A,(IX+$04)                     ; 27B3 dd 7e 04
        LD (IY+$00),A                     ; 27B6 fd 77 00
        INC HL                            ; 27B9 23
        LD A,(HL)                         ; 27BA 7e
        LD (IY+$01),A                     ; 27BB fd 77 01
        LD (IY+$02),$0C                   ; 27BE fd 36 02 0c
        LD A,(IX+$03)                     ; 27C2 dd 7e 03
        ADD A,$10                         ; 27C5 c6 10
        LD (IY+$03),A                     ; 27C7 fd 77 03
        LD IY,$985C                       ; 27CA fd 21 5c 98
        LD A,(IX+$04)                     ; 27CE dd 7e 04
        ADD A,$10                         ; 27D1 c6 10
        LD (IY+$00),A                     ; 27D3 fd 77 00
        INC HL                            ; 27D6 23
        LD A,(HL)                         ; 27D7 7e
        LD (IY+$01),A                     ; 27D8 fd 77 01
        LD (IY+$02),$0C                   ; 27DB fd 36 02 0c
        INC HL                            ; 27DF 23
        LD A,(IX+$03)                     ; 27E0 dd 7e 03
        ADD A,$10                         ; 27E3 c6 10
        LD (IY+$03),A                     ; 27E5 fd 77 03
        LD A,$20                          ; 27E8 3e 20
        CALL sys_wait                     ; 27EA cd b2 02
        DEC B                             ; 27ED 05
        JP nz,L277B                       ; 27EE c2 7b 27
        LD A,$FF                          ; 27F1 3e ff
        CALL sys_wait                     ; 27F3 cd b2 02
        LD A,$FF                          ; 27F6 3e ff
        CALL sys_wait                     ; 27F8 cd b2 02
        RET                               ; 27FB c9
        DB $31,$30,$39,$38,$33,$32,$3B,$3A; 27FC
        DB $35,$34,$3D,$3C,$37,$36,$3F,$3E; 2804
        DB $09,$09,$09,$09                ; 280C

hide_sprites:
        NOP                               ; 2810 00
        LD HL,SPRITES                     ; 2811 21 40 98
        LD B,$08                          ; 2814 06 08
L2816:
        INC HL                            ; 2816 23
        LD (HL),$09                       ; 2817 36 09
        INC HL                            ; 2819 23
        INC HL                            ; 281A 23
        INC HL                            ; 281B 23
        DEC B                             ; 281C 05
        JP nz,L2816                       ; 281D c2 16 28
        RET                               ; 2820 c9

clear_playfield2:
        NOP                               ; 2821 00
        LD HL,VRAM                        ; 2822 21 00 90
        LD B,$20                          ; 2825 06 20
        LD DE,$0003                       ; 2827 11 03 00
L282A:
        LD C,$1C                          ; 282A 0e 1c
        ADD HL,DE                         ; 282C 19
L282D:
        LD (HL),$24                       ; 282D 36 24
        INC HL                            ; 282F 23
        DEC C                             ; 2830 0d
        JP nz,L282D                       ; 2831 c2 2d 28
        INC HL                            ; 2834 23
        DEC B                             ; 2835 05
        JP nz,L282A                       ; 2836 c2 2a 28
        RET                               ; 2839 c9

explode_alien:
        NOP                               ; 283A 00
        LD C,A                            ; 283B 4f
        LD IX,SPRITES                     ; 283C dd 21 40 98
        RLCA                              ; 2840 07
        RLCA                              ; 2841 07
        AND $1C                           ; 2842 e6 1c
        LD E,A                            ; 2844 5f
        LD D,$00                          ; 2845 16 00
        ADD IX,DE                         ; 2847 dd 19
        CALL clear_bullets                ; 2849 cd 50 29
        LD (IY+$00),$00                   ; 284C fd 36 00 00
        LD A,(IY+$04)                     ; 2850 fd 7e 04
        LD (IX+$00),A                     ; 2853 dd 77 00
        LD A,(IY+$03)                     ; 2856 fd 7e 03
        LD (IX+$03),A                     ; 2859 dd 77 03
        LD (IX+$02),$0C                   ; 285C dd 36 02 0c
        LD (IX+$01),$1C                   ; 2860 dd 36 01 1c
        LD B,$03                          ; 2864 06 03
L2866:
        LD A,$08                          ; 2866 3e 08
        CALL sys_wait                     ; 2868 cd b2 02
        INC (IX+$01)                      ; 286B dd 34 01
        DEC B                             ; 286E 05
        JP nz,L2866                       ; 286F c2 66 28
        LD A,$08                          ; 2872 3e 08
        CALL sys_wait                     ; 2874 cd b2 02
        LD (IX+$01),$09                   ; 2877 dd 36 01 09
        LD A,(aliens_left)                ; 287B 3a 3c 82
        DEC A                             ; 287E 3d
        LD (aliens_left),A                ; 287F 32 3c 82
        LD A,(alien_type)                 ; 2882 3a 3a 82
        CP $04                            ; 2885 fe 04
        RET nz                            ; 2887 c0
        LD HL,SPRITES                     ; 2888 21 40 98
        LD B,$08                          ; 288B 06 08
L288D:
        INC HL                            ; 288D 23
        LD (HL),$09                       ; 288E 36 09
        INC HL                            ; 2890 23
        INC HL                            ; 2891 23
        INC HL                            ; 2892 23
        DEC B                             ; 2893 05
        JP nz,L288D                       ; 2894 c2 8d 28
        LD B,$08                          ; 2897 06 08
        LD IX,aliens                      ; 2899 dd 21 82 81
        LD DE,$0014                       ; 289D 11 14 00
L28A0:
        LD A,(IX+$00)                     ; 28A0 dd 7e 00
        OR A                              ; 28A3 b7
        JP z,L28B4                        ; 28A4 ca b4 28
        LD A,(IX+$13)                     ; 28A7 dd 7e 13
        OR A                              ; 28AA b7
        JP nz,L28B4                       ; 28AB c2 b4 28
        LD A,C                            ; 28AE 79
        CPL                               ; 28AF 2f
        LD (IX+$13),A                     ; 28B0 dd 77 13
        RET                               ; 28B3 c9
L28B4:
        ADD IX,DE                         ; 28B4 dd 19
        DEC B                             ; 28B6 05
        JP nz,L28A0                       ; 28B7 c2 a0 28
        RET                               ; 28BA c9

; 4 sprites flying apart
explode_meteor:
        NOP                               ; 28BB 00
        LD IX,SPRITES                     ; 28BC dd 21 40 98
        CP $04                            ; 28C0 fe 04
        JP c,L28C9                        ; 28C2 da c9 28
        LD IX,$9850                       ; 28C5 dd 21 50 98
L28C9:
        CALL clear_bullets                ; 28C9 cd 50 29
        LD (IX+$02),$0C                   ; 28CC dd 36 02 0c
        LD (IX+$06),$0C                   ; 28D0 dd 36 06 0c
        LD (IX+$0A),$0C                   ; 28D4 dd 36 0a 0c
        LD (IX+$0E),$0C                   ; 28D8 dd 36 0e 0c
        LD (IY+$00),$00                   ; 28DC fd 36 00 00
        LD B,$08                          ; 28E0 06 08
L28E2:
        LD A,$08                          ; 28E2 3e 08
        SUB B                             ; 28E4 90
        ADD A,$20                         ; 28E5 c6 20
        LD (IX+$01),A                     ; 28E7 dd 77 01
        OR $40                            ; 28EA f6 40
        LD (IX+$05),A                     ; 28EC dd 77 05
        AND $3F                           ; 28EF e6 3f
        OR $80                            ; 28F1 f6 80
        LD (IX+$09),A                     ; 28F3 dd 77 09
        OR $C0                            ; 28F6 f6 c0
        LD (IX+$0D),A                     ; 28F8 dd 77 0d
        LD A,$08                          ; 28FB 3e 08
        SUB B                             ; 28FD 90
        LD C,A                            ; 28FE 4f
        LD A,(IY+$04)                     ; 28FF fd 7e 04
        ADD A,$08                         ; 2902 c6 08
        ADD A,C                           ; 2904 81
        LD (IX+$00),A                     ; 2905 dd 77 00
        LD (IX+$04),A                     ; 2908 dd 77 04
        LD A,(IY+$04)                     ; 290B fd 7e 04
        SUB $08                           ; 290E d6 08
        SUB C                             ; 2910 91
        LD (IX+$08),A                     ; 2911 dd 77 08
        LD (IX+$0C),A                     ; 2914 dd 77 0c
        LD A,(IY+$03)                     ; 2917 fd 7e 03
        ADD A,$08                         ; 291A c6 08
        ADD A,C                           ; 291C 81
        LD (IX+$07),A                     ; 291D dd 77 07
        LD (IX+$0F),A                     ; 2920 dd 77 0f
        SUB C                             ; 2923 91
        LD A,(IY+$03)                     ; 2924 fd 7e 03
        SUB $08                           ; 2927 d6 08
        LD (IX+$03),A                     ; 2929 dd 77 03
        LD (IX+$0B),A                     ; 292C dd 77 0b
        LD A,$08                          ; 292F 3e 08
        CALL sys_wait                     ; 2931 cd b2 02
        DEC B                             ; 2934 05
        JP nz,L28E2                       ; 2935 c2 e2 28
        LD (IX+$01),$09                   ; 2938 dd 36 01 09
        LD (IX+$05),$09                   ; 293C dd 36 05 09
        LD (IX+$09),$09                   ; 2940 dd 36 09 09
        LD (IX+$0D),$09                   ; 2944 dd 36 0d 09
        LD A,(aliens_left)                ; 2948 3a 3c 82
        DEC A                             ; 294B 3d
        LD (aliens_left),A                ; 294C 32 3c 82
        RET                               ; 294F c9

clear_bullets:
        NOP                               ; 2950 00
        PUSH HL                           ; 2951 e5
        PUSH BC                           ; 2952 c5
        LD B,$20                          ; 2953 06 20
        LD HL,BULLETS                     ; 2955 21 60 98
L2958:
        LD (HL),$00                       ; 2958 36 00
        INC HL                            ; 295A 23
        DEC B                             ; 295B 05
        JP nz,L2958                       ; 295C c2 58 29
        POP BC                            ; 295F c1
        POP HL                            ; 2960 e1
        RET                               ; 2961 c9
        DS 14                             ; 2962 unused
L2970:
        LD A,$FF                          ; 2970 3e ff
        CALL sys_wait                     ; 2972 cd b2 02
        LD A,$FF                          ; 2975 3e ff
        CALL sys_wait                     ; 2977 cd b2 02
        LD A,$FF                          ; 297A 3e ff
        CALL sys_wait                     ; 297C cd b2 02
        NOP                               ; 297F 00
        LD A,$FF                          ; 2980 3e ff
        CALL sys_wait                     ; 2982 cd b2 02
        LD A,$FF                          ; 2985 3e ff
        CALL sys_wait                     ; 2987 cd b2 02
        JP L25A4                          ; 298A c3 a4 25
        DS 115                            ; 298D unused

; A tie skips an existing record. It can still beat a lower entry.
; PORT Scores.rank returns the first strictly smaller score.
check_hiscore:
        NOP                               ; 2A00 00
        LD IX,score_hi                    ; 2A01 dd 21 98 80
        LD IY,hiscore_tbl                 ; 2A05 fd 21 42 80
        LD H,$05                          ; 2A09 26 05
        LD L,$00                          ; 2A0B 2e 00
L2A0D:
        LD A,(IX+$00)                     ; 2A0D dd 7e 00
        SUB (IY+$00)                      ; 2A10 fd 96 00
        JP c,L2A34                        ; 2A13 da 34 2a
        JP nz,L2A40                       ; 2A16 c2 40 2a
        LD A,(IX+$01)                     ; 2A19 dd 7e 01
        SUB (IY+$01)                      ; 2A1C fd 96 01
        JP c,L2A34                        ; 2A1F da 34 2a
        JP nz,L2A40                       ; 2A22 c2 40 2a
        LD A,(IX+$02)                     ; 2A25 dd 7e 02
        SUB (IY+$02)                      ; 2A28 fd 96 02
        JP c,L2A34                        ; 2A2B da 34 2a
        JP z,L2A34                        ; 2A2E ca 34 2a
        JP L2A40                          ; 2A31 c3 40 2a
L2A34:
        INC IY                            ; 2A34 fd 23
        INC IY                            ; 2A36 fd 23
        INC IY                            ; 2A38 fd 23
        INC L                             ; 2A3A 2c
        DEC H                             ; 2A3B 25
        JP nz,L2A0D                       ; 2A3C c2 0d 2a
        RET                               ; 2A3F c9
L2A40:
        LD A,L                            ; 2A40 7d
        LD (hiscore_rank),A               ; 2A41 32 ee 80
        CALL enter_name                   ; 2A44 cd de 2a
        RET                               ; 2A47 c9

; Title text sliding in letter by letter
scroll_text:
        NOP                               ; 2A48 00
        PUSH AF                           ; 2A49 f5
        PUSH BC                           ; 2A4A c5
        PUSH DE                           ; 2A4B d5
        PUSH HL                           ; 2A4C e5
        PUSH DE                           ; 2A4D d5
        POP IX                            ; 2A4E dd e1
        LD A,(IX+$01)                     ; 2A50 dd 7e 01
        ADD A,A                           ; 2A53 87
        LD B,$00                          ; 2A54 06 00
        LD C,A                            ; 2A56 4f
        LD IY,COLATTR                     ; 2A57 fd 21 00 98
        ADD IY,BC                         ; 2A5B fd 09
        LD D,(IX+$02)                     ; 2A5D dd 56 02
        LD A,$1C                          ; 2A60 3e 1c
        SUB D                             ; 2A62 92
        ADD A,A                           ; 2A63 87
        ADD A,A                           ; 2A64 87
        ADD A,A                           ; 2A65 87
        LD (IY+$00),A                     ; 2A66 fd 77 00
        LD A,(IX+$00)                     ; 2A69 dd 7e 00
        LD (IY+$01),A                     ; 2A6C fd 77 01
        LD B,(IX+$02)                     ; 2A6F dd 46 02
        LD A,$1B                          ; 2A72 3e 1b
        SUB B                             ; 2A74 90
        OR A                              ; 2A75 b7
        JP z,L2A84                        ; 2A76 ca 84 2a
        LD HL,$9040                       ; 2A79 21 40 90
        LD BC,$0020                       ; 2A7C 01 20 00
L2A7F:
        ADD HL,BC                         ; 2A7F 09
        DEC A                             ; 2A80 3d
        JP nz,L2A7F                       ; 2A81 c2 7f 2a
L2A84:
        LD C,(IX+$01)                     ; 2A84 dd 4e 01
        LD B,$00                          ; 2A87 06 00
        ADD HL,BC                         ; 2A89 09
        LD DE,$FFE0                       ; 2A8A 11 e0 ff
        INC IX                            ; 2A8D dd 23
        INC IX                            ; 2A8F dd 23
        INC IX                            ; 2A91 dd 23
L2A93:
        LD A,(IX+$00)                     ; 2A93 dd 7e 00
        CP $FF                            ; 2A96 fe ff
        JP z,L2AB0                        ; 2A98 ca b0 2a
        LD (HL),A                         ; 2A9B 77
        ADD HL,DE                         ; 2A9C 19
        LD B,$08                          ; 2A9D 06 08
L2A9F:
        DEC (IY+$00)                      ; 2A9F fd 35 00
        LD A,$03                          ; 2AA2 3e 03
        CALL sys_wait                     ; 2AA4 cd b2 02
        DEC B                             ; 2AA7 05
        JP nz,L2A9F                       ; 2AA8 c2 9f 2a
        INC IX                            ; 2AAB dd 23
        JP L2A93                          ; 2AAD c3 93 2a
L2AB0:
        DEC (IY+$00)                      ; 2AB0 fd 35 00
        JP z,L2ABE                        ; 2AB3 ca be 2a
        LD A,$03                          ; 2AB6 3e 03
        CALL sys_wait                     ; 2AB8 cd b2 02
        JP L2AB0                          ; 2ABB c3 b0 2a
L2ABE:
        POP HL                            ; 2ABE e1
        POP DE                            ; 2ABF d1
        POP BC                            ; 2AC0 c1
        POP AF                            ; 2AC1 f1
        RET                               ; 2AC2 c9

; A = column (a line of text on the rotated screen)
clear_line:
        NOP                               ; 2AC3 00
        PUSH BC                           ; 2AC4 c5
        PUSH DE                           ; 2AC5 d5
        PUSH HL                           ; 2AC6 e5
        LD HL,VRAM                        ; 2AC7 21 00 90
        LD E,A                            ; 2ACA 5f
        LD D,$00                          ; 2ACB 16 00
        ADD HL,DE                         ; 2ACD 19
        LD DE,$0020                       ; 2ACE 11 20 00
        LD B,$20                          ; 2AD1 06 20
L2AD3:
        LD (HL),$24                       ; 2AD3 36 24
        ADD HL,DE                         ; 2AD5 19
        DEC B                             ; 2AD6 05
        JP nz,L2AD3                       ; 2AD7 c2 d3 2a
        POP HL                            ; 2ADA e1
        POP DE                            ; 2ADB d1
        POP BC                            ; 2ADC c1
        RET                               ; 2ADD c9

; Distinguish the editing buffer from the ten saved name characters.
; PORT Registration latches short key presses between busy-wait polls.
enter_name:
        NOP                               ; 2ADE 00
        CALL draw_hiscores                ; 2ADF cd 6f 2d
        CALL draw_name_screen             ; 2AE2 cd 99 2e
        LD A,$60                          ; 2AE5 3e 60
        LD (clock_sec),A                  ; 2AE7 32 30 82
        LD A,$10                          ; 2AEA 3e 10
        LD (clock_tenth),A                ; 2AEC 32 31 82
        LD DE,txt_2D52                    ; 2AEF 11 52 2d
        CALL print_text                   ; 2AF2 cd 80 09
        LD DE,txt_2D5E                    ; 2AF5 11 5e 2d
        CALL print_text                   ; 2AF8 cd 80 09
        LD DE,num_2D63                    ; 2AFB 11 63 2d
        CALL print_bcd                    ; 2AFE cd dd 09
        LD DE,num_2D69                    ; 2B01 11 69 2d
        CALL print_bcd                    ; 2B04 cd dd 09
        XOR A                             ; 2B07 af
        LD (name_cursor),A                ; 2B08 32 eb 80
        XOR A                             ; 2B0B af
        LD (name_len),A                   ; 2B0C 32 ec 80
L2B0F:
        LD A,(cur_player)                 ; 2B0F 3a 40 80
        OR A                              ; 2B12 b7
        JP nz,L2B1C                       ; 2B13 c2 1c 2b
        LD A,(IN0_BANK0)                  ; 2B16 3a 00 a0
        JP L2B1F                          ; 2B19 c3 1f 2b
L2B1C:
        LD A,(IN1_HUM0)                   ; 2B1C 3a 00 a8
L2B1F:
        LD (controls),A                   ; 2B1F 32 2e 82
        AND $04                           ; 2B22 e6 04
        JP nz,L2B3A                       ; 2B24 c2 3a 2b
        LD A,(controls)                   ; 2B27 3a 2e 82
        AND $08                           ; 2B2A e6 08
        JP nz,L2B48                       ; 2B2C c2 48 2b
        LD A,(controls)                   ; 2B2F 3a 2e 82
        AND $10                           ; 2B32 e6 10
        JP nz,L2BC3                       ; 2B34 c2 c3 2b
        JP L2B57                          ; 2B37 c3 57 2b
L2B3A:
        LD A,(name_cursor)                ; 2B3A 3a eb 80
        OR A                              ; 2B3D b7
        JP z,L2C40                        ; 2B3E ca 40 2c
        DEC A                             ; 2B41 3d
        LD (name_cursor),A                ; 2B42 32 eb 80
        JP L2B57                          ; 2B45 c3 57 2b
L2B48:
        LD A,(name_cursor)                ; 2B48 3a eb 80
        CP $1C                            ; 2B4B fe 1c
        JP z,L2C40                        ; 2B4D ca 40 2c
        INC A                             ; 2B50 3c
        LD (name_cursor),A                ; 2B51 32 eb 80
        JP L2B57                          ; 2B54 c3 57 2b
L2B57:
        LD IX,SPRITES                     ; 2B57 dd 21 40 98
        LD HL,name_cursor_pos             ; 2B5B 21 89 2b
        LD A,(name_cursor)                ; 2B5E 3a eb 80
        RLCA                              ; 2B61 07
        AND $FE                           ; 2B62 e6 fe
        LD E,A                            ; 2B64 5f
        LD D,$00                          ; 2B65 16 00
        ADD HL,DE                         ; 2B67 19
        LD A,(HL)                         ; 2B68 7e
        LD (IX+$00),A                     ; 2B69 dd 77 00
        INC HL                            ; 2B6C 23
        LD A,(HL)                         ; 2B6D 7e
        LD (IX+$03),A                     ; 2B6E dd 77 03
        LD (IX+$01),$20                   ; 2B71 dd 36 01 20
        LD (IX+$02),$02                   ; 2B75 dd 36 02 02
        LD A,(cur_player)                 ; 2B79 3a 40 80
        OR A                              ; 2B7C b7
        JP z,L2C40                        ; 2B7D ca 40 2c
        DEC (IX+$00)                      ; 2B80 dd 35 00
        DEC (IX+$00)                      ; 2B83 dd 35 00
        JP L2C40                          ; 2B86 c3 40 2c

; (x,y) for each letter
name_cursor_pos:
        DB $35,$9C                        ; 2B89
        DB $45,$9C                        ; 2B8B
        DB $55,$9C                        ; 2B8D
        DB $65,$9C                        ; 2B8F
        DB $75,$9C                        ; 2B91
        DB $85,$9C                        ; 2B93
        DB $95,$9C                        ; 2B95
        DB $A5,$9C                        ; 2B97
        DB $B5,$9C                        ; 2B99
        DB $35,$AC                        ; 2B9B
        DB $45,$AC                        ; 2B9D
        DB $55,$AC                        ; 2B9F
        DB $65,$AC                        ; 2BA1
        DB $75,$AC                        ; 2BA3
        DB $85,$AC                        ; 2BA5
        DB $95,$AC                        ; 2BA7
        DB $A5,$AC                        ; 2BA9
        DB $B5,$AC                        ; 2BAB
        DB $C9,$AC                        ; 2BAD
        DB $35,$BC                        ; 2BAF
        DB $45,$BC                        ; 2BB1
        DB $55,$BC                        ; 2BB3
        DB $65,$BC                        ; 2BB5
        DB $75,$BC                        ; 2BB7
        DB $85,$BC                        ; 2BB9
        DB $95,$BC                        ; 2BBB
        DB $A5,$BC                        ; 2BBD
        DB $B5,$BC                        ; 2BBF
        DB $C7,$BC                        ; 2BC1
L2BC3:
        LD A,(name_cursor)                ; 2BC3 3a eb 80
        CP $1C                            ; 2BC6 fe 1c
        JP z,L2C84                        ; 2BC8 ca 84 2c
        CP $12                            ; 2BCB fe 12
        JP z,L2C06                        ; 2BCD ca 06 2c
        CP $12                            ; 2BD0 fe 12
        JP c,L2BDF                        ; 2BD2 da df 2b
        CP $1B                            ; 2BD5 fe 1b
        JP z,L2BE4                        ; 2BD7 ca e4 2b
        ADD A,$09                         ; 2BDA c6 09
        JP L2BE6                          ; 2BDC c3 e6 2b
L2BDF:
        ADD A,$0A                         ; 2BDF c6 0a
        JP L2BE6                          ; 2BE1 c3 e6 2b
L2BE4:
        LD A,$2C                          ; 2BE4 3e 2c
L2BE6:
        LD (name_char),A                  ; 2BE6 32 ed 80
        LD A,(name_len)                   ; 2BE9 3a ec 80
        CP $0B                            ; 2BEC fe 0b
        JP nc,L2C40                       ; 2BEE d2 40 2c
        LD HL,name_buf                    ; 2BF1 21 e0 80
        LD E,A                            ; 2BF4 5f
        LD D,$00                          ; 2BF5 16 00
        ADD HL,DE                         ; 2BF7 19
        LD A,(name_char)                  ; 2BF8 3a ed 80
        LD (HL),A                         ; 2BFB 77
        LD A,(name_len)                   ; 2BFC 3a ec 80
        INC A                             ; 2BFF 3c
        LD (name_len),A                   ; 2C00 32 ec 80
        JP L2C21                          ; 2C03 c3 21 2c
L2C06:
        LD A,$24                          ; 2C06 3e 24
        LD (name_char),A                  ; 2C08 32 ed 80
        LD A,(name_len)                   ; 2C0B 3a ec 80
        OR A                              ; 2C0E b7
        JP z,L2C40                        ; 2C0F ca 40 2c
        DEC A                             ; 2C12 3d
        LD (name_len),A                   ; 2C13 32 ec 80
        LD HL,name_buf                    ; 2C16 21 e0 80
        LD E,A                            ; 2C19 5f
        LD D,$00                          ; 2C1A 16 00
        ADD HL,DE                         ; 2C1C 19
        LD A,(name_char)                  ; 2C1D 3a ed 80
        LD (HL),A                         ; 2C20 77
L2C21:
        LD IX,name_line                   ; 2C21 dd 21 dd 80
        LD (IX+$00),$06                   ; 2C25 dd 36 00 06
        LD (IX+$01),$12                   ; 2C29 dd 36 01 12
        LD (IX+$02),$0B                   ; 2C2D dd 36 02 0b
        LD (IX+$0D),$FF                   ; 2C31 dd 36 0d ff
        LD DE,name_line                   ; 2C35 11 dd 80
        CALL print_text                   ; 2C38 cd 80 09
        LD A,$50                          ; 2C3B 3e 50
        CALL sys_wait                     ; 2C3D cd b2 02
L2C40:
        LD A,$30                          ; 2C40 3e 30
        CALL sys_wait                     ; 2C42 cd b2 02
        LD HL,clock_tenth                 ; 2C45 21 31 82
        LD A,(HL)                         ; 2C48 7e
        SUB $01                           ; 2C49 d6 01
        DAA                               ; 2C4B 27
        LD (HL),A                         ; 2C4C 77
        JP nz,L2C58                       ; 2C4D c2 58 2c
        LD (HL),$10                       ; 2C50 36 10
        DEC HL                            ; 2C52 2b
        LD A,(HL)                         ; 2C53 7e
        SUB $01                           ; 2C54 d6 01
        DAA                               ; 2C56 27
        LD (HL),A                         ; 2C57 77
L2C58:
        LD HL,clock_sec                   ; 2C58 21 30 82
        LD A,(HL)                         ; 2C5B 7e
        CP $00                            ; 2C5C fe 00
        JP nz,L2C75                       ; 2C5E c2 75 2c
        INC HL                            ; 2C61 23
        LD A,(HL)                         ; 2C62 7e
        CP $01                            ; 2C63 fe 01
        JP nz,L2C75                       ; 2C65 c2 75 2c
        XOR A                             ; 2C68 af
        LD (clock_tenth),A                ; 2C69 32 31 82
        LD DE,num_2D69                    ; 2C6C 11 69 2d
        CALL print_bcd                    ; 2C6F cd dd 09
        JP L2C84                          ; 2C72 c3 84 2c
L2C75:
        LD DE,num_2D63                    ; 2C75 11 63 2d
        CALL print_bcd                    ; 2C78 cd dd 09
        LD DE,num_2D69                    ; 2C7B 11 69 2d
        CALL print_bcd                    ; 2C7E cd dd 09
        JP L2B0F                          ; 2C81 c3 0f 2b
L2C84:
        LD A,(hiscore_rank)               ; 2C84 3a ee 80
        LD B,A                            ; 2C87 47
        LD A,$04                          ; 2C88 3e 04
        SUB B                             ; 2C8A 90
        LD B,A                            ; 2C8B 47
        OR A                              ; 2C8C b7
        JP z,L2CDE                        ; 2C8D ca de 2c
        LD IX,$804B                       ; 2C90 dd 21 4b 80
        LD IY,$804E                       ; 2C94 fd 21 4e 80
        LD DE,$FFFA                       ; 2C98 11 fa ff
L2C9B:
        LD C,$03                          ; 2C9B 0e 03
L2C9D:
        LD A,(IX+$00)                     ; 2C9D dd 7e 00
        LD (IY+$00),A                     ; 2CA0 fd 77 00
        INC IX                            ; 2CA3 dd 23
        INC IY                            ; 2CA5 fd 23
        DEC C                             ; 2CA7 0d
        JP nz,L2C9D                       ; 2CA8 c2 9d 2c
        ADD IX,DE                         ; 2CAB dd 19
        ADD IY,DE                         ; 2CAD fd 19
        DEC B                             ; 2CAF 05
        JP nz,L2C9B                       ; 2CB0 c2 9b 2c
        LD A,(hiscore_rank)               ; 2CB3 3a ee 80
        LD B,A                            ; 2CB6 47
        LD A,$04                          ; 2CB7 3e 04
        SUB B                             ; 2CB9 90
        LD B,A                            ; 2CBA 47
        LD IX,$807E                       ; 2CBB dd 21 7e 80
        LD IY,$808C                       ; 2CBF fd 21 8c 80
L2CC3:
        LD C,$0A                          ; 2CC3 0e 0a
L2CC5:
        LD A,(IX+$00)                     ; 2CC5 dd 7e 00
        LD (IY+$00),A                     ; 2CC8 fd 77 00
        INC IX                            ; 2CCB dd 23
        INC IY                            ; 2CCD fd 23
        DEC C                             ; 2CCF 0d
        JP nz,L2CC5                       ; 2CD0 c2 c5 2c
        LD DE,$FFE8                       ; 2CD3 11 e8 ff
        ADD IX,DE                         ; 2CD6 dd 19
        ADD IY,DE                         ; 2CD8 fd 19
        DEC B                             ; 2CDA 05
        JP nz,L2CC3                       ; 2CDB c2 c3 2c
L2CDE:
        LD A,(hiscore_rank)               ; 2CDE 3a ee 80
        LD B,A                            ; 2CE1 47
        LD C,A                            ; 2CE2 4f
        LD IY,hiscore_tbl                 ; 2CE3 fd 21 42 80
        OR A                              ; 2CE7 b7
        JP z,L2CF5                        ; 2CE8 ca f5 2c
L2CEB:
        INC IY                            ; 2CEB fd 23
        INC IY                            ; 2CED fd 23
        INC IY                            ; 2CEF fd 23
        DEC B                             ; 2CF1 05
        JP nz,L2CEB                       ; 2CF2 c2 eb 2c
L2CF5:
        LD IX,score_hi                    ; 2CF5 dd 21 98 80
        LD B,$03                          ; 2CF9 06 03
L2CFB:
        LD A,(IX+$00)                     ; 2CFB dd 7e 00
        LD (IY+$00),A                     ; 2CFE fd 77 00
        INC IX                            ; 2D01 dd 23
        INC IY                            ; 2D03 fd 23
        DEC B                             ; 2D05 05
        JP nz,L2CFB                       ; 2D06 c2 fb 2c
        LD IY,hiname_1                    ; 2D09 fd 21 54 80
        LD A,C                            ; 2D0D 79
        OR A                              ; 2D0E b7
        JP z,L2D1B                        ; 2D0F ca 1b 2d
        LD DE,$000E                       ; 2D12 11 0e 00
L2D15:
        ADD IY,DE                         ; 2D15 fd 19
        DEC C                             ; 2D17 0d
        JP nz,L2D15                       ; 2D18 c2 15 2d
L2D1B:
        LD IX,name_buf                    ; 2D1B dd 21 e0 80
        LD C,$0A                          ; 2D1F 0e 0a
L2D21:
        LD A,(IX+$00)                     ; 2D21 dd 7e 00
        LD (IY+$00),A                     ; 2D24 fd 77 00
        INC IX                            ; 2D27 dd 23
        INC IY                            ; 2D29 fd 23
        DEC C                             ; 2D2B 0d
        JP nz,L2D21                       ; 2D2C c2 21 2d
        CALL draw_hiscores                ; 2D2F cd 6f 2d
        XOR A                             ; 2D32 af
        LD (SPRITES),A                    ; 2D33 32 40 98
        LD A,$FF                          ; 2D36 3e ff
        CALL sys_wait                     ; 2D38 cd b2 02
        LD A,$FF                          ; 2D3B 3e ff
        CALL sys_wait                     ; 2D3D cd b2 02
        LD A,$FF                          ; 2D40 3e ff
        CALL sys_wait                     ; 2D42 cd b2 02
        LD B,$1C                          ; 2D45 06 1c
        LD A,$02                          ; 2D47 3e 02
L2D49:
        CALL clear_line                   ; 2D49 cd c3 2a
        INC A                             ; 2D4C 3c
        DEC B                             ; 2D4D 05
        JP nz,L2D49                       ; 2D4E c2 49 2d
        RET                               ; 2D51 c9

txt_2D52:
; "REG TIME"
        DB $02,$1A,$07                    ; 2D52 colour, column, row
        DB $1B,$0E,$10,$24,$1D,$12,$16,$0E,$FF; 2D55

txt_2D5E:
; ":"
        DB $07,$1C,$0C                    ; 2D5E colour, column, row
        DB $2D,$FF                        ; 2D61

num_2D63:
        DB $07,$1C,$0A                    ; 2D63 colour, column, row
        DW clock_sec                      ; 2D66
        DB $02                            ; 2D68 digits

num_2D69:
        DB $07,$1C,$0D                    ; 2D69 colour, column, row
        DW clock_tenth                    ; 2D6C
        DB $01                            ; 2D6E digits

draw_hiscores:
        NOP                               ; 2D6F 00
        LD A,$02                          ; 2D70 3e 02
        LD B,$18                          ; 2D72 06 18
L2D74:
        CALL clear_line                   ; 2D74 cd c3 2a
        INC A                             ; 2D77 3c
        DEC B                             ; 2D78 05
        JP nz,L2D74                       ; 2D79 c2 74 2d
        LD DE,txt_2E41                    ; 2D7C 11 41 2e
        CALL print_text                   ; 2D7F cd 80 09
        LD DE,txt_2E53                    ; 2D82 11 53 2e
        CALL print_text                   ; 2D85 cd 80 09
        LD DE,num_2E7B                    ; 2D88 11 7b 2e
        CALL print_bcd                    ; 2D8B cd dd 09
        LD IX,hiname_tbl                  ; 2D8E dd 21 51 80
        LD (IX+$00),$00                   ; 2D92 dd 36 00 00
        LD (IX+$01),$05                   ; 2D96 dd 36 01 05
        LD (IX+$02),$11                   ; 2D9A dd 36 02 11
        LD (IX+$0D),$FF                   ; 2D9E dd 36 0d ff
        LD DE,hiname_tbl                  ; 2DA2 11 51 80
        CALL print_text                   ; 2DA5 cd 80 09
        LD DE,txt_2E5B                    ; 2DA8 11 5b 2e
        CALL print_text                   ; 2DAB cd 80 09
        LD DE,num_2E81                    ; 2DAE 11 81 2e
        CALL print_bcd                    ; 2DB1 cd dd 09
        LD IX,$805F                       ; 2DB4 dd 21 5f 80
        LD (IX+$00),$01                   ; 2DB8 dd 36 00 01
        LD (IX+$01),$07                   ; 2DBC dd 36 01 07
        LD (IX+$02),$11                   ; 2DC0 dd 36 02 11
        LD (IX+$0D),$FF                   ; 2DC4 dd 36 0d ff
        LD DE,$805F                       ; 2DC8 11 5f 80
        CALL print_text                   ; 2DCB cd 80 09
        LD DE,txt_2E63                    ; 2DCE 11 63 2e
        CALL print_text                   ; 2DD1 cd 80 09
        LD DE,num_2E87                    ; 2DD4 11 87 2e
        CALL print_bcd                    ; 2DD7 cd dd 09
        LD IX,$806D                       ; 2DDA dd 21 6d 80
        LD (IX+$00),$02                   ; 2DDE dd 36 00 02
        LD (IX+$01),$09                   ; 2DE2 dd 36 01 09
        LD (IX+$02),$11                   ; 2DE6 dd 36 02 11
        LD (IX+$0D),$FF                   ; 2DEA dd 36 0d ff
        LD DE,$806D                       ; 2DEE 11 6d 80
        CALL print_text                   ; 2DF1 cd 80 09
        LD DE,txt_2E6B                    ; 2DF4 11 6b 2e
        CALL print_text                   ; 2DF7 cd 80 09
        LD DE,num_2E8D                    ; 2DFA 11 8d 2e
        CALL print_bcd                    ; 2DFD cd dd 09
        LD IX,$807B                       ; 2E00 dd 21 7b 80
        LD (IX+$00),$03                   ; 2E04 dd 36 00 03
        LD (IX+$01),$0B                   ; 2E08 dd 36 01 0b
        LD (IX+$02),$11                   ; 2E0C dd 36 02 11
        LD (IX+$0D),$FF                   ; 2E10 dd 36 0d ff
        LD DE,$807B                       ; 2E14 11 7b 80
        CALL print_text                   ; 2E17 cd 80 09
        LD DE,txt_2E73                    ; 2E1A 11 73 2e
        CALL print_text                   ; 2E1D cd 80 09
        LD DE,num_2E93                    ; 2E20 11 93 2e
        CALL print_bcd                    ; 2E23 cd dd 09
        LD IX,$8089                       ; 2E26 dd 21 89 80
        LD (IX+$00),$04                   ; 2E2A dd 36 00 04
        LD (IX+$01),$0D                   ; 2E2E dd 36 01 0d
        LD (IX+$02),$11                   ; 2E32 dd 36 02 11
        LD (IX+$0D),$FF                   ; 2E36 dd 36 0d ff
        LD DE,$8089                       ; 2E3A 11 89 80
        CALL print_text                   ; 2E3D cd 80 09
        RET                               ; 2E40 c9

txt_2E41:
; "SCORE     NAME"
        DB $06,$03,$0A                    ; 2E41 colour, column, row
        DB $1C,$0C,$18,$1B,$0E,$24,$24,$24,$24,$24,$17,$0A; 2E44
        DB $16,$0E,$FF                    ; 2E50

txt_2E53:
; "NO1:"
        DB $0C,$05,$04                    ; 2E53 colour, column, row
        DB $17,$18,$01,$2D,$FF            ; 2E56

txt_2E5B:
; "NO2:"
        DB $0C,$07,$04                    ; 2E5B colour, column, row
        DB $17,$18,$02,$2D,$FF            ; 2E5E

txt_2E63:
; "NO3:"
        DB $0C,$09,$04                    ; 2E63 colour, column, row
        DB $17,$18,$03,$2D,$FF            ; 2E66

txt_2E6B:
; "NO4:"
        DB $0C,$0B,$04                    ; 2E6B colour, column, row
        DB $17,$18,$04,$2D,$FF            ; 2E6E

txt_2E73:
; "NO5:"
        DB $0C,$0D,$04                    ; 2E73 colour, column, row
        DB $17,$18,$05,$2D,$FF            ; 2E76

num_2E7B:
        DB $0C,$05,$09                    ; 2E7B colour, column, row
        DW hiscore_tbl                    ; 2E7E
        DB $06                            ; 2E80 digits

num_2E81:
        DB $0C,$07,$09                    ; 2E81 colour, column, row
        DW hiscore_tbl+3                  ; 2E84
        DB $06                            ; 2E86 digits

num_2E87:
        DB $0C,$09,$09                    ; 2E87 colour, column, row
        DW $8048                          ; 2E8A
        DB $06                            ; 2E8C digits

num_2E8D:
        DB $0C,$0B,$09                    ; 2E8D colour, column, row
        DW $804B                          ; 2E90
        DB $06                            ; 2E92 digits

num_2E93:
        DB $0C,$0D,$09                    ; 2E93 colour, column, row
        DW $804E                          ; 2E96
        DB $06                            ; 2E98 digits

draw_name_screen:
        NOP                               ; 2E99 00
        LD DE,txt_2ED4                    ; 2E9A 11 d4 2e
        CALL print_text                   ; 2E9D cd 80 09
        LD DE,txt_2EE9                    ; 2EA0 11 e9 2e
        CALL print_text                   ; 2EA3 cd 80 09
        LD DE,txt_2EF2                    ; 2EA6 11 f2 2e
        CALL print_text                   ; 2EA9 cd 80 09
        LD DE,txt_2F08                    ; 2EAC 11 08 2f
        CALL print_text                   ; 2EAF cd 80 09
        LD DE,txt_2F20                    ; 2EB2 11 20 2f
        CALL print_text                   ; 2EB5 cd 80 09
        LD HL,name_buf                    ; 2EB8 21 e0 80
        LD B,$0A                          ; 2EBB 06 0a
L2EBD:
        LD (HL),$24                       ; 2EBD 36 24
        INC HL                            ; 2EBF 23
        DEC B                             ; 2EC0 05
        JP nz,L2EBD                       ; 2EC1 c2 bd 2e
        LD A,$01                          ; 2EC4 3e 01
        LD (IN0_BANK0),A                  ; 2EC6 32 00 a0
        LD A,$01                          ; 2EC9 3e 01
        LD (BANK1),A                      ; 2ECB 32 01 a0
        LD A,$01                          ; 2ECE 3e 01
        LD (BANK_EN),A                    ; 2ED0 32 02 a0
        RET                               ; 2ED3 c9

txt_2ED4:
; "NAME REGISTRATION"
        DB $05,$10,$06                    ; 2ED4 colour, column, row
        DB $17,$0A,$16,$0E,$24,$1B,$0E,$10,$12,$1C,$1D,$1B; 2ED7
        DB $0A,$1D,$12,$18,$17,$FF        ; 2EE3

txt_2EE9:
; "NAME:"
        DB $06,$12,$05                    ; 2EE9 colour, column, row
        DB $17,$0A,$16,$0E,$2D,$FF        ; 2EEC

txt_2EF2:
; "A B C D E F G H I "
        DB $07,$14,$05                    ; 2EF2 colour, column, row
        DB $0A,$24,$0B,$24,$0C,$24,$0D,$24,$0E,$24,$0F,$24; 2EF5
        DB $10,$24,$11,$24,$12,$24,$FF    ; 2F01

txt_2F08:
; "J K L M N O P Q R ~~"  (~ = graphic tile)
        DB $07,$16,$05                    ; 2F08 colour, column, row
        DB $13,$24,$14,$24,$15,$24,$16,$24,$17,$24,$18,$24; 2F0B
        DB $19,$24,$1A,$24,$1B,$24,$A3,$A1,$FF; 2F17

txt_2F20:
; "S T U V W X Y Z - ~~"  (~ = graphic tile)
        DB $07,$18,$05                    ; 2F20 colour, column, row
        DB $1C,$24,$1D,$24,$1E,$24,$1F,$24,$20,$24,$21,$24; 2F23
        DB $22,$24,$23,$24,$2C,$24,$A2,$A0,$FF; 2F2F

; Cocktail, language, bonus score, coinage. Also resets the high-score table to 5000.
read_dips:
        NOP                               ; 2F38 00
        LD A,(IN0_BANK0)                  ; 2F39 3a 00 a0
        AND $20                           ; 2F3C e6 20
        JP nz,L2F49                       ; 2F3E c2 49 2f
        LD A,$00                          ; 2F41 3e 00
        LD (dip_cocktail),A               ; 2F43 32 3c 80
        JP L2F4E                          ; 2F46 c3 4e 2f
L2F49:
        LD A,$01                          ; 2F49 3e 01
        LD (dip_cocktail),A               ; 2F4B 32 3c 80
L2F4E:
        LD A,(IN1_HUM0)                   ; 2F4E 3a 00 a8
        AND $80                           ; 2F51 e6 80
        JP nz,L2F5E                       ; 2F53 c2 5e 2f
        LD A,$00                          ; 2F56 3e 00
        LD (dip_english),A                ; 2F58 32 36 80
        JP L2F63                          ; 2F5B c3 63 2f
L2F5E:
        LD A,$01                          ; 2F5E 3e 01
        LD (dip_english),A                ; 2F60 32 36 80
L2F63:
        LD A,(IN1_HUM0)                   ; 2F63 3a 00 a8
        AND $40                           ; 2F66 e6 40
        JP nz,L2F73                       ; 2F68 c2 73 2f
        LD A,$03                          ; 2F6B 3e 03
        LD (bonus_at),A                   ; 2F6D 32 3d 80
        JP L2F78                          ; 2F70 c3 78 2f
L2F73:
        LD A,$05                          ; 2F73 3e 05
        LD (bonus_at),A                   ; 2F75 32 3d 80
L2F78:
        LD A,(DSW_NMI)                    ; 2F78 3a 00 b0
        AND $03                           ; 2F7B e6 03
        ADD A,$01                         ; 2F7D c6 01
        LD (coins_per_credit),A           ; 2F7F 32 38 80
        LD A,(DSW_NMI)                    ; 2F82 3a 00 b0
        RRCA                              ; 2F85 0f
        RRCA                              ; 2F86 0f
        AND $03                           ; 2F87 e6 03
        ADD A,$01                         ; 2F89 c6 01
        LD (credits_per_coin),A           ; 2F8B 32 3a 80
        LD HL,hiname_1                    ; 2F8E 21 54 80
        LD B,$05                          ; 2F91 06 05
L2F93:
        LD C,$0A                          ; 2F93 0e 0a
        LD IX,default_names               ; 2F95 dd 21 d3 2f
        LD A,(dip_english)                ; 2F99 3a 36 80
        OR A                              ; 2F9C b7
        JP z,L2FA4                        ; 2F9D ca a4 2f
        LD IX,$2FDD                       ; 2FA0 dd 21 dd 2f
L2FA4:
        LD A,(IX+$00)                     ; 2FA4 dd 7e 00
        LD (HL),A                         ; 2FA7 77
        INC HL                            ; 2FA8 23
        INC IX                            ; 2FA9 dd 23
        DEC C                             ; 2FAB 0d
        JP nz,L2FA4                       ; 2FAC c2 a4 2f
        INC HL                            ; 2FAF 23
        INC HL                            ; 2FB0 23
        INC HL                            ; 2FB1 23
        INC HL                            ; 2FB2 23
        DEC B                             ; 2FB3 05
        JP nz,L2F93                       ; 2FB4 c2 93 2f
        LD HL,hiscore_tbl                 ; 2FB7 21 42 80
        LD B,$05                          ; 2FBA 06 05
L2FBC:
        LD (HL),$00                       ; 2FBC 36 00
        INC HL                            ; 2FBE 23
        LD (HL),$50                       ; 2FBF 36 50
        INC HL                            ; 2FC1 23
        LD (HL),$00                       ; 2FC2 36 00
        INC HL                            ; 2FC4 23
        DEC B                             ; 2FC5 05
        JP nz,L2FBC                       ; 2FC6 c2 bc 2f
        LD A,(credits_per_coin)           ; 2FC9 3a 3a 80
        CP $04                            ; 2FCC fe 04
        RET nz                            ; 2FCE c0
        LD (credits),A                    ; 2FCF 32 32 80
        RET                               ; 2FD2 c9

default_names:
        DB $3F,$3D,$3B,$39,$37,$35,$33,$31; 2FD3
        DB $2F,$24,$3E,$3C,$3A,$38,$36,$34; 2FDB
        DB $32,$30,$24,$24,$00,$00,$00,$00; 2FE3
        DS 21                             ; 2FEB unused

; TASK 2. Controls, ship, shots.
task_player:
        NOP                               ; 3000 00
        CALL read_controls                ; 3001 cd fe 32
        LD A,(stage_kind)                 ; 3004 3a 3b 82
        CP $03                            ; 3007 fe 03
        JP nz,L3020                       ; 3009 c2 20 30
        LD A,(stage_time_lo)              ; 300C 3a 27 82
        AND $03                           ; 300F e6 03
        JP nz,L302B                       ; 3011 c2 2b 30
        CALL dock_steer                   ; 3014 cd 7e 30
        CALL dock_thrust                  ; 3017 cd eb 30
        CALL move_ships                   ; 301A cd 50 31
        JP L302B                          ; 301D c3 2b 30
L3020:
        CP $04                            ; 3020 fe 04
        JP c,L3028                        ; 3022 da 28 30
        CALL read_steering                ; 3025 cd 42 30
L3028:
        CALL move_ships                   ; 3028 cd 50 31
L302B:
        CALL animate_flame                ; 302B cd 6a 33
        CALL animate_dock_flame           ; 302E cd d1 36
        LD A,(stage_kind)                 ; 3031 3a 3b 82
        CP $04                            ; 3034 fe 04
        JP c,L303F                        ; 3036 da 3f 30
        CALL fire_button                  ; 3039 cd e7 31
        CALL move_shots                   ; 303C cd f7 33
L303F:
        CALL sys_exit                     ; 303F cd 10 03

; 2 pixels/frame, or 1 while slowed (only the cut beam sets it)
read_steering:
        NOP                               ; 3042 00
        LD A,(controls)                   ; 3043 3a 2e 82
        AND $04                           ; 3046 e6 04
        JP nz,L3058                       ; 3048 c2 58 30
        LD A,(controls)                   ; 304B 3a 2e 82
        AND $08                           ; 304E e6 08
        JP nz,L306B                       ; 3050 c2 6b 30
        XOR A                             ; 3053 af
        LD (ship_dx),A                    ; 3054 32 28 82
        RET                               ; 3057 c9
L3058:
        LD A,(slowed)                     ; 3058 3a 2d 82
        OR A                              ; 305B b7
        JP nz,L3065                       ; 305C c2 65 30
        LD A,$FE                          ; 305F 3e fe
        LD (ship_dx),A                    ; 3061 32 28 82
        RET                               ; 3064 c9
L3065:
        LD A,$FF                          ; 3065 3e ff
        LD (ship_dx),A                    ; 3067 32 28 82
        RET                               ; 306A c9
L306B:
        LD A,(slowed)                     ; 306B 3a 2d 82
        OR A                              ; 306E b7
        JP nz,L3078                       ; 306F c2 78 30
        LD A,$02                          ; 3072 3e 02
        LD (ship_dx),A                    ; 3074 32 28 82
        RET                               ; 3077 c9
L3078:
        LD A,$01                          ; 3078 3e 01
        LD (ship_dx),A                    ; 307A 32 28 82
        RET                               ; 307D c9

; Docking: left/right change velocity, not position
dock_steer:
        NOP                               ; 307E 00
        LD A,(stage_time_hi)              ; 307F 3a 26 82
        CP $02                            ; 3082 fe 02
        RET c                             ; 3084 d8
        XOR A                             ; 3085 af
        LD (ship_dx),A                    ; 3086 32 28 82
        LD A,(controls)                   ; 3089 3a 2e 82
        AND $04                           ; 308C e6 04
        JP z,L30A1                        ; 308E ca a1 30
        LD A,(dock_vel_x)                 ; 3091 3a 22 82
        CP $C0                            ; 3094 fe c0
        JP z,L30B6                        ; 3096 ca b6 30
        ADD A,$01                         ; 3099 c6 01
        LD (dock_vel_x),A                 ; 309B 32 22 82
        JP L30B6                          ; 309E c3 b6 30
L30A1:
        LD A,(controls)                   ; 30A1 3a 2e 82
        AND $08                           ; 30A4 e6 08
        JP z,L30B6                        ; 30A6 ca b6 30
        LD A,(dock_vel_x)                 ; 30A9 3a 22 82
        CP $40                            ; 30AC fe 40
        JP z,L30B6                        ; 30AE ca b6 30
        SUB $01                           ; 30B1 d6 01
        LD (dock_vel_x),A                 ; 30B3 32 22 82
L30B6:
        LD A,(dock_wait_x)                ; 30B6 3a 24 82
        AND A                             ; 30B9 a7
        JP z,L30C2                        ; 30BA ca c2 30
        DEC A                             ; 30BD 3d
        LD (dock_wait_x),A                ; 30BE 32 24 82
        RET                               ; 30C1 c9
L30C2:
        LD A,(dock_vel_x)                 ; 30C2 3a 22 82
        AND A                             ; 30C5 a7
        JP p,L30CB                        ; 30C6 f2 cb 30
        CPL                               ; 30C9 2f
        INC A                             ; 30CA 3c
L30CB:
        SUB $40                           ; 30CB d6 40
        RRCA                              ; 30CD 0f
        RRCA                              ; 30CE 0f
        RRCA                              ; 30CF 0f
        RRCA                              ; 30D0 0f
        RRCA                              ; 30D1 0f
        AND $07                           ; 30D2 e6 07
        LD (dock_wait_x),A                ; 30D4 32 24 82
        LD A,(dock_vel_x)                 ; 30D7 3a 22 82
        AND $80                           ; 30DA e6 80
        JP z,L30E5                        ; 30DC ca e5 30
        LD A,$FF                          ; 30DF 3e ff
        LD (ship_dx),A                    ; 30E1 32 28 82
        RET                               ; 30E4 c9
L30E5:
        LD A,$01                          ; 30E5 3e 01
        LD (ship_dx),A                    ; 30E7 32 28 82
        RET                               ; 30EA c9

; Docking: fire = retro rockets
dock_thrust:
        NOP                               ; 30EB 00
        LD A,(stage_time_hi)              ; 30EC 3a 26 82
        CP $02                            ; 30EF fe 02
        RET c                             ; 30F1 d8
        XOR A                             ; 30F2 af
        LD (ship_dy),A                    ; 30F3 32 29 82
        LD A,(controls)                   ; 30F6 3a 2e 82
        AND $10                           ; 30F9 e6 10
        JP z,L310E                        ; 30FB ca 0e 31
        LD A,(dock_vel_y)                 ; 30FE 3a 23 82
        CP $C0                            ; 3101 fe c0
        JP z,L311B                        ; 3103 ca 1b 31
        ADD A,$01                         ; 3106 c6 01
        LD (dock_vel_y),A                 ; 3108 32 23 82
        JP L311B                          ; 310B c3 1b 31
L310E:
        LD A,(dock_vel_y)                 ; 310E 3a 23 82
        CP $40                            ; 3111 fe 40
        JP z,L311B                        ; 3113 ca 1b 31
        SUB $01                           ; 3116 d6 01
        LD (dock_vel_y),A                 ; 3118 32 23 82
L311B:
        LD A,(dock_wait_y)                ; 311B 3a 25 82
        AND A                             ; 311E a7
        JP z,L3127                        ; 311F ca 27 31
        DEC A                             ; 3122 3d
        LD (dock_wait_y),A                ; 3123 32 25 82
        RET                               ; 3126 c9
L3127:
        LD A,(dock_vel_y)                 ; 3127 3a 23 82
        AND A                             ; 312A a7
        JP p,L3130                        ; 312B f2 30 31
        CPL                               ; 312E 2f
        INC A                             ; 312F 3c
L3130:
        SUB $40                           ; 3130 d6 40
        RRCA                              ; 3132 0f
        RRCA                              ; 3133 0f
        RRCA                              ; 3134 0f
        RRCA                              ; 3135 0f
        RRCA                              ; 3136 0f
        AND $07                           ; 3137 e6 07
        LD (dock_wait_y),A                ; 3139 32 25 82
        LD A,(dock_vel_y)                 ; 313C 3a 23 82
        AND $80                           ; 313F e6 80
        JP z,L314A                        ; 3141 ca 4a 31
        LD A,$FF                          ; 3144 3e ff
        LD (ship_dy),A                    ; 3146 32 29 82
        RET                               ; 3149 c9
L314A:
        LD A,$01                          ; 314A 3e 01
        LD (ship_dy),A                    ; 314C 32 29 82
        RET                               ; 314F c9

move_ships:
        NOP                               ; 3150 00
        LD B,$03                          ; 3151 06 03
        LD C,$01                          ; 3153 0e 01
        LD DE,$FFFB                       ; 3155 11 fb ff
        LD IX,ship3                       ; 3158 dd 21 4a 81
L315C:
        LD A,(IX+$00)                     ; 315C dd 7e 00
        CP $01                            ; 315F fe 01
        JP z,L316C                        ; 3161 ca 6c 31
        CP $02                            ; 3164 fe 02
        JP z,L31D1                        ; 3166 ca d1 31
        JP L31DF                          ; 3169 c3 df 31
L316C:
        LD A,(ship_dx)                    ; 316C 3a 28 82
        CP $02                            ; 316F fe 02
        JP z,L3191                        ; 3171 ca 91 31
        CP $01                            ; 3174 fe 01
        JP z,L3191                        ; 3176 ca 91 31
        CP $FE                            ; 3179 fe fe
        JP z,L3186                        ; 317B ca 86 31
        CP $FF                            ; 317E fe ff
        JP z,L3186                        ; 3180 ca 86 31
        JP L31A2                          ; 3183 c3 a2 31
L3186:
        LD A,(ship_cx)                    ; 3186 3a 2b 82
        CP $20                            ; 3189 fe 20
        JP nc,L3199                       ; 318B d2 99 31
        JP L31A2                          ; 318E c3 a2 31
L3191:
        LD A,(ship_cx)                    ; 3191 3a 2b 82
        CP $D8                            ; 3194 fe d8
        JP nc,L31A2                       ; 3196 d2 a2 31
L3199:
        LD A,(ship_dx)                    ; 3199 3a 28 82
        ADD A,(IX+$04)                    ; 319C dd 86 04
        LD (IX+$04),A                     ; 319F dd 77 04
L31A2:
        LD A,(ship_dy)                    ; 31A2 3a 29 82
        CP $01                            ; 31A5 fe 01
        JP z,L31B2                        ; 31A7 ca b2 31
        CP $FF                            ; 31AA fe ff
        JP z,L31BD                        ; 31AC ca bd 31
        JP L31DB                          ; 31AF c3 db 31
L31B2:
        LD A,(ship_cy)                    ; 31B2 3a 2c 82
        CP $F0                            ; 31B5 fe f0
        JP c,L31C5                        ; 31B7 da c5 31
        JP L31DB                          ; 31BA c3 db 31
L31BD:
        LD A,(ship_cy)                    ; 31BD 3a 2c 82
        CP $30                            ; 31C0 fe 30
        JP c,L31DB                        ; 31C2 da db 31
L31C5:
        LD A,(ship_dy)                    ; 31C5 3a 29 82
        ADD A,(IX+$03)                    ; 31C8 dd 86 03
        LD (IX+$03),A                     ; 31CB dd 77 03
        JP L31DB                          ; 31CE c3 db 31
L31D1:
        LD A,(target_dy)                  ; 31D1 3a 2a 82
        LD H,(IX+$03)                     ; 31D4 dd 66 03
        ADD A,H                           ; 31D7 84
        LD (IX+$03),A                     ; 31D8 dd 77 03
L31DB:
        LD A,B                            ; 31DB 78
        CALL draw_ship                    ; 31DC cd 87 34
L31DF:
        ADD IX,DE                         ; 31DF dd 19
        INC C                             ; 31E1 0c
        DEC B                             ; 31E2 05
        JP nz,L315C                       ; 31E3 c2 5c 31
        RET                               ; 31E6 c9

; Guns take turns. Section 1 has one gun, sections 2 and 3 fire pairs. One press = one shot.
fire_button:
        NOP                               ; 31E7 00
        LD A,(controls)                   ; 31E8 3a 2e 82
        AND $10                           ; 31EB e6 10
        JP nz,L31F5                       ; 31ED c2 f5 31
        XOR A                             ; 31F0 af
        LD (fire_held),A                  ; 31F1 32 34 82
        RET                               ; 31F4 c9
L31F5:
        LD A,(fire_held)                  ; 31F5 3a 34 82
        OR A                              ; 31F8 b7
        RET nz                            ; 31F9 c0
        LD A,$01                          ; 31FA 3e 01
        LD (fire_held),A                  ; 31FC 32 34 82
L31FF:
        LD A,(next_gun)                   ; 31FF 3a 72 81
        OR A                              ; 3202 b7
        JP z,L3213                        ; 3203 ca 13 32
        CP $01                            ; 3206 fe 01
        JP z,L3223                        ; 3208 ca 23 32
        CP $02                            ; 320B fe 02
        JP z,L3233                        ; 320D ca 33 32
        JP L3244                          ; 3210 c3 44 32
L3213:
        LD A,(ship1)                      ; 3213 3a 40 81
        CP $01                            ; 3216 fe 01
        JP nz,L3244                       ; 3218 c2 44 32
        LD A,(shots)                      ; 321B 3a 59 81
        AND A                             ; 321E a7
        JP z,fire_gun1                    ; 321F ca 54 32
        RET                               ; 3222 c9
L3223:
        LD A,(ship2)                      ; 3223 3a 45 81
        CP $01                            ; 3226 fe 01
        JP nz,L3244                       ; 3228 c2 44 32
        LD A,(shot2)                      ; 322B 3a 5e 81
        AND A                             ; 322E a7
        JP z,fire_gun2                    ; 322F ca 6a 32
        RET                               ; 3232 c9
L3233:
        LD A,(ship3)                      ; 3233 3a 4a 81
        CP $01                            ; 3236 fe 01
        JP nz,L3244                       ; 3238 c2 44 32
        LD A,(shot4)                      ; 323B 3a 68 81
        AND A                             ; 323E a7
        JP z,fire_gun3                    ; 323F ca 80 32
        RET                               ; 3242 c9
        RET                               ; 3243 c9
L3244:
        LD A,(next_gun)                   ; 3244 3a 72 81
        INC A                             ; 3247 3c
        CP $03                            ; 3248 fe 03
        JP c,L324E                        ; 324A da 4e 32
        XOR A                             ; 324D af
L324E:
        LD (next_gun),A                   ; 324E 32 72 81
        JP L31FF                          ; 3251 c3 ff 31

fire_gun1:
        LD A,$01                          ; 3254 3e 01
        LD (next_gun),A                   ; 3256 32 72 81
        LD A,$00                          ; 3259 3e 00
        CALL play_sfx                     ; 325B cd 32 09
        LD IX,shots                       ; 325E dd 21 59 81
        LD IY,shots                       ; 3262 fd 21 59 81
        CALL L3296                        ; 3266 cd 96 32
        RET                               ; 3269 c9

fire_gun2:
        LD A,$02                          ; 326A 3e 02
        LD (next_gun),A                   ; 326C 32 72 81
        LD A,$00                          ; 326F 3e 00
        CALL play_sfx                     ; 3271 cd 32 09
        LD IX,shot2                       ; 3274 dd 21 5e 81
        LD IY,shot3                       ; 3278 fd 21 63 81
        CALL L32AD                        ; 327C cd ad 32
        RET                               ; 327F c9

fire_gun3:
        LD A,$00                          ; 3280 3e 00
        LD (next_gun),A                   ; 3282 32 72 81
        LD A,$00                          ; 3285 3e 00
        CALL play_sfx                     ; 3287 cd 32 09
        LD IX,shot4                       ; 328A dd 21 68 81
        LD IY,shot5                       ; 328E fd 21 6d 81
        CALL L32C6                        ; 3292 cd c6 32
        RET                               ; 3295 c9

L3296:
        NOP                               ; 3296 00
        LD A,(ship1_y)                    ; 3297 3a 43 81
        SUB $01                           ; 329A d6 01
        LD (shot_y),A                     ; 329C 32 35 82
        LD A,(ship1_x)                    ; 329F 3a 44 81
        ADD A,$08                         ; 32A2 c6 08
        LD (shot_x1),A                    ; 32A4 32 36 82
        LD (shot_x2),A                    ; 32A7 32 37 82
        JP L32DF                          ; 32AA c3 df 32

L32AD:
        NOP                               ; 32AD 00
        LD A,(ship2_y)                    ; 32AE 3a 48 81
        ADD A,$03                         ; 32B1 c6 03
        LD (shot_y),A                     ; 32B3 32 35 82
        LD A,(ship2_x)                    ; 32B6 3a 49 81
        ADD A,$08                         ; 32B9 c6 08
        LD (shot_x1),A                    ; 32BB 32 36 82
        ADD A,$10                         ; 32BE c6 10
        LD (shot_x2),A                    ; 32C0 32 37 82
        JP L32DF                          ; 32C3 c3 df 32

L32C6:
        NOP                               ; 32C6 00
        LD A,(ship3_y)                    ; 32C7 3a 4d 81
        ADD A,$04                         ; 32CA c6 04
        LD (shot_y),A                     ; 32CC 32 35 82
        LD A,(ship3_x)                    ; 32CF 3a 4e 81
        ADD A,$04                         ; 32D2 c6 04
        LD (shot_x1),A                    ; 32D4 32 36 82
        ADD A,$18                         ; 32D7 c6 18
        LD (shot_x2),A                    ; 32D9 32 37 82
        JP L32DF                          ; 32DC c3 df 32
L32DF:
        NOP                               ; 32DF 00
        LD (IX+$00),$01                   ; 32E0 dd 36 00 01
        LD (IY+$00),$01                   ; 32E4 fd 36 00 01
        LD A,(shot_y)                     ; 32E8 3a 35 82
        LD (IX+$03),A                     ; 32EB dd 77 03
        LD (IY+$03),A                     ; 32EE fd 77 03
        LD A,(shot_x1)                    ; 32F1 3a 36 82
        LD (IX+$04),A                     ; 32F4 dd 77 04
        LD A,(shot_x2)                    ; 32F7 3a 37 82
        LD (IY+$04),A                     ; 32FA fd 77 04
        RET                               ; 32FD c9

; Player's stick, or the attract-mode autopilot
read_controls:
        NOP                               ; 32FE 00
        LD A,(game_active)                ; 32FF 3a 35 80
        AND A                             ; 3302 a7
        JP z,L331B                        ; 3303 ca 1b 33
        LD A,(cur_player)                 ; 3306 3a 40 80
        AND A                             ; 3309 a7
        JP nz,L3313                       ; 330A c2 13 33
        LD A,(IN0_BANK0)                  ; 330D 3a 00 a0
        JP L3316                          ; 3310 c3 16 33
L3313:
        LD A,(IN1_HUM0)                   ; 3313 3a 00 a8
L3316:
        NOP                               ; 3316 00
        LD (controls),A                   ; 3317 32 2e 82
        RET                               ; 331A c9
; The demo advances controls during launch too. At docking count $0300
; the steering logic can steer to centre. See the 16 bytes at $335A.
L331B:
        LD A,(stage_time_hi)              ; 331B 3a 26 82
        CP $03                            ; 331E fe 03
        JP c,L332B                        ; 3320 da 2b 33
        LD A,(stage_kind)                 ; 3323 3a 3b 82
        CP $03                            ; 3326 fe 03
        JP z,L3346                        ; 3328 ca 46 33
L332B:
        LD A,(stage_time_lo)              ; 332B 3a 27 82
        AND $0F                           ; 332E e6 0f
        RET nz                            ; 3330 c0
        LD A,(demo_idx)                   ; 3331 3a 2f 82
        INC A                             ; 3334 3c
        AND $0F                           ; 3335 e6 0f
        LD (demo_idx),A                   ; 3337 32 2f 82
        LD C,A                            ; 333A 4f
        LD B,$00                          ; 333B 06 00
        LD HL,demo_moves                  ; 333D 21 5a 33
        ADD HL,BC                         ; 3340 09
        LD A,(HL)                         ; 3341 7e
        LD (controls),A                   ; 3342 32 2e 82
        RET                               ; 3345 c9
L3346:
        LD A,(ship_cx)                    ; 3346 3a 2b 82
        SUB $81                           ; 3349 d6 81
        JP c,L3354                        ; 334B da 54 33
        LD A,$04                          ; 334E 3e 04
        LD (controls),A                   ; 3350 32 2e 82
        RET                               ; 3353 c9
L3354:
        LD A,$08                          ; 3354 3e 08
        LD (controls),A                   ; 3356 32 2e 82
        RET                               ; 3359 c9

; Attract mode stick positions
demo_moves:
        DB $14,$08,$14,$04,$18,$08,$14,$08; 335A
        DB $14,$04,$18,$08,$14,$04,$18,$08; 3362

animate_flame:
        NOP                               ; 336A 00
        LD IX,flame                       ; 336B dd 21 4f 81
        LD A,(IX+$00)                     ; 336F dd 7e 00
        OR A                              ; 3372 b7
        RET z                             ; 3373 c8
        LD A,(stage_time_lo)              ; 3374 3a 27 82
        AND $03                           ; 3377 e6 03
        JP nz,L3395                       ; 3379 c2 95 33
        LD A,(IX+$01)                     ; 337C dd 7e 01
        OR A                              ; 337F b7
        JP nz,L3387                       ; 3380 c2 87 33
        LD (IX+$01),$15                   ; 3383 dd 36 01 15
L3387:
        LD A,(IX+$01)                     ; 3387 dd 7e 01
        INC A                             ; 338A 3c
        CP $18                            ; 338B fe 18
        JP nz,L3392                       ; 338D c2 92 33
        LD A,$15                          ; 3390 3e 15
L3392:
        LD (IX+$01),A                     ; 3392 dd 77 01
L3395:
        LD IY,ship1                       ; 3395 fd 21 40 81
        LD A,(IY+$00)                     ; 3399 fd 7e 00
        OR A                              ; 339C b7
        JP z,L33B3                        ; 339D ca b3 33
        CP $03                            ; 33A0 fe 03
        JP z,L33B3                        ; 33A2 ca b3 33
        LD A,(IY+$04)                     ; 33A5 fd 7e 04
        LD (IX+$04),A                     ; 33A8 dd 77 04
        LD A,(IY+$03)                     ; 33AB fd 7e 03
        ADD A,$10                         ; 33AE c6 10
        LD (IX+$03),A                     ; 33B0 dd 77 03
L33B3:
        LD IY,ship2                       ; 33B3 fd 21 45 81
        LD A,(IY+$00)                     ; 33B7 fd 7e 00
        OR A                              ; 33BA b7
        JP z,L33D3                        ; 33BB ca d3 33
        CP $03                            ; 33BE fe 03
        JP z,L33D3                        ; 33C0 ca d3 33
        LD A,(IY+$04)                     ; 33C3 fd 7e 04
        ADD A,$08                         ; 33C6 c6 08
        LD (IX+$04),A                     ; 33C8 dd 77 04
        LD A,(IY+$03)                     ; 33CB fd 7e 03
        ADD A,$10                         ; 33CE c6 10
        LD (IX+$03),A                     ; 33D0 dd 77 03
L33D3:
        LD IY,ship3                       ; 33D3 fd 21 4a 81
        LD A,(IY+$00)                     ; 33D7 fd 7e 00
        OR A                              ; 33DA b7
        JP z,L33F3                        ; 33DB ca f3 33
        CP $03                            ; 33DE fe 03
        JP z,L33F3                        ; 33E0 ca f3 33
        LD A,(IY+$04)                     ; 33E3 fd 7e 04
        ADD A,$08                         ; 33E6 c6 08
        LD (IX+$04),A                     ; 33E8 dd 77 04
        LD A,(IY+$03)                     ; 33EB fd 7e 03
        ADD A,$10                         ; 33EE c6 10
        LD (IX+$03),A                     ; 33F0 dd 77 03
L33F3:
        CALL draw_flame                   ; 33F3 cd de 35
        RET                               ; 33F6 c9

move_shots:
        NOP                               ; 33F7 00
        LD H,$05                          ; 33F8 26 05
        LD L,$01                          ; 33FA 2e 01
        LD IX,shots                       ; 33FC dd 21 59 81
L3400:
        LD A,(IX+$00)                     ; 3400 dd 7e 00
        OR A                              ; 3403 b7
        JP z,L3420                        ; 3404 ca 20 34
        LD A,(IX+$03)                     ; 3407 dd 7e 03
        SUB $04                           ; 340A d6 04
        LD (IX+$03),A                     ; 340C dd 77 03
        CP $04                            ; 340F fe 04
        JP nc,L341C                       ; 3411 d2 1c 34
        LD (IX+$00),$00                   ; 3414 dd 36 00 00
        LD (IX+$04),$00                   ; 3418 dd 36 04 00
L341C:
        LD A,L                            ; 341C 7d
        CALL draw_shot                    ; 341D cd 2b 34
L3420:
        LD DE,$0005                       ; 3420 11 05 00
        ADD IX,DE                         ; 3423 dd 19
        INC L                             ; 3425 2c
        DEC H                             ; 3426 25
        JP nz,L3400                       ; 3427 c2 00 34
        RET                               ; 342A c9

draw_shot:
        NOP                               ; 342B 00
        DEC A                             ; 342C 3d
        LD B,A                            ; 342D 47
        LD IX,shots                       ; 342E dd 21 59 81
        OR A                              ; 3432 b7
        JP z,L343F                        ; 3433 ca 3f 34
        LD DE,$0005                       ; 3436 11 05 00
L3439:
        ADD IX,DE                         ; 3439 dd 19
        DEC A                             ; 343B 3d
        JP nz,L3439                       ; 343C c2 39 34
L343F:
        LD A,B                            ; 343F 78
        LD IY,BULLETS                     ; 3440 fd 21 60 98
        RLCA                              ; 3444 07
        RLCA                              ; 3445 07
        AND $FC                           ; 3446 e6 fc
        LD E,A                            ; 3448 5f
        LD D,$00                          ; 3449 16 00
        ADD IY,DE                         ; 344B fd 19
        LD A,(IX+$04)                     ; 344D dd 7e 04
        LD (IY+$01),A                     ; 3450 fd 77 01
        LD A,(dip_cocktail)               ; 3453 3a 3c 80
        OR A                              ; 3456 b7
        JP z,L3461                        ; 3457 ca 61 34
        LD A,(cur_player)                 ; 345A 3a 40 80
        OR A                              ; 345D b7
        JP nz,L346B                       ; 345E c2 6b 34
L3461:
        LD A,(IX+$03)                     ; 3461 dd 7e 03
        CPL                               ; 3464 2f
        LD (IY+$03),A                     ; 3465 fd 77 03
        JP L3471                          ; 3468 c3 71 34
L346B:
        LD A,(IX+$03)                     ; 346B dd 7e 03
        LD (IY+$03),A                     ; 346E fd 77 03
L3471:
        LD A,(IX+$04)                     ; 3471 dd 7e 04
        OR A                              ; 3474 b7
        JP nz,L347C                       ; 3475 c2 7c 34
        LD (IX+$00),$00                   ; 3478 dd 36 00 00
L347C:
        LD A,(IY+$03)                     ; 347C fd 7e 03
        CP $F8                            ; 347F fe f8
        RET c                             ; 3481 d8
        LD (IX+$04),$00                   ; 3482 dd 36 04 00
        RET                               ; 3486 c9

; A = section. Uses sprites, or background tiles when ship_as_tiles = $FF
draw_ship:
        NOP                               ; 3487 00
        PUSH AF                           ; 3488 f5
        LD A,(ship_as_tiles)              ; 3489 3a 4d 82
        OR A                              ; 348C b7
        JP z,L3541                        ; 348D ca 41 35
        CP $FF                            ; 3490 fe ff
        JP z,L352D                        ; 3492 ca 2d 35
        POP AF                            ; 3495 f1
        DEC A                             ; 3496 3d
        JP z,L34A2                        ; 3497 ca a2 34
        DEC A                             ; 349A 3d
        JP z,L34BF                        ; 349B ca bf 34
        DEC A                             ; 349E 3d
        JP z,L34F6                        ; 349F ca f6 34
L34A2:
        LD IX,ship1                       ; 34A2 dd 21 40 81
        LD IY,SPRITES                     ; 34A6 fd 21 40 98
        LD A,(IX+$04)                     ; 34AA dd 7e 04
        LD (IY+$00),A                     ; 34AD fd 77 00
        LD (IY+$01),$10                   ; 34B0 fd 36 01 10
        LD (IY+$02),$03                   ; 34B4 fd 36 02 03
        LD A,(IX+$03)                     ; 34B8 dd 7e 03
        LD (IY+$03),A                     ; 34BB fd 77 03
        RET                               ; 34BE c9
L34BF:
        LD IX,ship2                       ; 34BF dd 21 45 81
        LD IY,$9844                       ; 34C3 fd 21 44 98
        LD A,(IX+$04)                     ; 34C7 dd 7e 04
        LD (IY+$00),A                     ; 34CA fd 77 00
        LD (IY+$01),$12                   ; 34CD fd 36 01 12
        LD (IY+$02),$04                   ; 34D1 fd 36 02 04
        LD A,(IX+$03)                     ; 34D5 dd 7e 03
        LD (IY+$03),A                     ; 34D8 fd 77 03
        LD IY,$9848                       ; 34DB fd 21 48 98
        LD A,(IX+$04)                     ; 34DF dd 7e 04
        ADD A,$10                         ; 34E2 c6 10
        LD (IY+$00),A                     ; 34E4 fd 77 00
        LD (IY+$01),$11                   ; 34E7 fd 36 01 11
        LD (IY+$02),$04                   ; 34EB fd 36 02 04
        LD A,(IX+$03)                     ; 34EF dd 7e 03
        LD (IY+$03),A                     ; 34F2 fd 77 03
        RET                               ; 34F5 c9
L34F6:
        LD IX,ship3                       ; 34F6 dd 21 4a 81
        LD IY,$984C                       ; 34FA fd 21 4c 98
        LD A,(IX+$04)                     ; 34FE dd 7e 04
        LD (IY+$00),A                     ; 3501 fd 77 00
        LD (IY+$01),$14                   ; 3504 fd 36 01 14
        LD (IY+$02),$05                   ; 3508 fd 36 02 05
        LD A,(IX+$03)                     ; 350C dd 7e 03
        LD (IY+$03),A                     ; 350F fd 77 03
        LD IY,$9850                       ; 3512 fd 21 50 98
        LD A,(IX+$04)                     ; 3516 dd 7e 04
        ADD A,$10                         ; 3519 c6 10
        LD (IY+$00),A                     ; 351B fd 77 00
        LD (IY+$01),$13                   ; 351E fd 36 01 13
        LD (IY+$02),$05                   ; 3522 fd 36 02 05
        LD A,(IX+$03)                     ; 3526 dd 7e 03
        LD (IY+$03),A                     ; 3529 fd 77 03
        RET                               ; 352C c9
L352D:
        POP AF                            ; 352D f1
        PUSH BC                           ; 352E c5
        PUSH DE                           ; 352F d5
        PUSH HL                           ; 3530 e5
        PUSH IX                           ; 3531 dd e5
        PUSH IY                           ; 3533 fd e5
        DEC A                             ; 3535 3d
        JP z,L3598                        ; 3536 ca 98 35
        DEC A                             ; 3539 3d
        JP z,L35A6                        ; 353A ca a6 35
        DEC A                             ; 353D 3d
        JP z,L35B4                        ; 353E ca b4 35
L3541:
        PUSH BC                           ; 3541 c5
        PUSH DE                           ; 3542 d5
        PUSH HL                           ; 3543 e5
        PUSH IX                           ; 3544 dd e5
        PUSH IY                           ; 3546 fd e5
        LD A,(ship2)                      ; 3548 3a 45 81
        CP $01                            ; 354B fe 01
        JP nz,L355E                       ; 354D c2 5e 35
        LD IX,ship2                       ; 3550 dd 21 45 81
        LD HL,ship2_tiles                 ; 3554 21 cc 35
        LD B,$02                          ; 3557 06 02
        LD C,$04                          ; 3559 0e 04
        CALL draw_tiles                   ; 355B cd 4a 36
L355E:
        LD A,(ship1)                      ; 355E 3a 40 81
        CP $01                            ; 3561 fe 01
        JP nz,L3574                       ; 3563 c2 74 35
        LD IX,ship1                       ; 3566 dd 21 40 81
        LD HL,ship1_tiles                 ; 356A 21 c7 35
        LD B,$02                          ; 356D 06 02
        LD C,$02                          ; 356F 0e 02
        CALL draw_tiles                   ; 3571 cd 4a 36
L3574:
        LD A,(ship3)                      ; 3574 3a 4a 81
        CP $01                            ; 3577 fe 01
        JP nz,L358A                       ; 3579 c2 8a 35
        LD IX,ship3                       ; 357C dd 21 4a 81
        LD HL,ship3_tiles                 ; 3580 21 d5 35
        LD B,$02                          ; 3583 06 02
        LD C,$04                          ; 3585 0e 04
        CALL draw_tiles                   ; 3587 cd 4a 36
L358A:
        LD A,$FF                          ; 358A 3e ff
        LD (ship_as_tiles),A              ; 358C 32 4d 82
        POP IY                            ; 358F fd e1
        POP IX                            ; 3591 dd e1
        POP HL                            ; 3593 e1
        POP DE                            ; 3594 d1
        POP BC                            ; 3595 c1
        POP AF                            ; 3596 f1
        RET                               ; 3597 c9
L3598:
        LD IX,ship1                       ; 3598 dd 21 40 81
        LD B,$01                          ; 359C 06 01
        LD C,$02                          ; 359E 0e 02
        CALL scroll_tiles                 ; 35A0 cd 9d 36
        JP L35BF                          ; 35A3 c3 bf 35
L35A6:
        LD IX,ship2                       ; 35A6 dd 21 45 81
        LD B,$01                          ; 35AA 06 01
        LD C,$04                          ; 35AC 0e 04
        CALL scroll_tiles                 ; 35AE cd 9d 36
        JP L35BF                          ; 35B1 c3 bf 35
L35B4:
        LD IX,ship3                       ; 35B4 dd 21 4a 81
        LD B,$02                          ; 35B8 06 02
        LD C,$04                          ; 35BA 0e 04
        CALL scroll_tiles                 ; 35BC cd 9d 36
L35BF:
        POP IY                            ; 35BF fd e1
        POP IX                            ; 35C1 dd e1
        POP HL                            ; 35C3 e1
        POP DE                            ; 35C4 d1
        POP BC                            ; 35C5 c1
        RET                               ; 35C6 c9

ship1_tiles:
        DB $03,$42,$40,$43,$41            ; 35C7

ship2_tiles:
        DB $04,$4A,$48,$46,$44,$4B,$49,$47; 35CC
        DB $45                            ; 35D4

ship3_tiles:
        DB $05,$52,$50,$4E,$4C,$53,$51,$4F; 35D5
        DB $4D                            ; 35DD

draw_flame:
        NOP                               ; 35DE 00
        LD A,(flame)                      ; 35DF 3a 4f 81
        OR A                              ; 35E2 b7
        RET z                             ; 35E3 c8
        LD A,(ship_as_tiles)              ; 35E4 3a 4d 82
        CP $01                            ; 35E7 fe 01
        JP nz,L360B                       ; 35E9 c2 0b 36
        LD IX,flame                       ; 35EC dd 21 4f 81
        LD IY,$9854                       ; 35F0 fd 21 54 98
        LD A,(IX+$04)                     ; 35F4 dd 7e 04
        LD (IY+$00),A                     ; 35F7 fd 77 00
        LD A,(IX+$01)                     ; 35FA dd 7e 01
        LD (IY+$01),A                     ; 35FD fd 77 01
        LD (IY+$02),$06                   ; 3600 fd 36 02 06
        LD A,(IX+$03)                     ; 3604 dd 7e 03
        LD (IY+$03),A                     ; 3607 fd 77 03
        RET                               ; 360A c9
L360B:
        LD A,(flame_anim)                 ; 360B 3a 50 81
        CP $15                            ; 360E fe 15
        JP z,L361D                        ; 3610 ca 1d 36
        CP $16                            ; 3613 fe 16
        JP z,L3623                        ; 3615 ca 23 36
        CP $17                            ; 3618 fe 17
        JP z,L3629                        ; 361A ca 29 36
L361D:
        LD HL,flame_tiles                 ; 361D 21 3b 36
        JP L362F                          ; 3620 c3 2f 36
L3623:
        LD HL,$3640                       ; 3623 21 40 36
        JP L362F                          ; 3626 c3 2f 36
L3629:
        LD HL,$3645                       ; 3629 21 45 36
        JP L362F                          ; 362C c3 2f 36
L362F:
        LD IX,flame                       ; 362F dd 21 4f 81
        LD B,$02                          ; 3633 06 02
        LD C,$02                          ; 3635 0e 02
        CALL draw_tiles                   ; 3637 cd 4a 36
        RET                               ; 363A c9

flame_tiles:
        DB $06,$56,$54,$57,$55,$06,$5A,$58; 363B
        DB $5B,$59,$06,$5E,$5C,$5F,$5D    ; 3643

draw_tiles:
        NOP                               ; 364A 00
        LD A,(IX+$03)                     ; 364B dd 7e 03
        RRCA                              ; 364E 0f
        RRCA                              ; 364F 0f
        AND $3E                           ; 3650 e6 3e
        LD E,A                            ; 3652 5f
        LD D,$00                          ; 3653 16 00
        LD IY,COLATTR                     ; 3655 fd 21 00 98
        ADD IY,DE                         ; 3659 fd 19
        LD A,(IX+$04)                     ; 365B dd 7e 04
        CPL                               ; 365E 2f
        LD D,A                            ; 365F 57
        LD A,E                            ; 3660 7b
        RRCA                              ; 3661 0f
        AND $1F                           ; 3662 e6 1f
        LD E,A                            ; 3664 5f
        PUSH BC                           ; 3665 c5
L3666:
        LD A,D                            ; 3666 7a
        CPL                               ; 3667 2f
        ADD A,$00                         ; 3668 c6 00
        LD (IY+$00),A                     ; 366A fd 77 00
        LD A,(HL)                         ; 366D 7e
        LD (IY+$01),A                     ; 366E fd 77 01
        INC IY                            ; 3671 fd 23
        INC IY                            ; 3673 fd 23
        DEC B                             ; 3675 05
        JP nz,L3666                       ; 3676 c2 66 36
        POP BC                            ; 3679 c1
        LD IY,$93E0                       ; 367A fd 21 e0 93
        LD D,$00                          ; 367E 16 00
        ADD IY,DE                         ; 3680 fd 19
        LD DE,$FFE0                       ; 3682 11 e0 ff
L3685:
        PUSH IY                           ; 3685 fd e5
        PUSH BC                           ; 3687 c5
L3688:
        INC HL                            ; 3688 23
        LD A,(HL)                         ; 3689 7e
        LD (IY+$00),A                     ; 368A fd 77 00
        ADD IY,DE                         ; 368D fd 19
        DEC C                             ; 368F 0d
        JP nz,L3688                       ; 3690 c2 88 36
        POP BC                            ; 3693 c1
        POP IY                            ; 3694 fd e1
        INC IY                            ; 3696 fd 23
        DEC B                             ; 3698 05
        JP nz,L3685                       ; 3699 c2 85 36
        RET                               ; 369C c9

; Move the ship by scrolling its columns
scroll_tiles:
        NOP                               ; 369D 00
        LD A,B                            ; 369E 78
        CP $01                            ; 369F fe 01
        JP nz,L36AC                       ; 36A1 c2 ac 36
        LD A,(IX+$03)                     ; 36A4 dd 7e 03
        ADD A,$08                         ; 36A7 c6 08
        JP L36AF                          ; 36A9 c3 af 36
L36AC:
        LD A,(IX+$03)                     ; 36AC dd 7e 03
L36AF:
        RRCA                              ; 36AF 0f
        RRCA                              ; 36B0 0f
        AND $3E                           ; 36B1 e6 3e
        LD E,A                            ; 36B3 5f
        LD D,$00                          ; 36B4 16 00
        LD IY,COLATTR                     ; 36B6 fd 21 00 98
        ADD IY,DE                         ; 36BA fd 19
        LD A,(IX+$04)                     ; 36BC dd 7e 04
        CPL                               ; 36BF 2f
        LD D,A                            ; 36C0 57
L36C1:
        LD A,D                            ; 36C1 7a
        CPL                               ; 36C2 2f
        ADD A,$00                         ; 36C3 c6 00
        LD (IY+$00),A                     ; 36C5 fd 77 00
        INC IY                            ; 36C8 fd 23
        INC IY                            ; 36CA fd 23
        DEC B                             ; 36CC 05
        JP nz,L36C1                       ; 36CD c2 c1 36
        RET                               ; 36D0 c9

animate_dock_flame:
        NOP                               ; 36D1 00
        LD A,(stage_kind)                 ; 36D2 3a 3b 82
        CP $03                            ; 36D5 fe 03
        RET nz                            ; 36D7 c0
        LD IX,dock_flame                  ; 36D8 dd 21 54 81
        LD A,(IX+$01)                     ; 36DC dd 7e 01
        OR A                              ; 36DF b7
        JP nz,L36E7                       ; 36E0 c2 e7 36
        LD (IX+$01),$15                   ; 36E3 dd 36 01 15
L36E7:
        LD A,(stage_time_lo)              ; 36E7 3a 27 82
        AND $03                           ; 36EA e6 03
        JP nz,L36FD                       ; 36EC c2 fd 36
        LD A,(IX+$01)                     ; 36EF dd 7e 01
        INC A                             ; 36F2 3c
        CP $18                            ; 36F3 fe 18
        JP nz,L36FA                       ; 36F5 c2 fa 36
        LD A,$15                          ; 36F8 3e 15
L36FA:
        LD (IX+$01),A                     ; 36FA dd 77 01
L36FD:
        LD IY,ship1                       ; 36FD fd 21 40 81
        LD A,(IY+$00)                     ; 3701 fd 7e 00
        CP $01                            ; 3704 fe 01
        JP nz,L3717                       ; 3706 c2 17 37
        LD A,(IY+$04)                     ; 3709 fd 7e 04
        LD (IX+$04),A                     ; 370C dd 77 04
        LD A,(IY+$03)                     ; 370F fd 7e 03
        ADD A,$10                         ; 3712 c6 10
        LD (IX+$03),A                     ; 3714 dd 77 03
L3717:
        LD IY,ship2                       ; 3717 fd 21 45 81
        LD A,(IY+$00)                     ; 371B fd 7e 00
        CP $01                            ; 371E fe 01
        JP nz,L3733                       ; 3720 c2 33 37
        LD A,(IY+$04)                     ; 3723 fd 7e 04
        ADD A,$08                         ; 3726 c6 08
        LD (IX+$04),A                     ; 3728 dd 77 04
        LD A,(IY+$03)                     ; 372B fd 7e 03
        ADD A,$10                         ; 372E c6 10
        LD (IX+$03),A                     ; 3730 dd 77 03
L3733:
        LD IY,ship3                       ; 3733 fd 21 4a 81
        LD A,(IY+$00)                     ; 3737 fd 7e 00
        CP $01                            ; 373A fe 01
        JP nz,L374F                       ; 373C c2 4f 37
        LD A,(IY+$04)                     ; 373F fd 7e 04
        ADD A,$08                         ; 3742 c6 08
        LD (IX+$04),A                     ; 3744 dd 77 04
        LD A,(IY+$03)                     ; 3747 fd 7e 03
        ADD A,$10                         ; 374A c6 10
        LD (IX+$03),A                     ; 374C dd 77 03
L374F:
        CALL draw_dock_flame              ; 374F cd 53 37
        RET                               ; 3752 c9

draw_dock_flame:
        NOP                               ; 3753 00
        LD IX,dock_flame                  ; 3754 dd 21 54 81
        LD IY,$9858                       ; 3758 fd 21 58 98
        LD (IY+$01),$15                   ; 375C fd 36 01 15
        LD A,(IX+$04)                     ; 3760 dd 7e 04
        LD (IY+$00),A                     ; 3763 fd 77 00
        LD A,(controls)                   ; 3766 3a 2e 82
        AND $10                           ; 3769 e6 10
        JP nz,L3775                       ; 376B c2 75 37
        LD (IY+$01),$09                   ; 376E fd 36 01 09
        JP L377E                          ; 3772 c3 7e 37
L3775:
        LD A,(IX+$01)                     ; 3775 dd 7e 01
        LD (IY+$01),A                     ; 3778 fd 77 01
        JP L377E                          ; 377B c3 7e 37
L377E:
        LD (IY+$02),$0C                   ; 377E fd 36 02 0c
        LD A,(IX+$03)                     ; 3782 dd 7e 03
        LD (IY+$03),A                     ; 3785 fd 77 03
        RET                               ; 3788 c9
        DS 119                            ; 3789 unused

; TASK 0. Runs the stage clock and the stage list.
task_director:
        NOP                               ; 3800 00
        CALL run_stage                    ; 3801 cd 27 38
        LD A,(stage_kind)                 ; 3804 3a 3b 82
        CP $04                            ; 3807 fe 04
        JP c,L3824                        ; 3809 da 24 38
        LD A,(aliens_left)                ; 380C 3a 3c 82
        OR A                              ; 380F b7
        JP nz,L3824                       ; 3810 c2 24 38
        LD A,(stage)                      ; 3813 3a 9b 80
        INC A                             ; 3816 3c
        LD (stage),A                      ; 3817 32 9b 80
        XOR A                             ; 381A af
        LD (stage_time_hi),A              ; 381B 32 26 82
        LD (stage_time_lo),A              ; 381E 32 27 82
        CALL activate_aliens              ; 3821 cd 96 39
L3824:
        CALL sys_exit                     ; 3824 cd 10 03

; The slowdown byte is decremented here, outside the steering routine.
; Changing direction cannot cancel it. See $224C for the reload.
run_stage:
        NOP                               ; 3827 00
        CALL find_ship_centre             ; 3828 cd 61 3d
        LD A,(slowed)                     ; 382B 3a 2d 82
        OR A                              ; 382E b7
        JP z,L3836                        ; 382F ca 36 38
        DEC A                             ; 3832 3d
        LD (slowed),A                     ; 3833 32 2d 82
L3836:
        NOP                               ; 3836 00
        LD A,(stage_time_hi)              ; 3837 3a 26 82
        LD HL,stage_time_lo               ; 383A 21 27 82
        OR (HL)                           ; 383D b6
        JP nz,L389A                       ; 383E c2 9a 38
        LD HL,stage_list                  ; 3841 21 fe 38
        LD A,(game_active)                ; 3844 3a 35 80
        OR A                              ; 3847 b7
        JP nz,L384E                       ; 3848 c2 4e 38
        LD HL,stage_list_demo             ; 384B 21 1a 39
L384E:
        LD A,(stage)                      ; 384E 3a 9b 80
        AND $0F                           ; 3851 e6 0f
        DEC A                             ; 3853 3d
        RLCA                              ; 3854 07
        AND $FE                           ; 3855 e6 fe
        LD C,A                            ; 3857 4f
        LD B,$00                          ; 3858 06 00
        ADD HL,BC                         ; 385A 09
        LD A,(HL)                         ; 385B 7e
        LD (stage_kind),A                 ; 385C 32 3b 82
        SUB $04                           ; 385F d6 04
        LD (alien_type),A                 ; 3861 32 3a 82
        INC HL                            ; 3864 23
        LD A,(HL)                         ; 3865 7e
        LD (alien_colour),A               ; 3866 32 3f 82
        LD (diver_colour),A               ; 3869 32 40 82
        XOR A                             ; 386C af
        LD (divers),A                     ; 386D 32 3e 82
        LD A,(stage)                      ; 3870 3a 9b 80
        RRCA                              ; 3873 0f
        RRCA                              ; 3874 0f
        RRCA                              ; 3875 0f
        RRCA                              ; 3876 0f
        AND $0F                           ; 3877 e6 0f
        ADD A,$01                         ; 3879 c6 01
        LD (max_divers),A                 ; 387B 32 3d 82
        LD HL,alien_gfx_bank              ; 387E 21 2e 39
        LD A,(alien_type)                 ; 3881 3a 3a 82
        RLCA                              ; 3884 07
        RLCA                              ; 3885 07
        AND $FC                           ; 3886 e6 fc
        LD C,A                            ; 3888 4f
        LD B,$00                          ; 3889 06 00
        ADD HL,BC                         ; 388B 09
        LD A,(HL)                         ; 388C 7e
        LD (IN0_BANK0),A                  ; 388D 32 00 a0
        INC HL                            ; 3890 23
        LD A,(HL)                         ; 3891 7e
        LD (BANK1),A                      ; 3892 32 01 a0
        INC HL                            ; 3895 23
        LD A,(HL)                         ; 3896 7e
        LD (BANK_EN),A                    ; 3897 32 02 a0
L389A:
        LD A,(stage_kind)                 ; 389A 3a 3b 82
        DEC A                             ; 389D 3d
        JP z,L38AD                        ; 389E ca ad 38
        DEC A                             ; 38A1 3d
        JP z,L38B3                        ; 38A2 ca b3 38
        DEC A                             ; 38A5 3d
        JP z,L38B9                        ; 38A6 ca b9 38
        NOP                               ; 38A9 00
        JP L38BF                          ; 38AA c3 bf 38
L38AD:
        CALL stage_launch                 ; 38AD cd 00 3a
        JP L38F2                          ; 38B0 c3 f2 38
L38B3:
        CALL stage_far_out                ; 38B3 cd 11 3b
        JP L38F2                          ; 38B6 c3 f2 38
L38B9:
        CALL stage_docking                ; 38B9 cd e0 3b
        JP L38F2                          ; 38BC c3 f2 38
L38BF:
        NOP                               ; 38BF 00
        LD A,(stage_time_lo)              ; 38C0 3a 27 82
        LD HL,stage_time_hi               ; 38C3 21 26 82
        OR (HL)                           ; 38C6 b6
        JP nz,L38F2                       ; 38C7 c2 f2 38
        LD A,$01                          ; 38CA 3e 01
        LD (flame),A                      ; 38CC 32 4f 81
        LD C,$00                          ; 38CF 0e 00
        LD HL,aliens                      ; 38D1 21 82 81
        LD B,$08                          ; 38D4 06 08
        LD DE,$0014                       ; 38D6 11 14 00
L38D9:
        LD A,(HL)                         ; 38D9 7e
        OR A                              ; 38DA b7
        JP z,L38DF                        ; 38DB ca df 38
        INC C                             ; 38DE 0c
L38DF:
        ADD HL,DE                         ; 38DF 19
        DEC B                             ; 38E0 05
        JP nz,L38D9                       ; 38E1 c2 d9 38
        LD A,C                            ; 38E4 79
        LD (aliens_left),A                ; 38E5 32 3c 82
        CALL reset_aliens                 ; 38E8 cd 81 39
        XOR A                             ; 38EB af
        LD (ship_as_tiles),A              ; 38EC 32 4d 82
        CALL clear_sprites32              ; 38EF cd 5a 39
L38F2:
        LD HL,stage_time_lo               ; 38F2 21 27 82
        INC (HL)                          ; 38F5 34
        LD A,(HL)                         ; 38F6 7e
        OR A                              ; 38F7 b7
        JP nz,L38FD                       ; 38F8 c2 fd 38
        DEC HL                            ; 38FB 2b
        INC (HL)                          ; 38FC 34
L38FD:
        RET                               ; 38FD c9

; (kind, colour) x 14. kind: 1 launch  2 warp to next round  3 docking  4-8 alien type 0-4
; Low nibble indexes records. Combat kinds 4..8 select alien types 0..4.
; The order of combat types is 0,2,1,3,4 with two colours per type.
stage_list:
        DB $01,$00                        ; 38FE
        DB $04,$03                        ; 3900
        DB $04,$05                        ; 3902
        DB $06,$00                        ; 3904
        DB $06,$02                        ; 3906
        DB $03,$00                        ; 3908
        DB $05,$00                        ; 390A
        DB $05,$02                        ; 390C
        DB $07,$03                        ; 390E
        DB $07,$05                        ; 3910
        DB $03,$00                        ; 3912
        DB $08,$00                        ; 3914
        DB $08,$02                        ; 3916
        DB $02,$00                        ; 3918

; Order used in attract mode
; This separate sequence enters docking directly after launch.
; CAPTURE Corresponding score tables were 5890 refreshes apart.
; PORT game/attract.py adds held refreshes for busy waits. The Z80
; contains no table of captured frames or pre-rendered flight positions.
stage_list_demo:
        DB $01,$00                        ; 391A
        DB $03,$00                        ; 391C
        DB $06,$02                        ; 391E
        DB $05,$02                        ; 3920
        DB $03,$00                        ; 3922
        DB $04,$05                        ; 3924
        DB $03,$00                        ; 3926
        DB $08,$00                        ; 3928
        DB $07,$03                        ; 392A
        DB $02,$00                        ; 392C

; Graphics bank for each alien type (bank0, bank1, enable, 0)
alien_gfx_bank:
        DB $00,$00,$00,$00                ; 392E
        DB $00,$00,$01,$00                ; 3932
        DB $01,$00,$01,$00                ; 3936
        DB $00,$01,$01,$00                ; 393A
        DB $01,$01,$01,$00                ; 393E

clear_playfield:
        NOP                               ; 3942 00
        LD HL,VRAM                        ; 3943 21 00 90
        LD B,$20                          ; 3946 06 20
L3948:
        LD C,$1C                          ; 3948 0e 1c
        INC HL                            ; 394A 23
        INC HL                            ; 394B 23
        INC HL                            ; 394C 23
L394D:
        LD (HL),$24                       ; 394D 36 24
        INC HL                            ; 394F 23
        DEC C                             ; 3950 0d
        JP nz,L394D                       ; 3951 c2 4d 39
        INC HL                            ; 3954 23
        DEC B                             ; 3955 05
        JP nz,L3948                       ; 3956 c2 48 39
        RET                               ; 3959 c9

clear_sprites32:
        NOP                               ; 395A 00
        LD HL,SPRITES                     ; 395B 21 40 98
        LD B,$20                          ; 395E 06 20
L3960:
        LD (HL),$00                       ; 3960 36 00
        INC HL                            ; 3962 23
        DEC B                             ; 3963 05
        JP nz,L3960                       ; 3964 c2 60 39
        RET                               ; 3967 c9

clear_middle:
        NOP                               ; 3968 00
        LD HL,VRAM                        ; 3969 21 00 90
        LD B,$20                          ; 396C 06 20
        LD DE,$0019                       ; 396E 11 19 00
L3971:
        LD C,$06                          ; 3971 0e 06
        ADD HL,DE                         ; 3973 19
L3974:
        LD (HL),$24                       ; 3974 36 24
        INC HL                            ; 3976 23
        DEC C                             ; 3977 0d
        JP nz,L3974                       ; 3978 c2 74 39
        INC HL                            ; 397B 23
        DEC B                             ; 397C 05
        JP nz,L3971                       ; 397D c2 71 39
        RET                               ; 3980 c9

reset_aliens:
        NOP                               ; 3981 00
        LD HL,aliens                      ; 3982 21 82 81
        LD B,$08                          ; 3985 06 08
L3987:
        LD C,$13                          ; 3987 0e 13
        INC HL                            ; 3989 23
L398A:
        LD (HL),$00                       ; 398A 36 00
        INC HL                            ; 398C 23
        DEC C                             ; 398D 0d
        JP nz,L398A                       ; 398E c2 8a 39
        DEC B                             ; 3991 05
        JP nz,L3987                       ; 3992 c2 87 39
        RET                               ; 3995 c9

; All 8 on
activate_aliens:
        NOP                               ; 3996 00
        LD HL,aliens                      ; 3997 21 82 81
        LD B,$08                          ; 399A 06 08
L399C:
        LD C,$13                          ; 399C 0e 13
        LD (HL),$01                       ; 399E 36 01
        INC HL                            ; 39A0 23
L39A1:
        LD (HL),$00                       ; 39A1 36 00
        INC HL                            ; 39A3 23
        DEC C                             ; 39A4 0d
        JP nz,L39A1                       ; 39A5 c2 a1 39
        DEC B                             ; 39A8 05
        JP nz,L399C                       ; 39A9 c2 9c 39
        RET                               ; 39AC c9

; A = stage time / 8, used as the step number in the scripts below
stage_phase:
        NOP                               ; 39AD 00
        LD A,(stage_time_lo)              ; 39AE 3a 27 82
        RRCA                              ; 39B1 0f
        RRCA                              ; 39B2 0f
        RRCA                              ; 39B3 0f
        AND $1F                           ; 39B4 e6 1f
        LD B,A                            ; 39B6 47
        LD A,(stage_time_hi)              ; 39B7 3a 26 82
        RLCA                              ; 39BA 07
        RLCA                              ; 39BB 07
        RLCA                              ; 39BC 07
        RLCA                              ; 39BD 07
        RLCA                              ; 39BE 07
        AND $E0                           ; 39BF e6 e0
        OR B                              ; 39C1 b0
        RET                               ; 39C2 c9

; First ship section in state B -> state C (1, 2, 3)
set_ship_state:
        NOP                               ; 39C3 00
        LD A,(ship1)                      ; 39C4 3a 40 81
        CP B                              ; 39C7 b8
        JP nz,L39D0                       ; 39C8 c2 d0 39
        LD A,C                            ; 39CB 79
        LD (ship1),A                      ; 39CC 32 40 81
        RET                               ; 39CF c9
L39D0:
        LD A,(ship2)                      ; 39D0 3a 45 81
        CP B                              ; 39D3 b8
        JP nz,L39DC                       ; 39D4 c2 dc 39
        LD A,C                            ; 39D7 79
        LD (ship2),A                      ; 39D8 32 45 81
        RET                               ; 39DB c9
L39DC:
        LD A,(ship3)                      ; 39DC 3a 4a 81
        CP B                              ; 39DF b8
        RET nz                            ; 39E0 c0
        LD A,C                            ; 39E1 79
        LD (ship3),A                      ; 39E2 32 4a 81
        RET                               ; 39E5 c9

; Same, searching 3, 2, 1
set_ship_state_rev:
        NOP                               ; 39E6 00
        LD A,(ship3)                      ; 39E7 3a 4a 81
        CP B                              ; 39EA b8
        JP nz,L39F3                       ; 39EB c2 f3 39
        LD A,C                            ; 39EE 79
        LD (ship3),A                      ; 39EF 32 4a 81
        RET                               ; 39F2 c9
L39F3:
        LD A,(ship2)                      ; 39F3 3a 45 81
        CP B                              ; 39F6 b8
        JP nz,L39FF                       ; 39F7 c2 ff 39
        LD A,C                            ; 39FA 79
        LD (ship2),A                      ; 39FB 32 45 81
        RET                               ; 39FE c9
L39FF:
        RET                               ; 39FF c9

; Script: three-part rocket appears, stages separate
stage_launch:
        NOP                               ; 3A00 00
        LD A,(stage_time_lo)              ; 3A01 3a 27 82
        AND $07                           ; 3A04 e6 07
        RET nz                            ; 3A06 c0
        CALL stage_phase                  ; 3A07 cd ad 39
        OR A                              ; 3A0A b7
        JP z,L3A41                        ; 3A0B ca 41 3a
        CP $01                            ; 3A0E fe 01
        JP z,L3A6F                        ; 3A10 ca 6f 3a
        CP $03                            ; 3A13 fe 03
        JP z,L3A82                        ; 3A15 ca 82 3a
        CP $04                            ; 3A18 fe 04
        JP z,L3A8F                        ; 3A1A ca 8f 3a
        CP $05                            ; 3A1D fe 05
        JP z,L3A9C                        ; 3A1F ca 9c 3a
        CP $07                            ; 3A22 fe 07
        JP z,L3AA4                        ; 3A24 ca a4 3a
        CP $14                            ; 3A27 fe 14
        JP z,L3AAF                        ; 3A29 ca af 3a
        CP $23                            ; 3A2C fe 23
        JP z,L3AC8                        ; 3A2E ca c8 3a
        CP $24                            ; 3A31 fe 24
        JP z,L3ADA                        ; 3A33 ca da 3a
        CP $25                            ; 3A36 fe 25
        JP z,L3AE7                        ; 3A38 ca e7 3a
        CP $2F                            ; 3A3B fe 2f
        JP z,L3AF9                        ; 3A3D ca f9 3a
        RET                               ; 3A40 c9
; Section I starts at Y=8, II and III at zero. Upward scrolling wraps.
; CAPTURE A fragment crossed the name on frames 656..662, leaving the
; score digits intact. PORT Clip sprites to portrait rows 17 and below.
L3A41:
        CALL clear_playfield              ; 3A41 cd 42 39
        CALL clear_sprites32              ; 3A44 cd 5a 39
        LD A,$0A                          ; 3A47 3e 0a
        CALL play_tune                    ; 3A49 cd 92 08
        LD A,$08                          ; 3A4C 3e 08
        LD (ship1_y),A                    ; 3A4E 32 43 81
        LD A,$00                          ; 3A51 3e 00
        LD (ship2_y),A                    ; 3A53 32 48 81
        LD (ship3_y),A                    ; 3A56 32 4d 81
        LD A,$78                          ; 3A59 3e 78
        LD (ship1_x),A                    ; 3A5B 32 44 81
        LD A,$70                          ; 3A5E 3e 70
        LD (ship2_x),A                    ; 3A60 32 49 81
        LD (ship3_x),A                    ; 3A63 32 4e 81
        LD A,$01                          ; 3A66 3e 01
        LD (ship_as_tiles),A              ; 3A68 32 4d 82
        CALL clear_middle                 ; 3A6B cd 68 39
        RET                               ; 3A6E c9
L3A6F:
        LD A,$FF                          ; 3A6F 3e ff
        LD (target_dy),A                  ; 3A71 32 2a 82
        LD A,(ship1)                      ; 3A74 3a 40 81
        CP $03                            ; 3A77 fe 03
        RET nz                            ; 3A79 c0
        LD B,$03                          ; 3A7A 06 03
        LD C,$02                          ; 3A7C 0e 02
        CALL set_ship_state               ; 3A7E cd c3 39
        RET                               ; 3A81 c9
L3A82:
        LD A,(ship2)                      ; 3A82 3a 45 81
        OR A                              ; 3A85 b7
        RET z                             ; 3A86 c8
        LD B,$03                          ; 3A87 06 03
        LD C,$02                          ; 3A89 0e 02
        CALL set_ship_state               ; 3A8B cd c3 39
        RET                               ; 3A8E c9
L3A8F:
        LD A,(ship2)                      ; 3A8F 3a 45 81
        OR A                              ; 3A92 b7
        RET nz                            ; 3A93 c0
        LD B,$03                          ; 3A94 06 03
        LD C,$02                          ; 3A96 0e 02
        CALL set_ship_state               ; 3A98 cd c3 39
        RET                               ; 3A9B c9
L3A9C:
        LD B,$03                          ; 3A9C 06 03
        LD C,$02                          ; 3A9E 0e 02
        CALL set_ship_state               ; 3AA0 cd c3 39
        RET                               ; 3AA3 c9
L3AA4:
        LD A,$01                          ; 3AA4 3e 01
        LD (flame),A                      ; 3AA6 32 4f 81
        LD A,$15                          ; 3AA9 3e 15
        LD (flame_anim),A                 ; 3AAB 32 50 81
        RET                               ; 3AAE c9
L3AAF:
        LD A,$00                          ; 3AAF 3e 00
        LD (ship_dy),A                    ; 3AB1 32 29 82
        LD B,$02                          ; 3AB4 06 02
        LD C,$01                          ; 3AB6 0e 01
        CALL set_ship_state               ; 3AB8 cd c3 39
        LD A,$01                          ; 3ABB 3e 01
        LD (target_dy),A                  ; 3ABD 32 2a 82
        XOR A                             ; 3AC0 af
        LD (flame),A                      ; 3AC1 32 4f 81
        CALL clear_sprites32              ; 3AC4 cd 5a 39
        RET                               ; 3AC7 c9
L3AC8:
        LD A,(ship2)                      ; 3AC8 3a 45 81
        OR A                              ; 3ACB b7
        RET z                             ; 3ACC c8
        LD A,(ship3)                      ; 3ACD 3a 4a 81
        OR A                              ; 3AD0 b7
        RET z                             ; 3AD1 c8
        LD B,$02                          ; 3AD2 06 02
        LD C,$03                          ; 3AD4 0e 03
        CALL set_ship_state_rev           ; 3AD6 cd e6 39
        RET                               ; 3AD9 c9
L3ADA:
        LD A,(ship2)                      ; 3ADA 3a 45 81
        OR A                              ; 3ADD b7
        RET nz                            ; 3ADE c0
        LD B,$02                          ; 3ADF 06 02
        LD C,$03                          ; 3AE1 0e 03
        CALL set_ship_state_rev           ; 3AE3 cd e6 39
        RET                               ; 3AE6 c9
L3AE7:
        LD A,$01                          ; 3AE7 3e 01
        LD (ship_dy),A                    ; 3AE9 32 29 82
        LD A,$00                          ; 3AEC 3e 00
        LD (target_dy),A                  ; 3AEE 32 2a 82
        LD B,$02                          ; 3AF1 06 02
        LD C,$03                          ; 3AF3 0e 03
        CALL set_ship_state               ; 3AF5 cd c3 39
        RET                               ; 3AF8 c9
L3AF9:
        XOR A                             ; 3AF9 af
        LD (ship_dy),A                    ; 3AFA 32 29 82
        LD A,(stage_resume)               ; 3AFD 3a 9c 80
        LD (stage),A                      ; 3B00 32 9b 80
        LD HL,stage_time_hi               ; 3B03 21 26 82
        LD (HL),$FF                       ; 3B06 36 ff
        INC HL                            ; 3B08 23
        LD (HL),$FF                       ; 3B09 36 ff
        LD A,$01                          ; 3B0B 3e 01
        LD (flame),A                      ; 3B0D 32 4f 81
        RET                               ; 3B10 c9

; Script: end of round, "FAR OUT !"
stage_far_out:
        NOP                               ; 3B11 00
        LD A,(stage_time_lo)              ; 3B12 3a 27 82
        AND $07                           ; 3B15 e6 07
        RET nz                            ; 3B17 c0
        CALL stage_phase                  ; 3B18 cd ad 39
        OR A                              ; 3B1B b7
        JP z,L3B2A                        ; 3B1C ca 2a 3b
        CP $01                            ; 3B1F fe 01
        JP z,L3B4C                        ; 3B21 ca 4c 3b
        CP $14                            ; 3B24 fe 14
        JP z,L3B53                        ; 3B26 ca 53 3b
        RET                               ; 3B29 c9
L3B2A:
        LD A,$01                          ; 3B2A 3e 01
        LD (ship_as_tiles),A              ; 3B2C 32 4d 82
        XOR A                             ; 3B2F af
        LD (ship_dx),A                    ; 3B30 32 28 82
        LD (ship_dy),A                    ; 3B33 32 29 82
        CALL clear_bullets                ; 3B36 cd 50 29
        LD A,$80                          ; 3B39 3e 80
        CALL sys_wait                     ; 3B3B cd b2 02
        CALL clear_middle                 ; 3B3E cd 68 39
        LD A,$0D                          ; 3B41 3e 0d
        CALL play_tune                    ; 3B43 cd 92 08
        LD A,$FF                          ; 3B46 3e ff
        LD (ship_dy),A                    ; 3B48 32 29 82
        RET                               ; 3B4B c9
L3B4C:
        LD DE,msg_far_out                 ; 3B4C 11 cf 3b
        CALL print_text                   ; 3B4F cd 80 09
        RET                               ; 3B52 c9
L3B53:
        LD A,(ship1)                      ; 3B53 3a 40 81
        CP $01                            ; 3B56 fe 01
        JP nz,L3B60                       ; 3B58 c2 60 3b
        LD A,$03                          ; 3B5B 3e 03
        LD (ship1),A                      ; 3B5D 32 40 81
L3B60:
        LD A,(ship2)                      ; 3B60 3a 45 81
        CP $01                            ; 3B63 fe 01
        JP nz,L3B6D                       ; 3B65 c2 6d 3b
        LD A,$03                          ; 3B68 3e 03
        LD (ship2),A                      ; 3B6A 32 45 81
L3B6D:
        XOR A                             ; 3B6D af
        LD (ship_dy),A                    ; 3B6E 32 29 82
        LD A,$0E                          ; 3B71 3e 0e
        CALL clear_line                   ; 3B73 cd c3 2a
        LD A,(ship3)                      ; 3B76 3a 4a 81
        CP $01                            ; 3B79 fe 01
        JP nz,L3B83                       ; 3B7B c2 83 3b
        LD A,$03                          ; 3B7E 3e 03
        LD (ship3),A                      ; 3B80 32 4a 81
L3B83:
        LD A,$01                          ; 3B83 3e 01
        LD (exclusive),A                  ; 3B85 32 04 80
        XOR A                             ; 3B88 af
        LD (shots),A                      ; 3B89 32 59 81
        LD (shot2),A                      ; 3B8C 32 5e 81
        LD (shot3),A                      ; 3B8F 32 63 81
        LD (shot4),A                      ; 3B92 32 68 81
        LD (shot5),A                      ; 3B95 32 6d 81
        CALL clear_bullets                ; 3B98 cd 50 29
        CALL clear_sprites32              ; 3B9B cd 5a 39
        LD A,$FF                          ; 3B9E 3e ff
        CALL sys_wait                     ; 3BA0 cd b2 02
        LD A,$FF                          ; 3BA3 3e ff
        CALL sys_wait                     ; 3BA5 cd b2 02
        XOR A                             ; 3BA8 af
        LD (ship_dx),A                    ; 3BA9 32 28 82
        LD (ship_dy),A                    ; 3BAC 32 29 82
        LD (flame),A                      ; 3BAF 32 4f 81
        LD A,(stage)                      ; 3BB2 3a 9b 80
        AND $F0                           ; 3BB5 e6 f0
        ADD A,$10                         ; 3BB7 c6 10
        OR $01                            ; 3BB9 f6 01
        LD (stage),A                      ; 3BBB 32 9b 80
        INC A                             ; 3BBE 3c
        LD (stage_resume),A               ; 3BBF 32 9c 80
        LD A,$FF                          ; 3BC2 3e ff
        LD (stage_time_hi),A              ; 3BC4 32 26 82
        LD (stage_time_lo),A              ; 3BC7 32 27 82
        XOR A                             ; 3BCA af
        LD (exclusive),A                  ; 3BCB 32 04 80
        RET                               ; 3BCE c9

msg_far_out:
; "FAR OUT !    "
        DB $0C,$0E,$09                    ; 3BCF colour, column, row
        DB $0F,$0A,$1B,$24,$18,$1E,$1D,$24,$28,$24,$24,$24; 3BD2
        DB $24,$FF                        ; 3BDE

; Script: docking. Skipped if there is no spare ship section to dock with.
; Follow the two velocity bytes through dock_steer and dock_thrust.
; The countdown uses its own cadence. Display units differ from seconds
; of wall time. See docking_clock and the contact dispatch at $2250.
stage_docking:
        NOP                               ; 3BE0 00
        LD A,(stage_time_hi)              ; 3BE1 3a 26 82
        AND $F8                           ; 3BE4 e6 f8
        CP $01                            ; 3BE6 fe 01
        JP nc,L3BF3                       ; 3BE8 d2 f3 3b
        CALL stage_phase                  ; 3BEB cd ad 39
        CP $3F                            ; 3BEE fe 3f
        JP c,L3BF6                        ; 3BF0 da f6 3b
L3BF3:
        CALL docking_clock                ; 3BF3 cd a8 3d
L3BF6:
        LD A,(stage_time_lo)              ; 3BF6 3a 27 82
        AND $07                           ; 3BF9 e6 07
        RET nz                            ; 3BFB c0
        LD A,(stage_time_hi)              ; 3BFC 3a 26 82
        AND $F8                           ; 3BFF e6 f8
        CP $02                            ; 3C01 fe 02
        RET nc                            ; 3C03 d0
        CALL stage_phase                  ; 3C04 cd ad 39
        OR A                              ; 3C07 b7
        JP z,L3C25                        ; 3C08 ca 25 3c
        CP $04                            ; 3C0B fe 04
        JP z,L3C29                        ; 3C0D ca 29 3c
        CP $06                            ; 3C10 fe 06
        JP z,L3C7D                        ; 3C12 ca 7d 3c
        CP $2C                            ; 3C15 fe 2c
        JP z,L3C8D                        ; 3C17 ca 8d 3c
        CP $32                            ; 3C1A fe 32
        JP z,L3CC9                        ; 3C1C ca c9 3c
        CP $40                            ; 3C1F fe 40
        JP z,L3CCF                        ; 3C21 ca cf 3c
        RET                               ; 3C24 c9
L3C25:
        CALL clear_bullets                ; 3C25 cd 50 29
        RET                               ; 3C28 c9
L3C29:
        LD A,(ship2)                      ; 3C29 3a 45 81
        CP $03                            ; 3C2C fe 03
        JP z,L3C49                        ; 3C2E ca 49 3c
        LD A,(ship3)                      ; 3C31 3a 4a 81
        CP $03                            ; 3C34 fe 03
        JP z,L3C49                        ; 3C36 ca 49 3c
        LD A,(stage)                      ; 3C39 3a 9b 80
        INC A                             ; 3C3C 3c
        LD (stage),A                      ; 3C3D 32 9b 80
        LD A,$FF                          ; 3C40 3e ff
        LD (stage_time_hi),A              ; 3C42 32 26 82
        LD (stage_time_lo),A              ; 3C45 32 27 82
        RET                               ; 3C48 c9
L3C49:
        LD A,$80                          ; 3C49 3e 80
        LD (dock_vel_x),A                 ; 3C4B 32 22 82
        LD (dock_vel_y),A                 ; 3C4E 32 23 82
        LD A,$08                          ; 3C51 3e 08
        LD (dock_wait_x),A                ; 3C53 32 24 82
        LD (dock_wait_y),A                ; 3C56 32 25 82
        XOR A                             ; 3C59 af
        LD (ship_dx),A                    ; 3C5A 32 28 82
        LD (ship_dy),A                    ; 3C5D 32 29 82
        LD A,$01                          ; 3C60 3e 01
        LD (ship_as_tiles),A              ; 3C62 32 4d 82
        CALL clear_middle                 ; 3C65 cd 68 39
        LD A,(dip_english)                ; 3C68 3a 36 80
        OR A                              ; 3C6B b7
        JP nz,L3C76                       ; 3C6C c2 76 3c
        LD DE,txt_3D35                    ; 3C6F 11 35 3d
        CALL print_text                   ; 3C72 cd 80 09
        RET                               ; 3C75 c9
L3C76:
        JP patch_english_help             ; 3C76 c3 00 3f
        CALL print_text                   ; 3C79 cd 80 09
        RET                               ; 3C7C c9
L3C7D:
        LD A,$FF                          ; 3C7D 3e ff
        LD (ship_dy),A                    ; 3C7F 32 29 82
        LD A,$0F                          ; 3C82 3e 0f
        CALL play_tune                    ; 3C84 cd 92 08
        LD A,$15                          ; 3C87 3e 15
        LD (dock_flame_anim),A            ; 3C89 32 55 81
        RET                               ; 3C8C c9
L3C8D:
        XOR A                             ; 3C8D af
        LD (ship_dy),A                    ; 3C8E 32 29 82
        LD A,$FF                          ; 3C91 3e ff
        LD (target_dy),A                  ; 3C93 32 2a 82
        LD B,$03                          ; 3C96 06 03
        LD C,$02                          ; 3C98 0e 02
        CALL set_ship_state               ; 3C9A cd c3 39
        XOR A                             ; 3C9D af
        LD (flame),A                      ; 3C9E 32 4f 81
        JP patch_dock_clear               ; 3CA1 c3 80 3f
        DB $C3,$2A                        ; 3CA4
L3CA6:
        LD A,$30                          ; 3CA6 3e 30
        LD (clock_sec),A                  ; 3CA8 32 30 82
        LD A,$10                          ; 3CAB 3e 10
        LD (clock_tenth),A                ; 3CAD 32 31 82
        LD DE,txt_3D40                    ; 3CB0 11 40 3d
        CALL print_text                   ; 3CB3 cd 80 09
        LD DE,txt_3D50                    ; 3CB6 11 50 3d
        CALL print_text                   ; 3CB9 cd 80 09
        LD DE,num_3D55                    ; 3CBC 11 55 3d
        CALL print_bcd                    ; 3CBF cd dd 09
        LD DE,num_3D5B                    ; 3CC2 11 5b 3d
        CALL print_bcd                    ; 3CC5 cd dd 09
        RET                               ; 3CC8 c9
L3CC9:
        LD A,$01                          ; 3CC9 3e 01
        LD (flame),A                      ; 3CCB 32 4f 81
        RET                               ; 3CCE c9
L3CCF:
        XOR A                             ; 3CCF af
        LD (target_dy),A                  ; 3CD0 32 2a 82
        LD A,(dip_english)                ; 3CD3 3a 36 80
        OR A                              ; 3CD6 b7
        JP nz,L3CE1                       ; 3CD7 c2 e1 3c
        LD DE,txt_3D21                    ; 3CDA 11 21 3d
        CALL print_text                   ; 3CDD cd 80 09
        RET                               ; 3CE0 c9
L3CE1:
        LD DE,txt_3CE5                    ; 3CE1 11 e5 3c
        RET                               ; 3CE4 c9

txt_3CE5:
; "MAKE ROCKETS DOCK"
        DB $0C,$0E,$05                    ; 3CE5 colour, column, row
        DB $16,$0A,$14,$0E,$24,$1B,$18,$0C,$14,$0E,$1D,$1C; 3CE8
        DB $24,$0D,$18,$0C,$14,$FF        ; 3CF4
        DB $0C,$10,$07,$16,$0E,$1C,$1C,$0A; 3CFA
        DB $10,$0E,$24,$02,$FF,$0C,$12,$07; 3D02
        DB $16,$0E,$1C,$1C,$0A,$10,$0E,$24; 3D0A
        DB $02,$FF,$0C,$14,$07,$16,$0E,$1C; 3D12
        DB $1C,$0A,$10,$0E,$24,$03,$FF    ; 3D1A

txt_3D21:
; "~~~~~~~~ ~~~~~~~"  (~ = graphic tile)
        DB $0C,$06,$07                    ; 3D21 colour, column, row
        DB $6E,$6C,$6A,$68,$66,$64,$62,$60,$24,$6F,$6D,$6B; 3D24
        DB $69,$67,$65,$63,$FF            ; 3D30

txt_3D35:
; "~~~~~~~"  (~ = graphic tile)
        DB $0C,$0E,$0A                    ; 3D35 colour, column, row
        DB $6F,$6D,$6B,$69,$67,$65,$63,$FF; 3D38

txt_3D40:
; "DOCKING TIME"
        DB $02,$06,$07                    ; 3D40 colour, column, row
        DB $0D,$18,$0C,$14,$12,$17,$10,$24,$1D,$12,$16,$0E; 3D43
        DB $FF                            ; 3D4F

txt_3D50:
; ":"
        DB $0C,$08,$0C                    ; 3D50 colour, column, row
        DB $2D,$FF                        ; 3D53

num_3D55:
        DB $07,$08,$0A                    ; 3D55 colour, column, row
        DW clock_sec                      ; 3D58
        DB $02                            ; 3D5A digits

num_3D5B:
        DB $07,$08,$0D                    ; 3D5B colour, column, row
        DW clock_tenth                    ; 3D5E
        DB $01                            ; 3D60 digits

find_ship_centre:
        NOP                               ; 3D61 00
        LD A,(ship1)                      ; 3D62 3a 40 81
        CP $01                            ; 3D65 fe 01
        JP nz,L3D7E                       ; 3D67 c2 7e 3d
        LD IX,ship1                       ; 3D6A dd 21 40 81
        LD A,(IX+$04)                     ; 3D6E dd 7e 04
        ADD A,$08                         ; 3D71 c6 08
        LD (ship_cx),A                    ; 3D73 32 2b 82
        LD A,(IX+$03)                     ; 3D76 dd 7e 03
        ADD A,$08                         ; 3D79 c6 08
        LD (ship_cy),A                    ; 3D7B 32 2c 82
L3D7E:
        LD A,(ship2)                      ; 3D7E 3a 45 81
        CP $01                            ; 3D81 fe 01
        JP nz,L3D8D                       ; 3D83 c2 8d 3d
        LD IX,ship2                       ; 3D86 dd 21 45 81
        JP L3D97                          ; 3D8A c3 97 3d
L3D8D:
        LD A,(ship3)                      ; 3D8D 3a 4a 81
        CP $01                            ; 3D90 fe 01
        RET nz                            ; 3D92 c0
        LD IX,ship3                       ; 3D93 dd 21 4a 81
L3D97:
        LD A,(IX+$04)                     ; 3D97 dd 7e 04
        ADD A,$10                         ; 3D9A c6 10
        LD (ship_cx),A                    ; 3D9C 32 2b 82
        LD A,(IX+$03)                     ; 3D9F dd 7e 03
        ADD A,$10                         ; 3DA2 c6 10
        LD (ship_cy),A                    ; 3DA4 32 2c 82
        RET                               ; 3DA7 c9

; Counts down from 30.0; at zero "SORRY NO BONUS"
docking_clock:
        NOP                               ; 3DA8 00
        LD A,(stage_time_lo)              ; 3DA9 3a 27 82
        AND $03                           ; 3DAC e6 03
        RET nz                            ; 3DAE c0
        LD HL,clock_tenth                 ; 3DAF 21 31 82
        LD A,(HL)                         ; 3DB2 7e
        SUB $01                           ; 3DB3 d6 01
        DAA                               ; 3DB5 27
        LD (HL),A                         ; 3DB6 77
        JP nz,L3DC2                       ; 3DB7 c2 c2 3d
        LD (HL),$10                       ; 3DBA 36 10
        DEC HL                            ; 3DBC 2b
        LD A,(HL)                         ; 3DBD 7e
        SUB $01                           ; 3DBE d6 01
        DAA                               ; 3DC0 27
        LD (HL),A                         ; 3DC1 77
L3DC2:
        LD HL,clock_sec                   ; 3DC2 21 30 82
        LD A,(HL)                         ; 3DC5 7e
        CP $00                            ; 3DC6 fe 00
        JP nz,L3E7C                       ; 3DC8 c2 7c 3e
        INC HL                            ; 3DCB 23
        LD A,(HL)                         ; 3DCC 7e
        CP $01                            ; 3DCD fe 01
        JP nz,L3E7C                       ; 3DCF c2 7c 3e
        XOR A                             ; 3DD2 af
        LD (clock_tenth),A                ; 3DD3 32 31 82
        LD DE,num_3D5B                    ; 3DD6 11 5b 3d
        CALL print_bcd                    ; 3DD9 cd dd 09
        LD A,$0C                          ; 3DDC 3e 0c
        CALL play_tune                    ; 3DDE cd 92 08
        LD DE,txt_3E89                    ; 3DE1 11 89 3e
        CALL print_text                   ; 3DE4 cd 80 09
        LD A,$01                          ; 3DE7 3e 01
        LD (exclusive),A                  ; 3DE9 32 04 80
        LD A,$FF                          ; 3DEC 3e ff
        CALL sys_wait                     ; 3DEE cd b2 02
        LD A,$FF                          ; 3DF1 3e ff
        CALL sys_wait                     ; 3DF3 cd b2 02
        LD A,$FF                          ; 3DF6 3e ff
        CALL sys_wait                     ; 3DF8 cd b2 02
        LD A,$06                          ; 3DFB 3e 06
        CALL clear_line                   ; 3DFD cd c3 2a
        LD A,$08                          ; 3E00 3e 08
        CALL clear_line                   ; 3E02 cd c3 2a
        LD A,(ship2)                      ; 3E05 3a 45 81
        CP $02                            ; 3E08 fe 02
        JP nz,L3E29                       ; 3E0A c2 29 3e
        LD A,$03                          ; 3E0D 3e 03
        LD (ship2),A                      ; 3E0F 32 45 81
        LD A,(ship2_x)                    ; 3E12 3a 49 81
        ADD A,$08                         ; 3E15 c6 08
        LD (ship1_x),A                    ; 3E17 32 44 81
        LD A,(ship2_y)                    ; 3E1A 3a 48 81
        SUB $08                           ; 3E1D d6 08
        LD (ship1_y),A                    ; 3E1F 32 43 81
        XOR A                             ; 3E22 af
        LD (ship2_y),A                    ; 3E23 32 48 81
        JP L3E61                          ; 3E26 c3 61 3e
L3E29:
        LD A,$03                          ; 3E29 3e 03
        LD (ship3),A                      ; 3E2B 32 4a 81
        LD A,(ship3_x)                    ; 3E2E 3a 4e 81
        LD (ship2_x),A                    ; 3E31 32 49 81
        ADD A,$08                         ; 3E34 c6 08
        LD (ship1_x),A                    ; 3E36 32 44 81
        LD A,(ship2)                      ; 3E39 3a 45 81
        CP $01                            ; 3E3C fe 01
        JP nz,L3E55                       ; 3E3E c2 55 3e
        LD A,(ship3_y)                    ; 3E41 3a 4d 81
        SUB $10                           ; 3E44 d6 10
        LD (ship2_y),A                    ; 3E46 32 48 81
        SUB $08                           ; 3E49 d6 08
        LD (ship1_y),A                    ; 3E4B 32 43 81
        XOR A                             ; 3E4E af
        LD (ship3_y),A                    ; 3E4F 32 4d 81
        JP L3E61                          ; 3E52 c3 61 3e
L3E55:
        LD A,(ship3_y)                    ; 3E55 3a 4d 81
        SUB $10                           ; 3E58 d6 10
        LD (ship1_y),A                    ; 3E5A 32 43 81
        XOR A                             ; 3E5D af
        LD (ship3_y),A                    ; 3E5E 32 4d 81
L3E61:
        XOR A                             ; 3E61 af
        LD (ship_dx),A                    ; 3E62 32 28 82
        LD (ship_dy),A                    ; 3E65 32 29 82
        LD A,(stage)                      ; 3E68 3a 9b 80
        INC A                             ; 3E6B 3c
        LD (stage),A                      ; 3E6C 32 9b 80
        LD A,$FF                          ; 3E6F 3e ff
        LD (stage_time_hi),A              ; 3E71 32 26 82
        LD (stage_time_lo),A              ; 3E74 32 27 82
        XOR A                             ; 3E77 af
        LD (exclusive),A                  ; 3E78 32 04 80
        RET                               ; 3E7B c9
L3E7C:
        LD DE,num_3D55                    ; 3E7C 11 55 3d
        CALL print_bcd                    ; 3E7F cd dd 09
        LD DE,num_3D5B                    ; 3E82 11 5b 3d
        CALL print_bcd                    ; 3E85 cd dd 09
        RET                               ; 3E88 c9

txt_3E89:
; "SORRY NO BONUS      "
        DB $0C,$06,$07                    ; 3E89 colour, column, row
        DB $1C,$18,$1B,$1B,$22,$24,$17,$18,$24,$0B,$18,$17; 3E8C
        DB $1E,$1C,$24,$24,$24,$24,$24,$24,$FF; 3E98
        DS 95                             ; 3EA1 unused

patch_english_help:
        LD DE,txt_3F20                    ; 3F00 11 20 3f
        CALL print_text                   ; 3F03 cd 80 09
        LD DE,txt_3F40                    ; 3F06 11 40 3f
        CALL print_text                   ; 3F09 cd 80 09
        LD DE,txt_3F60                    ; 3F0C 11 60 3f
        CALL print_text                   ; 3F0F cd 80 09
        RET                               ; 3F12 c9
        DS 13                             ; 3F13 unused

txt_3F20:
; "---- MISSION  AIM ----"
        DB $02,$0A,$03                    ; 3F20 colour, column, row
        DB $2B,$2B,$2B,$2B,$24,$16,$12,$1C,$1C,$12,$18,$17; 3F23
        DB $24,$24,$0A,$12,$16,$24,$2B,$2B,$2B,$2B,$FF; 3F2F
        DB $00,$00,$00,$00,$00,$00        ; 3F3A

txt_3F40:
; "DOCKING OF ROCKETS"
        DB $03,$0C,$05                    ; 3F40 colour, column, row
        DB $0D,$18,$0C,$14,$12,$17,$10,$24,$18,$0F,$24,$1B; 3F43
        DB $18,$0C,$14,$0E,$1D,$1C,$FF    ; 3F4F
        DS 10                             ; 3F56 unused

txt_3F60:
; "USING LEVER AND BUTTON"
        DB $04,$0E,$03                    ; 3F60 colour, column, row
        DB $1E,$1C,$12,$17,$10,$24,$15,$0E,$1F,$0E,$1B,$24; 3F63
        DB $0A,$17,$0D,$24,$0B,$1E,$1D,$1D,$18,$17,$FF; 3F6F
        DB $00,$00,$00,$00,$00,$00        ; 3F7A

patch_dock_clear:
        LD A,$0A                          ; 3F80 3e 0a
        CALL clear_line                   ; 3F82 cd c3 2a
        LD A,$0C                          ; 3F85 3e 0c
        CALL clear_line                   ; 3F87 cd c3 2a
        LD A,$0E                          ; 3F8A 3e 0e
        CALL clear_line                   ; 3F8C cd c3 2a
        JP L3CA6                          ; 3F8F c3 a6 3c
        DS 14                             ; 3F92 unused

patch_title:
        LD A,$00                          ; 3FA0 3e 00
        LD (IN0_BANK0),A                  ; 3FA2 32 00 a0
        LD (BANK1),A                      ; 3FA5 32 01 a0
        LD (BANK_EN),A                    ; 3FA8 32 02 a0
        LD DE,txt_3FE0                    ; 3FAB 11 e0 3f
        CALL print_text                   ; 3FAE cd 80 09
        LD DE,txt_3FC0                    ; 3FB1 11 c0 3f
        CALL print_text                   ; 3FB4 cd 80 09
        LD A,$FF                          ; 3FB7 3e ff
        CALL sys_wait                     ; 3FB9 cd b2 02
        RET                               ; 3FBC c9
        DB $00,$00,$00                    ; 3FBD

txt_3FC0:
; "'"
        DB $07,$1E,$17                    ; 3FC0 colour, column, row
        DB $29,$FF                        ; 3FC3
        DB $24,$01,$09,$08,$00,$FF,$00,$00; 3FC5
        DB $00,$00,$00                    ; 3FCD

txt_3FD0:
; "  ~~~~~~~~"  (~ = graphic tile)
        DB $07,$1B,$08                    ; 3FD0 colour, column, row
        DB $24,$24,$3E,$3C,$3A,$38,$36,$34,$32,$30,$FF; 3FD3
        DB $00,$00                        ; 3FDE

txt_3FE0:
; "~1980 NIHON BUSSAN CO- LTD-"  (~ = graphic tile)
        DB $07,$1D,$01                    ; 3FE0 colour, column, row
        DB $80,$01,$09,$08,$00,$24,$17,$12,$11,$18,$17,$24; 3FE3
        DB $0B,$1E,$1C,$1C,$0A,$17,$24,$0C,$18,$2C,$24,$15; 3FEF
        DB $1D,$0D,$2C,$FF                ; 3FFB
        DB $00                            ; 3FFF
