# .size gives a symbol's size in words; the object stores it in 8-bit bytes
# (4 per word), like every other size in the file. .type sets the ELF symbol
# type. Both may come before or after the definition, take an optional comma
# after the label, and ignore trailing text like any other LC2K statement.

# RUN: llvm-mc --arch=lc2k --filetype=obj %s -o %t.o
# RUN: llvm-readelf -s %t.o | FileCheck %s

# CHECK-DAG: 00000000    12 FUNC    GLOBAL DEFAULT {{[0-9]+}} func
# CHECK-DAG: 0000000c     4 FUNC    WEAK   DEFAULT {{[0-9]+}} other
# CHECK-DAG: 00000000     8 OBJECT  GLOBAL DEFAULT {{[0-9]+}} table
# CHECK-DAG: 00000008     0 NOTYPE  LOCAL  DEFAULT {{[0-9]+}} plain
# CHECK-DAG: 0000000c     4 OBJECT  LOCAL  DEFAULT {{[0-9]+}} last

        .globl  func
        .type   func, @function
func    lw      0 1 table
        add     1 1 1
        jalr    15 2
        .size   func, 3
        .weak   other
        .size   other 1         ; comment after the size
        .type   other %function
other   halt
        .globl  table
        .type   table object
        .size   table, 2
table   .fill   5
        .fill   6
        .type   plain, @notype
plain   .fill   7
last    .fill   8
        .type   last, @object
        .size   last, 1
