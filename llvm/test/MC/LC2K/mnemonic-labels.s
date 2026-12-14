# A label can have the name of an opcode. As in the LC2K format, a word in
# column 0 is always a label, and opcodes are indented. See
# mnemonic-labels-invalid.s for unindented opcodes.

# RUN: llvm-mc --arch=lc2k -mcpu=phobos --filetype=obj %s -o %t.o
# RUN: llvm-objdump -d -r %t.o | FileCheck %s --check-prefix=DIS
# RUN: llvm-readelf -s %t.o | FileCheck %s --check-prefix=SYMS

# Every mnemonic as a label, including nor, which phobos doesn't implement.
# DIS-LABEL: <add>:
# DIS-NEXT:  add 2 1 1
add	add	2	1	1
# DIS-LABEL: <nand>:
# DIS-NEXT:  nand 1 2 3
nand	nand	1	2	3
# DIS-LABEL: <nor>:
# DIS-NEXT:  addi 0 1 5
nor	addi	0	1	5
# DIS-LABEL: <lw>:
# DIS-NEXT:  lw 0 1 0
# DIS-NEXT:  R_LC2K_{{[0-9]+}} .text+0xc
lw	lw	0	1	lw
sw	sw	0	1	0
addi	addi	1	1	-1
beq	beq	1	0	beq
jalr	jalr	15	2
# An indented mnemonic is always an opcode (noop is add 0 0 0).
# DIS:       add 0 0 0
	noop
# DIS-LABEL: <halt>:
# DIS-NEXT:  halt
halt	halt

# A mnemonic label on data, and referenced from data.
noop	.fill	3
jalrptr	.fill	jalr

# SYMS-DAG: {{ }}add{{$}}
# SYMS-DAG: {{ }}nand{{$}}
# SYMS-DAG: {{ }}nor{{$}}
# SYMS-DAG: {{ }}lw{{$}}
# SYMS-DAG: {{ }}sw{{$}}
# SYMS-DAG: {{ }}addi{{$}}
# SYMS-DAG: {{ }}beq{{$}}
# SYMS-DAG: {{ }}jalr{{$}}
# SYMS-DAG: {{ }}noop{{$}}
# SYMS-DAG: {{ }}halt{{$}}
