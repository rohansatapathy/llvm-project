//===-- LC2KTargetStreamer.cpp - LC2K Target Streamer Methods -------------===//
//
// Part of the LLVM Project, under the Apache License v2.0 with LLVM Exceptions.
// See https://llvm.org/LICENSE.txt for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
//===----------------------------------------------------------------------===//
//
// This file provides LC2K specific target streamer methods.
//
//===----------------------------------------------------------------------===//

#include "LC2KTargetStreamer.h"

#include "llvm/MC/MCAsmInfo.h"
#include "llvm/MC/MCContext.h"
#include "llvm/MC/MCExpr.h"
#include "llvm/MC/MCInstPrinter.h"
#include "llvm/MC/MCStreamer.h"
#include "llvm/Support/ErrorHandling.h"
#include "llvm/Support/FormattedStream.h"
#include "llvm/Support/MathExtras.h"

using namespace llvm;

LC2KAsmStreamer::LC2KAsmStreamer(MCContext &Context,
                                 std::unique_ptr<formatted_raw_ostream> OS,
                                 std::unique_ptr<MCInstPrinter> Printer,
                                 std::unique_ptr<MCCodeEmitter> Emitter,
                                 std::unique_ptr<MCAsmBackend> Backend)
    : MCStreamer(Context), OSOwner(std::move(OS)), OS(*OSOwner),
      MAI(&Context.getAsmInfo()), InstPrinter(std::move(Printer)),
      CommentStream(CommentToEmit) {
  // Unlike object-file emission, this streamer prints basic block labels as
  // literal text (e.g. as branch targets), so temporary symbols need real
  // names rather than being unnamed and resolved solely via fixups.
  Context.setUseNamesOnTempLabels(true);

  auto TO = Context.getTargetOptions();
  IsVerboseAsm = TO.AsmVerbose;
  if (IsVerboseAsm)
    InstPrinter->setCommentStream(CommentStream);
  // TODO: Use CodeEmitter to add instruction encoding comments.
}

bool LC2KAsmStreamer::emitSymbolAttribute(MCSymbol *Symbol,
                                          MCSymbolAttr Attribute) {
  // LC2K assembly symbols are local unless marked .globl or .weak, so there is
  // nothing to print.
  if (Attribute == MCSA_Local)
    return true;

  StringRef Type;
  switch (Attribute) {
  case MCSA_ELF_TypeFunction:
    Type = "function";
    break;
  case MCSA_ELF_TypeObject:
    Type = "object";
    break;
  case MCSA_ELF_TypeNoType:
    Type = "notype";
    break;
  default:
    break;
  }
  if (!Type.empty()) {
    OS << "\t.type\t";
    Symbol->print(OS, MAI);
    OS << ", @" << Type;
    emitEOL();
    return true;
  }

  if (Attribute == MCSA_Global)
    OS << MAI->getGlobalDirective();
  else if (Attribute == MCSA_Weak)
    OS << MAI->getWeakDirective();
  else if (Attribute == MCSA_WeakReference) // extern_weak declarations
    OS << MAI->getWeakRefDirective();
  else
    return false;

  Symbol->print(OS, MAI);
  emitEOL();

  return true;
}

void LC2KAsmStreamer::emitCommonSymbol(MCSymbol *Symbol, uint64_t Size,
                                       Align ByteAlignment) {
  // LC2K assembly has no .comm/.lcomm, so define the symbol in place as
  // zero-filled words. LC2KAsmPrinter rejects common linkage, so this is only
  // reached through AsmPrinter's .local + .comm lowering of internal-linkage
  // zero-initialized globals, and the symbol stays local.
  // AsmPrinter bumps zero-sized symbols to 1 byte; round up to whole words,
  // the smallest unit LC2K can address.
  emitLabel(Symbol);
  emitZeros(alignTo(Size, 4));
  // The object streamer sizes common symbols itself, so AsmPrinter emits no
  // .size for them.
  printSizeDirective(Symbol, divideCeil(Size, 4));
}

void LC2KAsmStreamer::emitFill(const MCExpr &NumBytes, uint64_t FillValue,
                               SMLoc Loc) {
  int64_t NumBytesRes;

  if (!NumBytes.evaluateAsAbsolute(NumBytesRes)) {
    llvm_unreachable("LC2K only supports constant-size fills");
  }

  if (NumBytesRes % 4 != 0) {
    llvm_unreachable("LC2K only supports fills of whole words");
  }

  if (!isUInt<8>(FillValue)) {
    llvm_unreachable("Byte fill value must fit within uint8_t");
  }

  // Replicate the fill byte across each 4-byte word.
  int64_t Word = static_cast<int32_t>(FillValue * 0x01010101U);
  emitFill(*MCConstantExpr::create(NumBytesRes / 4, getContext()), 4, Word,
           Loc);
}

void LC2KAsmStreamer::emitFill(const MCExpr &NumValues, int64_t Size,
                               int64_t Expr, SMLoc Loc) {
  int64_t NumValuesRes;

  if (!NumValues.evaluateAsAbsolute(NumValuesRes)) {
    llvm_unreachable("LC2K only supports constant-multiple fills");
  }

  if (NumValuesRes < 0) {
    llvm_unreachable("Negative fill count");
  }

  if (Size != 4) {
    llvm_unreachable("LC2K only supports word-size fills (Size == 4 bytes)");
  }

  if (!isInt<32>(Expr)) {
    llvm_unreachable("LC2K fill value must fit within int32_t");
  }

  CurrentSection = Section::Data;

  for (int64_t i = 0; i < NumValuesRes; i++) {
    beginWord();
    OS << "\t.fill\t" << Expr;
    emitEOL();
  }
}

void LC2KAsmStreamer::emitValueImpl(const MCExpr *Value, unsigned Size,
                                    SMLoc Loc) {
  if (Size != 4) {
    llvm_unreachable("Invalid size for value");
  }

  if (!Value) {
    llvm_unreachable("Expected value (found none)");
  }

  if (!(Value->getKind() == MCExpr::ExprKind::Constant ||
        Value->getKind() == MCExpr::ExprKind::SymbolRef)) {
    llvm_unreachable("Invalid value kind for LC2K");
  }

  CurrentSection = Section::Data;

  beginWord();
  OS << "\t.fill\t";
  MAI->printExpr(OS, *Value);
  emitEOL();
}

// Copied from MCAsmStreamer.cpp
void LC2KAsmStreamer::emitExplicitComments() {
  StringRef Comments = ExplicitCommentToEmit;
  if (!Comments.empty())
    OS << Comments;
  ExplicitCommentToEmit.clear();
}

// Copied from MCAsmStreamer.cpp
void LC2KAsmStreamer::emitCommentsAndEOL() {
  if (CommentToEmit.empty() && CommentStream.GetNumBytesInBuffer() == 0) {
    OS << '\n';
    return;
  }

  StringRef Comments = CommentToEmit;

  assert(Comments.back() == '\n' && "Comment array not newline terminated");
  do {
    // Emit a line of comments.
    OS.PadToColumn(MAI->getCommentColumn());
    size_t Position = Comments.find('\n');
    OS << MAI->getCommentString() << ' ' << Comments.substr(0, Position)
       << '\n';

    Comments = Comments.substr(Position + 1);
  } while (!Comments.empty());

  CommentToEmit.clear();
}

void LC2KAsmStreamer::emitInstruction(const MCInst &Inst,
                                      const MCSubtargetInfo &STI) {
  if (CurrentSection != Section::Text)
    report_fatal_error("Instructions must come before .fills");

  beginWord();
  InstPrinter->printInst(&Inst, 0, "", STI, OS);
  emitEOL();
}

void LC2KAsmStreamer::emitLabel(MCSymbol *Symbol, SMLoc Loc) {
  if (CurrentLabel != nullptr)
    report_fatal_error("Cannot emit two labels in a row");

  MCStreamer::emitLabel(Symbol, Loc);
  CurrentLabel = Symbol;
  LabelWord[Symbol] = WordsEmitted;
}

void LC2KAsmStreamer::beginWord() {
  ++WordsEmitted;
  if (CurrentLabel == nullptr)
    return;

  CurrentLabel->print(OS, MAI);

  // Suffix set to "" in LC2KMCAsmInfo, autogenerated inst printer code
  // already adds '\t' before instruction
  OS << MAI->getLabelSuffix();

  CurrentLabel = nullptr;
}

void LC2KAsmStreamer::printSizeDirective(const MCSymbol *Symbol,
                                         uint64_t Words) {
  // .size takes words; the assembler stores the size in 8-bit bytes.
  OS << "\t.size\t";
  Symbol->print(OS, MAI);
  OS << ", " << Words;
  emitEOL();
}

void LC2KAsmStreamer::emitELFSize(MCSymbol *Symbol, const MCExpr *Value) {
  // AsmPrinter sizes a function as "end label - start label", emitting the
  // end label just before this call. LC2K assembly can't express a label
  // with no line after it, so print the size as the number of words between
  // the two labels, and drop the end label when this size is its only use.
  if (const auto *Sub = dyn_cast<MCBinaryExpr>(Value);
      Sub && Sub->getOpcode() == MCBinaryExpr::Sub) {
    const auto *End = dyn_cast<MCSymbolRefExpr>(Sub->getLHS());
    const auto *Start = dyn_cast<MCSymbolRefExpr>(Sub->getRHS());
    if (!End || !Start)
      return;
    auto EndIt = LabelWord.find(&End->getSymbol());
    auto StartIt = LabelWord.find(&Start->getSymbol());
    if (EndIt != LabelWord.end() && StartIt != LabelWord.end() &&
        EndIt->second >= StartIt->second)
      printSizeDirective(Symbol, EndIt->second - StartIt->second);
    if (&End->getSymbol() == CurrentLabel && CurrentLabel->isTemporary())
      CurrentLabel = nullptr;
    return;
  }

  // Everything else (global variables) is a constant size in 8-bit bytes.
  int64_t Bytes;
  if (Value->evaluateAsAbsolute(Bytes) && Bytes >= 0)
    printSizeDirective(Symbol, divideCeil(Bytes, 4));
}

void LC2KAsmStreamer::finishImpl() {
  if (CurrentLabel != nullptr)
    report_fatal_error("Dangling label");
}
