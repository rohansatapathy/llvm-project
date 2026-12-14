# RUN: not llvm-mc --arch=lc2k %s -o /dev/null 2>&1 \
# RUN:   | FileCheck %s --implicit-check-not=error:

# CHECK: [[#@LINE+1]]:15: error: expected label after .size
        .size 5
# CHECK: [[#@LINE+1]]:14: error: expected label after .type
        .type
# CHECK: [[#@LINE+1]]:20: error: expected size in words after label
        .size foo, bar
# CHECK: [[#@LINE+1]]:18: error: expected size in words after label
        .size foo
# CHECK: [[#@LINE+1]]:20: error: .size value '-1' is out of range
        .size foo, -1
# CHECK: [[#@LINE+1]]:20: error: .size value '1073741824' is out of range
        .size foo, 1073741824
# CHECK: [[#@LINE+1]]:20: error: expected function, object or notype after label
        .type foo, @section
# CHECK: [[#@LINE+1]]:18: error: expected function, object or notype after label
        .type foo
