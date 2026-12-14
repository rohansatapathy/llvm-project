;; Functions and globals named after LC2K mnemonics print as labels in column
;; 0 (e.g. "add add 1 2 1"), and the assembler reads them back as labels.

; RUN: llc -mtriple=lc2k -mcpu=phobos < %s | FileCheck %s --check-prefix=ASM
; RUN: llc -mtriple=lc2k -mcpu=phobos < %s \
; RUN:   | llvm-mc --arch=lc2k -mcpu=phobos --filetype=obj \
; RUN:   | llvm-readelf -s - | FileCheck %s --check-prefix=SYMS

; ASM: {{^}}add add {{[0-9]+ [0-9]+ [0-9]+}}
; ASM: {{^}}lw {{[a-z]+}}
; ASM: {{^}}halt .fill 0

; SYMS-DAG: FUNC    GLOBAL DEFAULT {{[0-9]+}} add
; SYMS-DAG: FUNC    GLOBAL DEFAULT {{[0-9]+}} lw
; SYMS-DAG: OBJECT  GLOBAL DEFAULT {{[0-9]+}} halt

@halt = global i32 0

define i32 @add(i32 %a, i32 %b) {
  %s = add i32 %a, %b
  ret i32 %s
}

define i32 @lw() {
  %v = load i32, ptr @halt
  %r = call i32 @add(i32 %v, i32 3)
  ret i32 %r
}
