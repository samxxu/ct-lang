# 逐文件类型契约索引

> 主表：[type-spec.tsv](oo-type-spec.tsv)；本文件只做索引。

## `lib/core/Box.h.ct`

- `Box` → `Box` / `keep-factory` / naming=`ok` / pattern=`-`
- `ct_Box_hdr` → `BoxHdr` / `reclassify-row` / naming=`rename` / pattern=`-`

## `lib/core/Option.h.ct`

- `Option` → `Option` / `keep-factory` / naming=`ok` / pattern=`-`

## `lib/core/Result.h.ct`

- `Result` → `Result` / `keep-factory` / naming=`ok` / pattern=`-`

## `lib/core/Str.h.ct`

- `Str` → `Str` / `keep-factory` / naming=`ok` / pattern=`-`

## `lib/core/String.h.ct`

- `Map` → `Map` / `keep-factory` / naming=`ok` / pattern=`-`
- `Str` → `Str` / `keep-factory` / naming=`ok` / pattern=`-`
- `String` → `String` / `keep-factory` / naming=`ok` / pattern=`-`
- `ct_str_hdr` → `StrHdr` / `reclassify-row` / naming=`rename` / pattern=`-`

## `lib/core/Vec.h.ct`

- `Map` → `Map` / `keep-factory` / naming=`ok` / pattern=`-`
- `MapEntry` → `MapEntry` / `reclassify-row` / naming=`ok` / pattern=`-`
- `Vec` → `Vec` / `keep-factory` / naming=`ok` / pattern=`-`
- `ct_buf` → `Buf` / `reclassify-row` / naming=`rename` / pattern=`-`

## `lib/core/utf16/U16Str.h.ct`

- `U16Str` → `U16Str` / `keep-instance` / naming=`ok` / pattern=`-`

## `lib/core/utf16/U16String.h.ct`

- `String` → `String` / `keep-factory` / naming=`ok` / pattern=`-`
- `U16Str` → `U16Str` / `keep-instance` / naming=`ok` / pattern=`-`
- `U16String` → `U16String` / `keep-factory` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/ast/Arena.type.ct`

- `Arena` → `Arena` / `host-instance` / naming=`ok` / pattern=`-`
- `Node` → `Node` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/ast/CallTemps.type.ct`

- `CallTemps` → `CallTemps` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_ArgTemp` → `ArgTemp` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_CallTempsNs` → `CallTemps` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_OutConv` → `OutConv` / `keep-row` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/ast/NodeRef.type.ct`

- `NodeRef` → `NodeRef` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_NodeRefNs` → `NodeRefNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/ast/StrPool.type.ct`

- `StrPool` → `StrPool` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_StrPoolNs` → `StrPool` / `singleton-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/build/AmalgamWriter.h.ct`

- `AmalgamWriter` → `AmalgamWriter` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_AmalgamTrim` → `AmalgamTrim` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_AmalgamWriterScanNs` → `AmalgamWriterScanNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_AmalgamWriterTextNs` → `AmalgamWriterTextNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_tr_item` → `TrItem` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_tr_names` → `TrNames` / `keep-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/build/BuiltinLayer.type.ct`

- `BuiltinLayer` → `BuiltinLayer` / `merge-into-instance` / naming=`ok` / pattern=`-`
- `ct_BuiltinLayerNs` → `BuiltinLayer` / `merge-into-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/build/Cache.type.ct`

- `Cache` → `Cache` / `keep-factory` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/build/CcCommand.type.ct`

- `CcCommand` → `CcCommand` / `keep-row` / naming=`ok` / pattern=`-`
- `CcOptions` → `CcOptions` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_CcCommandNs` → `CcCommandNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/build/CheckBoundary.type.ct`

- `CheckBoundary` → `CheckBoundary` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_CheckBoundaryNs` → `CheckBoundaryNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/build/EmitBoundary.type.ct`

- `EmitBoundary` → `EmitBoundary` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_EmitBoundaryCfg` → `EmitBoundaryCfg` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_EmitBoundaryPlan` → `EmitBoundaryPlan` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_EmitBoundaryRun` → `EmitBoundaryRun` / `singleton-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/build/LowerBoundary.type.ct`

- `LowerBoundary` → `LowerBoundary` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_LowerBoundaryNs` → `LowerBoundaryNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_LowerBoundaryPlanNs` → `LowerBoundaryPlanNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/build/Module.h.ct`

- `BuildRun` → `BuildRun` / `keep-row` / naming=`ok` / pattern=`-`
- `Module` → `Module` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_ModuleBuild` → `ModuleBuild` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ModuleCc` → `ModuleCc` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ModuleFinish` → `ModuleFinish` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ModuleLayout` → `ModuleLayout` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ModuleLoad` → `ModuleLoad` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ModuleNs` → `ModuleNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_ModuleOptions` → `ModuleOptions` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ModulePaths` → `ModulePaths` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ModuleScan` → `ModuleScan` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ModuleSlices` → `ModuleSlices` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_ModuleUnits` → `ModuleUnits` / `keep-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/build/ModuleBoundary.type.ct`

- `ModuleBoundary` → `ModuleBoundary` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_CstdScanNs` → `CstdScanNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_ModuleBoundaryNs` → `ModuleBoundaryNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/build/UnitGraph.type.ct`

- `UnitGraph` → `UnitGraph` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_UnitGraphNs` → `UnitGraphNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_UnitGraphNsRec` → `UnitGraphNsRec` / `keep-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/cli/Driver.h.ct`

- `Command` → `Command` / `keep-row` / naming=`ok` / pattern=`-`
- `Driver` → `Driver` / `keep-instance` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/cli/SourceScan.type.ct`

- `SourceScan` → `SourceScan` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_SourceScanNs` → `SourceScanNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/diag/Diag.h.ct`

- `Diag` → `Diag` / `keep-factory` / naming=`ok` / pattern=`-`
- `Warn` → `Warn` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_DiagBanner` → `DiagBanner` / `singleton-instance` / naming=`rename` / pattern=`-`
- `DiagCfg` → `DiagCfg` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_DiagStats` → `DiagStats` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_DiagWarn` → `DiagWarn` / `singleton-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/diag/DiagRegistry.type.ct`

- `DiagCodeRow` → `DiagCodeRow` / `keep-row` / naming=`ok` / pattern=`-`
- `DiagRegistry` → `DiagRegistry` / `keep-row` / naming=`ok` / pattern=`-`
- `DiagWarnCodeRow` → `DiagWarnCodeRow` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_DiagCodeNs` → `DiagCodeNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/emit/DeclWriter.type.ct`

- `DeclWriter` → `DeclWriter` / `keep-instance` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/emit/EmitHeader.type.ct`

- `EmitHeader` → `EmitHeader` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_EmitHeaderNs` → `EmitHeaderNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/emit/EmitInvariant.type.ct`

- `EmitInvariant` → `EmitInvariant` / `keep-row` / naming=`ok` / pattern=`-`
- `Emitter` → `Emitter` / `keep-instance` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/emit/EmitWriters.h.ct`

- `EmitBuf` → `EmitBuf` / `keep-instance` / naming=`ok` / pattern=`-`
- `EmitWriters` → `EmitWriters` / `keep-row` / naming=`ok` / pattern=`-`
- `Emitter` → `Emitter` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_EmitArgTemp` → `EmitArgTemp` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitCall` → `EmitCall` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitCallTail` → `EmitCallTail` / `keep-instance` / naming=`rename` / pattern=`-`
- `EmitClosureHost` → `EmitClosure` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitCond` → `EmitCond` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitControl` → `EmitControl` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitExpr` → `EmitExpr` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitExprKind` → `EmitExprKind` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitFunc` → `EmitFunc` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitHoist` → `EmitHoist` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitInit` → `EmitInit` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitInline` → `EmitInline` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitMatch` → `EmitMatch` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitNode` → `EmitNode` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitRecipe` → `EmitRecipe` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitSlices` → `EmitSlices` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_EmitStmtDecl` → `EmitStmtDecl` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitStmtMisc` → `EmitStmtMisc` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitSupport` → `EmitSupport` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitTry` → `EmitTry` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitWritersNs` → `EmitWritersNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/emit/Emitter.h.ct`

- `Emitter` → `Emitter` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_EmitBind` → `EmitBind` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_EmitCfg` → `EmitCfg` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_EmitRun` → `Emitter` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/emit/EmitterCore.type.ct`

- `EmitAbi` → `EmitAbi` / `keep-row` / naming=`ok` / pattern=`-`
- `EmitAlloc` → `EmitAlloc` / `keep-row` / naming=`ok` / pattern=`-`
- `EmitClosure` → `EmitClosure` / `keep-row` / naming=`ok` / pattern=`-`
- `EmitEnv` → `EmitEnv` / `keep-row` / naming=`ok` / pattern=`-`
- `EmitFail` → `EmitFail` / `keep-row` / naming=`ok` / pattern=`-`
- `EmitGeneric` → `EmitGeneric` / `keep-row` / naming=`ok` / pattern=`-`
- `EmitHoistScratch` → `EmitHoistScratch` / `keep-row` / naming=`ok` / pattern=`-`
- `EmitIntoScratch` → `EmitIntoScratch` / `keep-row` / naming=`ok` / pattern=`-`
- `EmitMapScratch` → `EmitMapScratch` / `keep-row` / naming=`ok` / pattern=`-`
- `EmitModes` → `EmitModes` / `keep-row` / naming=`ok` / pattern=`-`
- `EmitParseScratch` → `EmitParseScratch` / `keep-row` / naming=`ok` / pattern=`-`
- `EmitUnitView` → `EmitUnitView` / `keep-row` / naming=`ok` / pattern=`-`
- `Emitter` → `Emitter` / `keep-instance` / naming=`ok` / pattern=`-`
- `WriterContext` → `WriterContext` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_EmitName` → `EmitName` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/emit/EmitterMapText.type.ct`

- `EmitterMapText` → `EmitterMapText` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_EmitMapTextNs` → `EmitMapTextNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/emit/EmitterQuery.type.ct`

- `EmitterQuery` → `EmitterQuery` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_EmitQueryNs` → `EmitQueryNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/emit/EmitterText.type.ct`

- `EmitterText` → `EmitterText` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_EmitTextNs` → `EmitTextNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/emit/EmitterTry.type.ct`

- `Emitter` → `Emitter` / `keep-instance` / naming=`ok` / pattern=`-`
- `EmitterTry` → `EmitterTry` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/emit/EntryWriter.h.ct`

- `EntryWriter` → `EntryWriter` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_EntryMap` → `EntryMap` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_EntryText` → `EntryText` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/emit/Init.type.ct`

- `Init` → `Init` / `move-state-static` / naming=`ok` / pattern=`-`
- `ct_InitNs` → `Init` / `static-to-instance-or-pure` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/emit/LirPrint.type.ct`

- `LirPrint` → `LirPrint` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_LirCond` → `LirCond` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_LirExpr` → `LirExpr` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_LirExprLeaf` → `LirExprLeaf` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_LirPrinter` → `LirPrinter` / `keep-factory` / naming=`rename` / pattern=`-`
- `ct_LirStmt` → `LirStmt` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_LirStmtArm` → `LirStmtArm` / `keep-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/emit/ShellWriter.type.ct`

- `ShellWriter` → `ShellWriter` / `keep-instance` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/grammar/CallSite.type.ct`

- `CallSite` → `CallSite` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/grammar/Expr.h.ct`

- `Expr` → `Expr` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_ExprAtom` → `ExprAtom` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprChain` → `ExprChain` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprConvert` → `ExprConvert` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprNs` → `ExprNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_ExprPostfix` → `ExprPostfix` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprScan` → `ExprScan` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprTemplate` → `ExprTemplate` / `keep-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/grammar/ExprAdtCtor.h.ct`

- `ct_ExprAdtCtor` → `ExprAdtCtor` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_ExprAdtCtorNs` → `ExprAdtCtor` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/grammar/ExprBinding.type.ct`

- `Expr` → `Expr` / `keep-instance` / naming=`ok` / pattern=`-`
- `ExprBinding` → `ExprBinding` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/grammar/ExprCallCheck.type.ct`

- `Expr` → `Expr` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_ExprCallCheck` → `ExprCallCheck` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_ExprCallCheckNs` → `ExprCallCheck` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/grammar/ExprClosure.type.ct`

- `Expr` → `Expr` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_ExprClosure` → `ExprClosure` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprClosureNs` → `ExprClosure` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/grammar/ExprCore.type.ct`

- `Expr` → `Expr` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_ExprAdtCtor` → `ExprAdtCtor` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_ExprAtom` → `ExprAtom` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprCallCheck` → `ExprCallCheck` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_ExprChain` → `ExprChain` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprClosure` → `ExprClosure` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprConvert` → `ExprConvert` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprCoreNs` → `ExprCoreNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_ExprInstantiate` → `ExprInstantiate` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprModes` → `ExprModes` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_ExprOptional` → `ExprOptional` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprPostfix` → `ExprPostfix` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprScan` → `ExprScan` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprSlices` → `ExprSlices` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_ExprStaticType` → `ExprStaticType` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_ExprSubscript` → `ExprSubscript` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_ExprTables` → `ExprTables` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_ExprTemplate` → `ExprTemplate` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprTypeParse` → `ExprTypeParse` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_ExprTypes` → `ExprTypes` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_ExprWire` → `ExprWire` / `keep-row` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/grammar/ExprInstantiate.type.ct`

- `Expr` → `Expr` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_ExprInstantiate` → `ExprInstantiate` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprInstantiateNs` → `ExprInstantiate` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/grammar/ExprNewObject.type.ct`

- `ExprNewObject` → `ExprNewObject` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/grammar/ExprOptional.type.ct`

- `ct_ExprOptional` → `ExprOptional` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprOptionalNs` → `ExprOptional` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/grammar/ExprPure.type.ct`

- `ExprPure` → `ExprPure` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_ExprPureNs` → `ExprPureNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/grammar/ExprRecvMut.type.ct`

- `ExprRecvMut` → `ExprRecvMut` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/grammar/ExprStaticType.type.ct`

- `Expr` → `Expr` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_ExprStaticType` → `ExprStaticType` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_ExprStaticTypeNs` → `ExprStaticType` / `singleton-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/grammar/ExprSubscript.type.ct`

- `ct_ExprSubscript` → `ExprSubscript` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_ExprSubscriptLookupNs` → `Expr` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`
- `ct_ExprSubscriptNs` → `Expr` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/grammar/ExprTraitInst.type.ct`

- `ExprTraitInst` → `ExprTraitInst` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/grammar/ExprTry.type.ct`

- `ExprTry` → `ExprTry` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/grammar/ExprTypeParse.type.ct`

- `Expr` → `Expr` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_ExprTypeParse` → `ExprTypeParse` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_ExprTypeParseNs` → `ExprTypeParse` / `singleton-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/grammar/ExprTypeText.type.ct`

- `ExprTypeText` → `ExprTypeText` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_ExprTypeTextNs` → `ExprTypeTextNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_ExprTypeTextSubstNs` → `ExprTypeTextSubstNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/grammar/ExprTypes.h.ct`

- `Expr` → `Expr` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_ExprTypes` → `ExprTypes` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_ExprTypesNs` → `ExprTypes` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/grammar/MapBuild.h.ct`

- `MapBuild` → `MapBuild` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_MapBuildNs` → `MapBuildNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/grammar/Mem2Writes.type.ct`

- `Mem2Writes` → `Mem2Writes` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_Mem2WritesNs` → `Arena` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`
- `ct_mem2_arg` → `Mem2Arg` / `reclassify-row` / naming=`rename` / pattern=`-`
- `ct_mem2_call` → `Mem2Call` / `reclassify-row` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/grammar/ParseSupport.h.ct`

- `ParseSupport` → `ParseSupport` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_PsDiag` → `PsDiag` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_PsFlags` → `PsFlags` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_PsLeakHooks` → `PsLeakHooks` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_PsLeakNs` → `PsLeakNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_PsMemProbe` → `PsMemProbe` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_PsOwnHooks` → `PsOwnHooks` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_PsOwnNs` → `PsOwnNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_PsProbeNs` → `PsProbe` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_PsSem` → `PsSem` / `move-state-static` / naming=`rename` / pattern=`-`
- `ct_PsTyExtra` → `PsTyExtra` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_PsTyHooks` → `PsTyHooks` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_PsTyNs` → `PsTy` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_PsUtilNs` → `PsUtil` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_PsWire` → `PsWire` / `keep-row` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/grammar/ParseUnit.h.ct`

- `ParseUnit` → `ParseUnit` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_ParseUnitOpts` → `ParseUnitOpts` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_PuCfg` → `PuCfg` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_PuFail` → `PuFail` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_PuImports` → `PuImports` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_PuTables` → `PuTables` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_PuUnit` → `PuUnit` / `singleton-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/grammar/Parser.h.ct`

- `Parser` → `Parser` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_ParseBody` → `ParseBody` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ParseDecl` → `ParseDecl` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ParseEnum` → `ParseEnum` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ParseGeneric` → `ParseGeneric` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ParseImpl` → `ParseImpl` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ParseSlices` → `ParseSlices` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_ParseState` → `ParseState` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_ParseTables` → `ParseTables` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_ParseTrait` → `ParseTrait` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ParserApiNs` → `Parser` / `merge-into-owner` / naming=`rename` / pattern=`-`
- `ct_ParserCallNs` → `Parser` / `merge-into-owner` / naming=`rename` / pattern=`-`
- `ct_ParserScratch` → `ParserScratch` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_ParserWire` → `ParserWire` / `keep-row` / naming=`rename` / pattern=`-`
- `pattern` → `none` / `drop-phantom-row` / naming=`drop` / pattern=`-`
- `struct` → `none` / `drop-phantom-row` / naming=`drop` / pattern=`-`
- `union` → `none` / `drop-phantom-row` / naming=`drop` / pattern=`-`

## `selfhost/ct-ast/grammar/PrecedenceChain.type.ct`

- `PrecedenceChain` → `PrecedenceChain` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/grammar/StdTable.type.ct`

- `ParseSupport` → `ParseSupport` / `keep-instance` / naming=`ok` / pattern=`-`
- `StdRow` → `StdRow` / `keep-row` / naming=`ok` / pattern=`-`
- `StdTable` → `StdTable` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/grammar/Stmt.h.ct`

- `Stmt` → `Stmt` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_StmtAgg` → `StmtAgg` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_StmtAggNs` → `StmtAggNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_StmtAssign` → `StmtAssign` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_StmtBrace` → `StmtBrace` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_StmtOwn` → `StmtOwn` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_StmtSpecial` → `StmtSpecial` / `keep-instance` / naming=`rename` / pattern=`-`
- `too` → `none` / `drop-phantom-row` / naming=`drop` / pattern=`-`

## `selfhost/ct-ast/grammar/StmtControl.type.ct`

- `ct_StmtControl` → `StmtControl` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_StmtControlNs` → `StmtControl` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/grammar/StmtCore.type.ct`

- `LabelRow` → `LabelRow` / `keep-row` / naming=`ok` / pattern=`-`
- `Stmt` → `Stmt` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_StmtAgg` → `StmtAgg` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_StmtAssign` → `StmtAssign` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_StmtBrace` → `StmtBrace` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_StmtControl` → `StmtControl` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_StmtDecl` → `StmtDecl` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_StmtDefer` → `StmtDefer` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_StmtJump` → `StmtJump` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_StmtLoop` → `StmtLoop` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_StmtMatch` → `StmtMatch` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_StmtOwn` → `StmtOwn` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_StmtSlices` → `StmtSlices` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_StmtSpecial` → `StmtSpecial` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_StmtSwitch` → `StmtSwitch` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_StmtUninit` → `StmtUninit` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_StmtWire` → `StmtWire` / `keep-row` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/grammar/StmtDefer.type.ct`

- `Stmt` → `Stmt` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_StmtDefer` → `StmtDefer` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_StmtDeferNs` → `StmtDefer` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/grammar/StmtLoop.type.ct`

- `Stmt` → `Stmt` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_StmtLoop` → `StmtLoop` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_StmtLoopNs` → `StmtLoop` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/grammar/StmtMatch.type.ct`

- `PatBind` → `PatBind` / `keep-row` / naming=`ok` / pattern=`-`
- `PatCtx` → `PatCtx` / `keep-row` / naming=`ok` / pattern=`-`
- `PatGroup` → `PatGroup` / `host-instance` / naming=`ok` / pattern=`-`
- `Stmt` → `Stmt` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_MatchArmNs` → `MatchArmNs` / `keep-static-shared` / naming=`rename` / pattern=`-`
- `ct_MatchGroupNs` → `PatGroup` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`
- `ct_StmtMatch` → `StmtMatch` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_StmtMatchNs` → `StmtMatch` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/grammar/StmtRangeScan.type.ct`

- `StmtRangeScan` → `StmtRangeScan` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_StmtRangeScanNs` → `TokenStream` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/grammar/StmtRangeText.type.ct`

- `StmtRangeText` → `StmtRangeText` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_StmtRangeTextNs` → `Symbols` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/grammar/StmtScope.type.ct`

- `StmtScope` → `StmtScope` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_StmtScopeNs` → `Symbols` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/grammar/StmtSwitch.type.ct`

- `Stmt` → `Stmt` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_StmtSwitch` → `StmtSwitch` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_StmtSwitchNs` → `StmtSwitch` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/grammar/StmtUninit.type.ct`

- `ct_StmtUninit` → `StmtUninit` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_StmtUninitNs` → `StmtUninit` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/grammar/TypeChk.type.ct`

- `TypeChk` → `TypeChk` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_ChkHost` → `ChkHost` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_ChkPos` → `ChkPos` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_TypeChkNs` → `ChkPos` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/grammar/TypeSpelling.type.ct`

- `TypeSpelling` → `TypeSpelling` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/lex/Lexer.type.ct`

- `Lexer` → `Lexer` / `keep-instance` / naming=`ok` / pattern=`-`
- `TokView` → `TokView` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_LexCursor` → `LexCursor` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_LexToken` → `LexToken` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_LexView` → `LexView` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_LexerNs` → `LexerNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/lex/TokenStream.type.ct`

- `TokenStream` → `TokenStream` / `host-instance` / naming=`ok` / pattern=`-`
- `ct_TsSnap` → `TsSnap` / `keep-row` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/lir/CleanupPlanner.type.ct`

- `CleanupPlanner` → `CleanupPlanner` / `keep-row` / naming=`ok` / pattern=`-`
- `LowerSession` → `LowerSession` / `keep-instance` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/lir/LModule.type.ct`

- `LModule` → `LModule` / `host-instance` / naming=`ok` / pattern=`-`
- `LModulePlan` → `LModulePlan` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_LmodBase` → `LmodBase` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_LmodBody` → `LModule` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`
- `ct_LmodFunc` → `LModule` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`
- `ct_LmodPlanRows` → `LModule` / `move-state-static` / naming=`rename` / pattern=`-`
- `ct_LmodTypes` → `LModule` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`
- `ct_lshellrow` → `LShellRow` / `keep-row` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/lir/LModuleTypes.type.ct`

- `LMapRow` → `LMapRow` / `keep-row` / naming=`ok` / pattern=`-`
- `LModule` → `LModule` / `host-instance` / naming=`ok` / pattern=`-`
- `LModulePlan` → `LModulePlan` / `keep-instance` / naming=`ok` / pattern=`-`
- `LModuleTypes` → `LModuleTypes` / `keep-row` / naming=`ok` / pattern=`-`
- `LSpellRow` → `LSpellRow` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_lblock` → `LBlock` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_lcleanup` → `LCleanup` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_lexpr` → `LExpr` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_lfunc` → `LFunc` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_lparam` → `LParam` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_lrawc` → `LRawC` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_lscope` → `LScope` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_lspan` → `LSpan` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_lstmt` → `LStmt` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_ltemp` → `LTemp` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_ltype` → `LType` / `keep-row` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/lir/LirExpect.type.ct`

- `LirExpect` → `LirExpect` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_LverNs1` → `LverNs1` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_LverNs2` → `LverNs1` / `singleton-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/lir/Lower.h.ct`

- `LowerConfig` → `LowerConfig` / `keep-row` / naming=`ok` / pattern=`-`
- `LowerSession` → `LowerSession` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_LwHostNs1` → `LwHostNs1` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_LwHostNs2` → `LwHostNs1` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_LwSessionFactory` → `LwSessionFactory` / `singleton-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/lir/LowerEntry.type.ct`

- `LowerEntry` → `LowerEntry` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_LwEntryNs1` → `LwEntryNs1` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_LwEntryNs2` → `LwEntryNs2` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/lir/LowerExpr.type.ct`

- `LowerExpr` → `LowerExpr` / `keep-row` / naming=`ok` / pattern=`-`
- `LowerSession` → `LowerSession` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_LwExprNs` → `LwExprNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_cond_text` → `CondText` / `keep-row` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/lir/LowerSession.type.ct`

- `LowerCursor` → `LowerCursor` / `keep-row` / naming=`ok` / pattern=`-`
- `LowerFlags` → `LowerFlags` / `keep-row` / naming=`ok` / pattern=`-`
- `LowerHooks` → `LowerHooks` / `keep-row` / naming=`ok` / pattern=`-`
- `LowerLoops` → `LowerLoops` / `keep-row` / naming=`ok` / pattern=`-`
- `LowerSession` → `LowerSession` / `keep-instance` / naming=`ok` / pattern=`-`
- `LowerTables` → `LowerTables` / `keep-row` / naming=`ok` / pattern=`-`
- `LowerWalk` → `LowerWalk` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_closure_binding` → `ClosureBinding` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_closure_table` → `ClosureTable` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_hoist_ref` → `HoistRef` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_hoist_ref_table` → `HoistRefTable` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_hoist_slot` → `HoistSlot` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_hoist_slot_table` → `HoistSlotTable` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_into_slot` → `IntoSlot` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_into_table` → `IntoTable` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_own_local` → `OwnLocal` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_own_table` → `OwnTable` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_param_own` → `ParamOwn` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_param_table` → `ParamTable` / `keep-row` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/lir/LowerStmt.type.ct`

- `LowerSession` → `LowerSession` / `keep-instance` / naming=`ok` / pattern=`-`
- `LowerStmt` → `LowerStmt` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/lir/LowerTypes.type.ct`

- `LowerSession` → `LowerSession` / `keep-instance` / naming=`ok` / pattern=`-`
- `LowerTypes` → `LowerTypes` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_LwTypesNs1` → `LwTypesNs1` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_LwTypesNs2` → `LwTypesNs2` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_lw_container_prefix` → `LwContainerPrefix` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_lw_own_type` → `LwOwnType` / `keep-row` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/main.ct`

- `MainNs` → `MainNs` / `pure-namespace` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/pkg/Pkg.h.ct`

- `ct_PkgCommandNs` → `PkgCommandNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/pkg/PkgGit.type.ct`

- `PkgGit` → `PkgGit` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_PkgGitNs` → `PkgGitNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/pkg/PkgIndex.type.ct`

- `PkgIndex` → `PkgIndex` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_IndexModelNs` → `IndexModelNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/pkg/PkgInstall.type.ct`

- `PkgInstall` → `PkgInstall` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_Cache` → `Cache` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_Fetched` → `Fetched` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_GitFetcher` → `GitFetcher` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_InstallPlanner` → `InstallPlanner` / `keep-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/pkg/PkgLock.type.ct`

- `LockParsedRow` → `LockParsedRow` / `keep-row` / naming=`ok` / pattern=`-`
- `LockRow` → `LockRow` / `keep-row` / naming=`ok` / pattern=`-`
- `PkgLock` → `PkgLock` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_PkgLockNs` → `PkgLockNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/pkg/PkgMeta.type.ct`

- `DepList` → `DepList` / `keep-row` / naming=`ok` / pattern=`-`
- `IndexRow` → `IndexRow` / `keep-row` / naming=`ok` / pattern=`-`
- `PkgMeta` → `PkgMeta` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_PkgMetaIndexNs` → `PkgMetaIndexNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_PkgMetaNs` → `PkgMetaNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/pkg/PkgStore.type.ct`

- `PkgStore` → `PkgStore` / `keep-row` / naming=`ok` / pattern=`-`
- `Sha256` → `Sha256` / `keep-row` / naming=`ok` / pattern=`-`
- `ShaPaths` → `ShaPaths` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_PkgShaNs` → `PkgShaNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_PkgShaNsRec` → `PkgShaNsRec` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_PkgStoreNs` → `PkgStoreNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_PkgStoreNsRec` → `PkgStoreNsRec` / `keep-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/pkg/PkgText.h.ct`

- `Pkg` → `Pkg` / `keep-row` / naming=`ok` / pattern=`-`
- `PkgRec` → `PkgRec` / `keep-row` / naming=`ok` / pattern=`-`
- `PkgText` → `PkgText` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_LockBuffer` → `LockBuffer` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_PkgTextBufNs` → `PkgTextBufNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_PkgTextNs` → `PkgTextNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_RecBuffer` → `RecBuffer` / `keep-row` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/program/AbiPlan.type.ct`

- `AbiMethod` → `AbiMethod` / `keep-row` / naming=`ok` / pattern=`-`
- `AbiPlan` → `AbiPlan` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_AbiPlanNs` → `AbiPlan` / `singleton-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/program/BuildApi.h.ct`

- `BuildApi` → `BuildApi` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_BuildApiNs` → `BuildApiNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_BuildTextNs` → `BuildTextNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/program/BuildCtx.type.ct`

- `BuildCtx` → `BuildCtx` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_BuildCtxNs` → `BuildCtxNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/program/ImportTable.type.ct`

- `ImportTable` → `ImportTable` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/program/MapTable.type.ct`

- `Call` → `Call` / `keep-row` / naming=`ok` / pattern=`-`
- `MapBind` → `MapBind` / `keep-row` / naming=`ok` / pattern=`-`
- `MapTable` → `MapTable` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/program/Program.type.ct`

- `Program` → `Program` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/program/RunOptions.type.ct`

- `RunOptions` → `RunOptions` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/program/Unit.type.ct`

- `Unit` → `Unit` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/program/UnitTable.type.ct`

- `UnitTable` → `UnitTable` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/semantics/BuildChecks.type.ct`

- `BuildChecks` → `BuildChecks` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_BuildChecksAbiNs` → `BuildChecksAbiNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_BuildChecksNs` → `BuildChecksNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/semantics/CheckEntry.type.ct`

- `CheckEntry` → `CheckEntry` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_CheckEntryNs` → `CheckOpts` / `merge-into-owner` / naming=`rename` / pattern=`-`
- `ct_CheckOpts` → `CheckOpts` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_CheckPoint` → `CheckPoint` / `keep-row` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/semantics/DiagApi.type.ct`

- `DiagApi` → `DiagApi` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_DiagApiNs` → `DiagApiNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_DiagWarnNs` → `DiagWarnNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/semantics/Memory.type.ct`

- `Memory` → `Memory` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_LeakState` → `LeakState` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_OwnTable` → `OwnTable` / `keep-row` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/semantics/OwnershipPlanner.type.ct`

- `FldSnap` → `FldSnap` / `keep-row` / naming=`ok` / pattern=`-`
- `StrRetain` → `StrRetain` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_OwnBlock` → `OwnBlock` / `keep-static-helper` / naming=`rename` / pattern=`-`
- `ct_OwnClass` → `OwnClass` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_OwnDecl` → `OwnHost` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`
- `ct_OwnFind` → `OwnFind` / `keep-static-helper` / naming=`rename` / pattern=`-`
- `ct_OwnHost` → `OwnHost` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_OwnPlanner` → `OwnPlanner` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_OwnRec` → `OwnHost` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`
- `ct_OwnRet` → `OwnRet` / `keep-static-helper` / naming=`rename` / pattern=`-`
- `ct_OwnRows` → `OwnRows` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_OwnRowsPush` → `OwnRowsPush` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_OwnSession` → `OwnSession` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_OwnText` → `OwnText` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_OwnType` → `OwnType` / `singleton-instance` / naming=`rename` / pattern=`-`
- `sb_block_row` → `SbBlockRow` / `keep-row` / naming=`rename` / pattern=`-`
- `sb_field_row` → `SbFieldRow` / `keep-row` / naming=`rename` / pattern=`-`
- `sb_live_row` → `SbLiveRow` / `keep-row` / naming=`rename` / pattern=`-`
- `sb_local_row` → `SbLocalRow` / `keep-row` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/semantics/ParseBoundary.h.ct`

- `ParseBoundary` → `ParseBoundary` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_BndCfg` → `BndCfg` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_BndImports` → `BndImports` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_BndScan` → `BndScan` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_BndTables` → `BndTables` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_BndUnit` → `BndUnit` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/semantics/ParseEntry.h.ct`

- `ParseEntry` → `ParseEntry` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_PeEntry` → `PeEntry` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/semantics/TraitSlot.type.ct`

- `TraitSlot` → `TraitSlot` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_TraitSlotNs` → `TraitSlot` / `singleton-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/semantics/TypeCheck.type.ct`

- `TypeCheck` → `TypeCheck` / `host-instance` / naming=`ok` / pattern=`-`
- `ct_TypeCheckNs` → `TypeCheck` / `singleton-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/semantics/TypeInfer.type.ct`

- `TypeInfer` → `TypeInfer` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_TypeInfer` → `TypeInfer` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_TypeInferBox` → `TypeInferBox` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_TypeInferIface` → `TypeInferIface` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_TypeInferNode` → `TypeInferNode` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_TypeInferNodeExtra` → `TypeInferNodeExtra` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_TypeInferQuery` → `TypeCheck` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/semantics/TypeInitRewrite.type.ct`

- `TypeInitRewrite` → `TypeInitRewrite` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_TypeInitRewriteNs` → `TypeInitRewrite` / `singleton-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/source/Intern.h.ct`

- `Intern` → `Intern` / `singleton-instance` / naming=`ok` / pattern=`-`
- `ct_InternNs` → `Intern` / `singleton-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/source/LineIndex.type.ct`

- `LineIndex` → `LineIndex` / `host-instance` / naming=`ok` / pattern=`-`
- `ct_LineIndexNs` → `LineIndex` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/source/Pos.type.ct`

- `Pos` → `Pos` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_PosNs` → `PosNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/source/Sh.h.ct`

- `Sh` → `Sh` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_ScratchNs` → `Scratch` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_TextNs` → `TextNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/source/SourceFile.type.ct`

- `SourceFile` → `SourceFile` / `host-instance` / naming=`ok` / pattern=`-`
- `ct_SourceFileNs` → `SourceFile` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/source/Span.type.ct`

- `Span` → `Span` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_SpanNs` → `SpanNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/symbols/Limits.type.ct`

- `Limits` → `Limits` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/symbols/Symbols.type.ct`

- `Adt` → `Adt` / `keep-row` / naming=`ok` / pattern=`-`
- `AdtField` → `AdtField` / `keep-row` / naming=`ok` / pattern=`-`
- `AdtReg` → `AdtReg` / `keep-row` / naming=`ok` / pattern=`-`
- `AdtTable` → `AdtTable` / `keep-row` / naming=`ok` / pattern=`-`
- `AdtVariant` → `AdtVariant` / `keep-row` / naming=`ok` / pattern=`-`
- `AliasExport` → `AliasExport` / `keep-instance` / naming=`ok` / pattern=`-`
- `AliasRow` → `AliasRow` / `keep-row` / naming=`ok` / pattern=`-`
- `AliasTable` → `AliasTable` / `keep-row` / naming=`ok` / pattern=`-`
- `BareTable` → `BareTable` / `keep-row` / naming=`ok` / pattern=`-`
- `BareTypeRow` → `BareTypeRow` / `keep-row` / naming=`ok` / pattern=`-`
- `CNameRow` → `CNameRow` / `keep-row` / naming=`ok` / pattern=`-`
- `CNameTable` → `CNameTable` / `keep-instance` / naming=`ok` / pattern=`-`
- `Closure` → `Closure` / `keep-row` / naming=`ok` / pattern=`-`
- `Field` → `Field` / `keep-row` / naming=`ok` / pattern=`-`
- `FieldSet` → `FieldSet` / `keep-row` / naming=`ok` / pattern=`-`
- `Fn` → `Fn` / `keep-row` / naming=`ok` / pattern=`-`
- `FnParam` → `FnParam` / `keep-row` / naming=`ok` / pattern=`-`
- `FnParamSet` → `FnParamSet` / `keep-row` / naming=`ok` / pattern=`-`
- `FnRegistry` → `FnRegistry` / `keep-instance` / naming=`ok` / pattern=`-`
- `FnTable` → `FnTable` / `keep-row` / naming=`ok` / pattern=`-`
- `GenericInst` → `GenericInst` / `keep-row` / naming=`ok` / pattern=`-`
- `ImplReg` → `ImplReg` / `keep-instance` / naming=`ok` / pattern=`-`
- `ImportAliasTable` → `ImportAliasTable` / `keep-instance` / naming=`ok` / pattern=`-`
- `InstReg` → `InstReg` / `keep-instance` / naming=`ok` / pattern=`-`
- `MethAnn` → `MethAnn` / `keep-row` / naming=`ok` / pattern=`-`
- `MethParam` → `MethParam` / `keep-row` / naming=`ok` / pattern=`-`
- `MethParamSet` → `MethParamSet` / `keep-row` / naming=`ok` / pattern=`-`
- `MethodSig` → `MethodSig` / `keep-row` / naming=`ok` / pattern=`-`
- `ParseCtx` → `ParseCtx` / `keep-instance` / naming=`ok` / pattern=`-`
- `Registries` → `Registries` / `keep-row` / naming=`ok` / pattern=`-`
- `Scope` → `Scope` / `keep-instance` / naming=`ok` / pattern=`-`
- `ScopeStack` → `ScopeStack` / `keep-row` / naming=`ok` / pattern=`-`
- `StructDef` → `StructDef` / `keep-row` / naming=`ok` / pattern=`-`
- `StructImpl` → `StructImpl` / `keep-row` / naming=`ok` / pattern=`-`
- `StructInst` → `StructInst` / `keep-row` / naming=`ok` / pattern=`-`
- `StructTable` → `StructTable` / `keep-row` / naming=`ok` / pattern=`-`
- `StructTmpl` → `StructTmpl` / `keep-row` / naming=`ok` / pattern=`-`
- `Symbols` → `Symbols` / `host-instance` / naming=`ok` / pattern=`-`
- `TmplReg` → `TmplReg` / `keep-instance` / naming=`ok` / pattern=`-`
- `Trait` → `Trait` / `keep-row` / naming=`ok` / pattern=`-`
- `TypeAlias` → `TypeAlias` / `keep-row` / naming=`ok` / pattern=`-`
- `TypeRow` → `TypeRow` / `keep-row` / naming=`ok` / pattern=`-`
- `TypeTable` → `TypeTable` / `keep-instance` / naming=`ok` / pattern=`-`
- `Var` → `Var` / `keep-row` / naming=`ok` / pattern=`-`
- `VarTable` → `VarTable` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_SymRows` → `SymRows` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/symbols/SymbolsTypeText.type.ct`

- `SymbolsTypeText` → `SymbolsTypeText` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_TypeInstNs` → `TypeInstNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_TypeTextNs` → `TypeTextNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/tir/TBuilder.type.ct`

- `BuildContext` → `BuildContext` / `keep-row` / naming=`ok` / pattern=`-`
- `TBuilder` → `TBuilder` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_BlockBuilder` → `BlockBuilder` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprBuilder` → `ExprBuilder` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_StmtBuilder` → `StmtBuilder` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_TbState` → `TbState` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_TirEntry` → `TirEntry` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_TypeBuilder` → `TypeBuilder` / `keep-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/tir/TGraph.h.ct`

- `TGraph` → `TGraph` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_TgNs` → `Layers` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`
- `ct_layers` → `Layers` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_lneed` → `LNeed` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_tedge` → `Tedge` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_tnode` → `Tnode` / `keep-row` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/tir/TModule.type.ct`

- `TModule` → `TModule` / `host-instance` / naming=`ok` / pattern=`view`
- `ct_TmodAdt` → `TModule` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`
- `ct_TmodBody` → `TModule` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`
- `ct_TmodInsts` → `TModule` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`
- `ct_TmodLinks` → `TModule` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`
- `ct_TmodStore` → `TModule` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`
- `ct_TmodTypes` → `TModule` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/tir/TModuleTypes.type.ct`

- `TModule` → `TModule` / `host-instance` / naming=`ok` / pattern=`view`
- `TModuleTypes` → `TModuleTypes` / `keep-row` / naming=`ok` / pattern=`-`
- `TirAdt` → `TirAdt` / `keep-row` / naming=`ok` / pattern=`-`
- `TirBody` → `TirBody` / `keep-row` / naming=`ok` / pattern=`-`
- `TirFiles` → `TirFiles` / `keep-row` / naming=`ok` / pattern=`-`
- `TirPools` → `TirPools` / `keep-row` / naming=`ok` / pattern=`-`
- `TirStats` → `TirStats` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_tadt` → `Tadt` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_tadtfield` → `Tadtfield` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_tadvariant` → `Tadvariant` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_tcleanup` → `Tcleanup` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_tdecl` → `Tdecl` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_texpr` → `Texpr` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_tfieldinfo` → `Tfieldinfo` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_tinst` → `Tinst` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_tmark` → `Tmark` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_tmember` → `Tmember` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_troot` → `Troot` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_tscope` → `Tscope` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_tspan` → `Tspan` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_tstmt` → `Tstmt` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_tstruct` → `Tstruct` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_ttype` → `Ttype` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_tunit` → `Tunit` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_tvar` → `Tvar` / `keep-row` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/tir/Verifier.type.ct`

- `Verifier` → `Verifier` / `move-state-static` / naming=`ok` / pattern=`-`

