;; Arrays of integers narrower than the 32-bit DataLayout byte (for example the
;; [N x i8] switch lookup tables SimplifyCFG creates) take one word per
;; element. They must be emitted that way, not packed as raw 8-bit data, and
;; mergeable-section entry sizes must be measured in 8-bit bytes, so the linker
;; never merges a table one word at a time.

; RUN: llc -mtriple=lc2k -mcpu=phobos < %s | FileCheck %s --check-prefix=ASM
; RUN: llc -mtriple=lc2k -mcpu=phobos -filetype=obj < %s \
; RUN:   | llvm-readelf -S -x .rodata -x .rodata.cst16 - \
; RUN:   | FileCheck %s --check-prefix=OBJ

; ASM:      .Ltab8 .fill 2
; ASM-NEXT:  .fill 4
; ASM-NEXT:  .fill 3
; ASM:      .Lsplat8 .fill 2
; ASM-NEXT:  .fill 2
; ASM-NEXT:  .fill 2
; ASM:      .Ltab16 .fill 1000
; ASM-NEXT:  .fill 2000
; ASM-NEXT:  .fill 1000
; ASM-NEXT:  .fill 3000
; ASM:      .Ltab32 .fill 100000
; ASM-NEXT:  .fill 200000
; ASM-NEXT:  .fill 100000
; ASM-NEXT:  .fill 300000
; ASM:      .Lstr8 .fill 104
; ASM-NEXT:  .fill 105
; ASM-NEXT:  .fill 0

;; [3 x i8] tables are 3 words (12 bytes); the 4-word tables are 16 bytes and
;; go in a section whose entry size is the whole table; the i8 string has
;; one-word characters.
; OBJ:      .rodata           PROGBITS {{[0-9a-f]+}} {{[0-9a-f]+}} 000018 00 A
; OBJ:      .rodata.cst16     PROGBITS {{[0-9a-f]+}} {{[0-9a-f]+}} 000020 10 AM
; OBJ:      .rodata.str4.1    PROGBITS {{[0-9a-f]+}} {{[0-9a-f]+}} 00000c 04 AMS
; OBJ-LABEL: section '.rodata':
; OBJ-NEXT: 0x00000000 02000000 04000000 03000000 02000000
; OBJ-NEXT: 0x00000010 02000000 02000000
; OBJ-LABEL: section '.rodata.cst16':
; OBJ-NEXT: 0x00000000 e8030000 d0070000 e8030000 b80b0000
; OBJ-NEXT: 0x00000010 a0860100 400d0300 a0860100 e0930400

@tab8 = private unnamed_addr constant [3 x i8] c"\02\04\03"
@splat8 = private unnamed_addr constant [3 x i8] c"\02\02\02"
@tab16 = private unnamed_addr constant [4 x i16] [i16 1000, i16 2000, i16 1000, i16 3000]
@tab32 = private unnamed_addr constant [4 x i32] [i32 100000, i32 200000, i32 100000, i32 300000]
@str8 = private unnamed_addr constant [3 x i8] c"hi\00"

@llvm.compiler.used = appending global [5 x ptr] [ptr @tab8, ptr @splat8, ptr @tab16, ptr @tab32, ptr @str8], section "llvm.metadata"
