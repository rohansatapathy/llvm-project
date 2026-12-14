# Opcodes, including .fill, must be indented: a word in column 0 is a label.
# A mnemonic in column 0 with no opcode after it is reported as an unindented
# opcode rather than as a label missing its opcode.

# RUN: not llvm-mc --arch=lc2k -mcpu=phobos %s -o /dev/null 2>&1 \
# RUN:   | FileCheck %s --implicit-check-not=error:

# CHECK: [[#@LINE+1]]:1: error: opcode 'add' must be indented; a word in column 0 is a label
add 1 2 3
# CHECK: [[#@LINE+1]]:1: error: opcode 'halt' must be indented; a word in column 0 is a label
halt
# CHECK: [[#@LINE+1]]:1: error: opcode 'noop' must be indented; a word in column 0 is a label
noop    ; trailing comment
# CHECK: [[#@LINE+1]]:1: error: opcode '.fill' must be indented; a word in column 0 is a label
.fill 5
# A mnemonic label followed by something that isn't an opcode.
# CHECK: [[#@LINE+1]]:5: error: expected opcode after label, found 'foo'
add foo 1 2 3

# Indented, and labeled, opcodes are fine.
        add 1 2 3
lbl     halt
data    .fill 5
        .fill 6
