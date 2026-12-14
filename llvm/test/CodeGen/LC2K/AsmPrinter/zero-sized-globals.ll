;; Globals of size zero (GNU C empty structs and zero-length arrays) are given
;; one word, so every global has its own address and its label has a line to
;; sit on in printed assembly. Before, internal ones were given one 8-bit
;; byte, which left .bss a non-multiple of 4 bytes and misaligned whatever the
;; linker placed after it, and external ones could not be printed at all.

; RUN: llc -mtriple=lc2k -mcpu=phobos -global-isel < %s \
; RUN:   | FileCheck %s --check-prefix=ASM
; RUN: llc -mtriple=lc2k -mcpu=phobos -global-isel -filetype=obj < %s \
; RUN:   | llvm-readelf -sS - | FileCheck %s --check-prefix=OBJ
; RUN: llc -mtriple=lc2k -mcpu=phobos -global-isel < %s \
; RUN:   | llvm-mc --arch=lc2k -mcpu=phobos --filetype=obj \
; RUN:   | llvm-readelf -s - | FileCheck %s --check-prefix=OBJ-SYMS

%struct.E = type {}

@ext_struct = global %struct.E zeroinitializer
@ext_array = global [0 x i32] zeroinitializer
@int_struct = internal global %struct.E zeroinitializer
@int_array = internal global [0 x i32] zeroinitializer
@after = internal global i32 0

@llvm.compiler.used = appending global [3 x ptr] [ptr @int_struct, ptr @int_array, ptr @after], section "llvm.metadata"

; ASM:      ext_struct .fill 0
; ASM-NEXT: .size ext_struct, 1
; ASM:      ext_array .fill 0
; ASM-NEXT: .size ext_array, 1
; ASM:      int_struct .fill 0
; ASM-NEXT: .size int_struct, 1
; ASM:      int_array .fill 0
; ASM-NEXT: .size int_array, 1

;; Five globals of one word each: .bss stays whole words.
; OBJ: .bss NOBITS {{[0-9a-f]+}} {{[0-9a-f]+}} 000014
; OBJ-DAG: 4 OBJECT GLOBAL DEFAULT {{[0-9]+}} ext_struct
; OBJ-DAG: 4 OBJECT GLOBAL DEFAULT {{[0-9]+}} ext_array
; OBJ-DAG: 4 OBJECT LOCAL  DEFAULT {{[0-9]+}} int_struct
; OBJ-DAG: 4 OBJECT LOCAL  DEFAULT {{[0-9]+}} int_array
; OBJ-DAG: 4 OBJECT LOCAL  DEFAULT {{[0-9]+}} after

; OBJ-SYMS-DAG: 4 OBJECT GLOBAL DEFAULT {{[0-9]+}} ext_struct
; OBJ-SYMS-DAG: 4 OBJECT GLOBAL DEFAULT {{[0-9]+}} ext_array
; OBJ-SYMS-DAG: 4 OBJECT LOCAL  DEFAULT {{[0-9]+}} int_struct
; OBJ-SYMS-DAG: 4 OBJECT LOCAL  DEFAULT {{[0-9]+}} int_array
; OBJ-SYMS-DAG: 4 OBJECT LOCAL  DEFAULT {{[0-9]+}} after
