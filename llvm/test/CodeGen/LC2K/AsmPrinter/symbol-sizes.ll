;; Functions and global variables get an ELF type and a size. Object files
;; store sizes in 8-bit bytes (4 per word); printed assembly gives .size in
;; words, which the assembler converts back, so writing the object directly
;; and assembling the printed text give the same symbols. The function-end
;; label AsmPrinter uses to compute a function's size is not printed: LC2K
;; assembly has no way to place a label after a function's last instruction.

; RUN: llc -mtriple=lc2k -mcpu=phobos -global-isel < %s \
; RUN:   | FileCheck %s --check-prefix=ASM
; RUN: llc -mtriple=lc2k -mcpu=phobos -global-isel -filetype=obj < %s \
; RUN:   | llvm-readelf -s - | FileCheck %s --check-prefix=OBJ
; RUN: llc -mtriple=lc2k -mcpu=phobos -global-isel < %s \
; RUN:   | llvm-mc --arch=lc2k -mcpu=phobos --filetype=obj \
; RUN:   | llvm-readelf -s - | FileCheck %s --check-prefix=OBJ

; ASM-NOT:  func_end
; ASM:      .globl first
; ASM-NEXT: .type first, @function
; ASM-NEXT: first {{.*}}
; ASM-NEXT: jalr
; ASM-NEXT: .size first, 2
; ASM:      .globl second
; ASM-NEXT: .type second, @function
; ASM:      .size second, 4
; ASM:      .type word, @object
; ASM-NEXT: .globl word
; ASM-NEXT: word .fill 7
; ASM-NEXT: .size word, 1
; ASM:      .type array, @object
; ASM:      .size array, 5
; ASM-NOT:  func_end

;; first: 2 instructions; second: 4 instructions; one word; a 5-word array.
; OBJ-DAG: 00000000 8 FUNC GLOBAL DEFAULT {{[0-9]+}} first
; OBJ-DAG: 00000008 16 FUNC GLOBAL DEFAULT {{[0-9]+}} second
; OBJ-DAG: {{[0-9a-f]+}} 4 OBJECT GLOBAL DEFAULT {{[0-9]+}} word
; OBJ-DAG: {{[0-9a-f]+}} 20 OBJECT GLOBAL DEFAULT {{[0-9]+}} array

@word = global i32 7
@array = global [5 x i32] [i32 1, i32 2, i32 3, i32 4, i32 5]

define i32 @first() {
  ret i32 0
}

define i32 @second(i32 %a, i32 %b) {
  %s = add i32 %a, %b
  %t = load i32, ptr @word
  %u = add i32 %s, %t
  ret i32 %u
}
