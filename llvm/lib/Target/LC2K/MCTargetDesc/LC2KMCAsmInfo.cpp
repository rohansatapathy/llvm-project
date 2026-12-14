//===-- LC2KMCAsmInfo.cpp - LC2K Asm Properties -----------------*- C++ -*-===//
//
// Part of the LLVM Project, under the Apache License v2.0 with LLVM Exceptions.
// See https://llvm.org/LICENSE.txt for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
//===----------------------------------------------------------------------===//
///
/// \file
/// This file contains the definitions of the LC2K MCAsmInfo properties.
///
//===----------------------------------------------------------------------===//

#include "LC2KMCAsmInfo.h"

#include "llvm/TargetParser/Triple.h"

using namespace llvm;

void LC2KELFMCAsmInfo::anchor() {}

LC2KELFMCAsmInfo::LC2KELFMCAsmInfo(const Triple &T,
                                   const MCTargetOptions &Options)
    : MCAsmInfoELF(Options) {
  CodePointerSize = 4;
  IsLittleEndian = true;

  CommentString = "#";
  // LC2K has one statement per line, so disable the default ';' separator.
  SeparatorString = "\n";

  // All instructions are 4 bytes.
  MaxInstLength = 4;
  MinInstAlignment = 4;

  SupportsDebugInformation = false;
  AlignmentIsInBytes = false;

  Data8bitsDirective = nullptr;
  Data16bitsDirective = nullptr;
  Data32bitsDirective = "\t.fill\t";
  Data64bitsDirective = nullptr;

  HasFunctionAlignment = false;
  HasPreferredAlignment = false;
  // Lets AsmPrinter give ELF symbols a type and size. LC2KAsmStreamer prints
  // .size in words, which the assembler converts back to 8-bit bytes.
  HasDotTypeDotSizeDirective = true;
  // An LC2K label must sit on an instruction or .fill line, so a zero-sized
  // global is given one word.
  PadsZeroSizedGlobals = true;
  HasSingleParameterDotFile = false;

  LabelSuffix = "";
}
