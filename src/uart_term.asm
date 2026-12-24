; UART1 terminal draft for KS3 Issue 5, core 3.03.03
; Build from the repository root:
; sjasmplus --nologo --msg=war src/uart_term.asm
; Output: uart_term.bin, a NextBASIC-hosted CODE binary (not a NEX).
; In NextBASIC: CLEAR 32767: LOAD "uart_term.bin" CODE 32768
; Launch on the normal BASIC screen: PRINT USR 32768
; Leave interrupts enabled for BASIC's keyboard scan (LAST_K).
; Return value: 0 on normal quit, 1 if UART decode is disabled.
; If interrupted after setup, PRINT PEEK 32771 gives the saved route
; (valid only after entry has run); restore it with REG 11,value.
; Selector, divider and frame remain changed. No FIFO reset or TX drain.

    DEVICE ZXSPECTRUMNEXT
    ORG $8000

    jp start
saved_route: db 0
pending:     db 0
queued:      db 0
last_k       EQU 23560
status_port  EQU $133B
rx_port      EQU $143B

start:
    ld a,$0B
    call read_nextreg
    ld (saved_route),a
    ld a,$83
    call read_nextreg
    bit 4,a
    jr nz,setup
    ld bc,1
    ret

setup:
    ld a,$11
    call read_nextreg
    and 7
    add a,a
    ld e,a
    ld d,0
    ld hl,dividers
    add hl,de
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld bc,$153B
    ld a,$50          ; UART1, explicitly clear divider bits 16:14
    out (c),a
    ld bc,rx_port
    ld a,e
    and $7F
    out (c),a
    ld a,e
    rlca
    and 1
    sla d
    or d
    or $80
    out (c),a
    ld bc,$163B
    ld a,$18
    out (c),a
    nextreg $0B,$A1
    xor a
    ld (pending),a
    ld (last_k),a

poll:
    ld a,(last_k)
    cp '!'
    jp z,quit
    ld a,(pending)
    or a
    jr nz,service_tx
    ld a,(last_k)
    or a
    jr z,service_rx
    ld (queued),a
    xor a
    ld (last_k),a
    ld a,(queued)
    cp '!'
    jp z,quit
    ld a,1
    ld (pending),a

service_tx:
    ld bc,status_port
    in a,(c)
    bit 1,a           ; acceptance gate, not a wire-idle test
    jr nz,service_rx
    ld a,(queued)
    out (c),a
    xor a
    ld (pending),a

service_rx:
    ld bc,status_port
    in a,(c)
    bit 0,a
    jr z,poll
    ld bc,rx_port
    in a,(c)
    cp 32
    jr c,escaped
    cp 127
    jr nc,escaped
    rst $10
    jp poll

escaped:
    push af
    ld a,'['
    rst $10
    pop af
    push af
    rrca
    rrca
    rrca
    rrca
    call hex_digit
    pop af
    call hex_digit
    ld a,']'
    rst $10
    jp poll

hex_digit:
    and $0F
    add a,'0'
    cp '9'+1
    jr c,emit_digit
    add a,7
emit_digit:
    rst $10
    ret

quit:
    ld a,(saved_route)
    nextreg $0B,a
    ld bc,0
    ret

read_nextreg:
    ld bc,$243B
    out (c),a
    inc b
    in a,(c)
    ret

dividers:
    dw 243,248,256,260,269,278,286,234
end_code:
    SAVEBIN "uart_term.bin",$8000,end_code-$8000
