# 逐文件类型契约索引

> 主表：[type-spec.tsv](oo-type-spec.tsv)；本文件只做索引。

## `lib/core/Box.h.ct`

- `Box` → `Box` / `keep-factory` / naming=`ok` / pattern=`-`
- `ct_Box_hdr` → `ct_Box_hdr` / `reclassify-row` / naming=`rename` / pattern=`-`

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
- `ct_str_hdr` → `ct_str_hdr` / `reclassify-row` / naming=`rename` / pattern=`-`

## `lib/core/Vec.h.ct`

- `Map` → `Map` / `keep-factory` / naming=`ok` / pattern=`-`
- `MapEntry` → `MapEntry` / `reclassify-row` / naming=`ok` / pattern=`-`
- `Vec` → `Vec` / `keep-factory` / naming=`ok` / pattern=`-`
- `ct_buf` → `ct_buf` / `reclassify-row` / naming=`rename` / pattern=`-`

## `lib/core/utf16/U16Str.h.ct`

- `U16Str` → `U16Str` / `keep-instance` / naming=`ok` / pattern=`-`

## `lib/core/utf16/U16String.h.ct`

- `String` → `String` / `keep-factory` / naming=`ok` / pattern=`-`
- `U16Str` → `U16Str` / `keep-instance` / naming=`ok` / pattern=`-`
- `U16String` → `U16String` / `keep-factory` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/ast/Arena.h.ct`

- `Arena` → `Arena` / `host-instance` / naming=`ok` / pattern=`-`
- `Node` → `Node` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/ast/CallTemps.h.ct`

- `CallTemps` → `CallTemps` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_ArgTemp` → `ct_ArgTemp` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_CallTempsNs` → `CallTemps` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_OutConv` → `ct_OutConv` / `keep-row` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/ast/NodeRef.h.ct`

- `NodeRef` → `NodeRef` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_NodeRefNs` → `ct_NodeRefNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/ast/StrPool.h.ct`

- `StrPool` → `StrPool` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_StrPoolNs` → `StrPool` / `singleton-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/build/AmalgamWriter.h.ct`

- `AmalgamWriter` → `AmalgamWriter` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_AmalgamTrim` → `ct_AmalgamTrim` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_AmalgamWriterScanNs` → `ct_AmalgamWriterScanNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_AmalgamWriterTextNs` → `ct_AmalgamWriterTextNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_tr_item` → `ct_tr_item` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_tr_names` → `ct_tr_names` / `keep-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/build/BuiltinLayer.h.ct`

- `BuiltinLayer` → `BuiltinLayer` / `merge-into-instance` / naming=`ok` / pattern=`-`
- `ct_BuiltinLayerNs` → `BuiltinLayer` / `merge-into-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/build/Cache.h.ct`

- `Cache` → `Cache` / `keep-factory` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/build/CcCommand.h.ct`

- `CcCommand` → `CcCommand` / `keep-row` / naming=`ok` / pattern=`-`
- `CcOptions` → `CcOptions` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_CcCommandNs` → `ct_CcCommandNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/build/CheckBoundary.h.ct`

- `CheckBoundary` → `CheckBoundary` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_CheckBoundaryNs` → `ct_CheckBoundaryNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/build/EmitBoundary.h.ct`

- `EmitBoundary` → `EmitBoundary` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_EmitBoundaryCfg` → `EmitBoundaryCfg` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_EmitBoundaryPlan` → `EmitBoundaryPlan` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_EmitBoundaryRun` → `EmitBoundaryRun` / `singleton-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/build/LowerBoundary.h.ct`

- `LowerBoundary` → `LowerBoundary` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_LowerBoundaryNs` → `ct_LowerBoundaryNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_LowerBoundaryPlanNs` → `ct_LowerBoundaryPlanNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/build/Module.h.ct`

- `BuildRun` → `BuildRun` / `keep-row` / naming=`ok` / pattern=`-`
- `Module` → `Module` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_ModuleBuild` → `ct_ModuleBuild` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ModuleCc` → `ct_ModuleCc` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ModuleFinish` → `ct_ModuleFinish` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ModuleLayout` → `ct_ModuleLayout` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ModuleLoad` → `ct_ModuleLoad` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ModuleNs` → `ct_ModuleNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_ModuleOptions` → `ct_ModuleOptions` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ModulePaths` → `ct_ModulePaths` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ModuleScan` → `ct_ModuleScan` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ModuleSlices` → `ct_ModuleSlices` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_ModuleUnits` → `ct_ModuleUnits` / `keep-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/build/ModuleBoundary.h.ct`

- `ModuleBoundary` → `ModuleBoundary` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_CstdScanNs` → `ct_CstdScanNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_ModuleBoundaryNs` → `ct_ModuleBoundaryNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/build/UnitGraph.h.ct`

- `UnitGraph` → `UnitGraph` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_UnitGraphNs` → `ct_UnitGraphNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_UnitGraphNsRec` → `UnitGraphNsRec` / `keep-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/cli/Driver.h.ct`

- `Command` → `Command` / `keep-row` / naming=`ok` / pattern=`-`
- `Driver` → `Driver` / `keep-instance` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/cli/SourceScan.h.ct`

- `SourceScan` → `SourceScan` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_SourceScanNs` → `ct_SourceScanNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/diag/Diag.h.ct`

- `Diag` → `Diag` / `keep-factory` / naming=`ok` / pattern=`-`
- `Warn` → `Warn` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_DiagBanner` → `DiagBanner` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_DiagCfg` → `DiagCfg` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_DiagStats` → `DiagStats` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_DiagWarn` → `DiagWarn` / `singleton-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/diag/DiagRegistry.h.ct`

- `DiagCodeRow` → `DiagCodeRow` / `keep-row` / naming=`ok` / pattern=`-`
- `DiagRegistry` → `DiagRegistry` / `keep-row` / naming=`ok` / pattern=`-`
- `DiagWarnCodeRow` → `DiagWarnCodeRow` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_DiagCodeNs` → `ct_DiagCodeNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/emit/DeclWriter.h.ct`

- `DeclWriter` → `DeclWriter` / `keep-instance` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/emit/EmitHeader.h.ct`

- `EmitHeader` → `EmitHeader` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_EmitHeaderNs` → `ct_EmitHeaderNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/emit/EmitInvariant.h.ct`

- `EmitInvariant` → `EmitInvariant` / `keep-row` / naming=`ok` / pattern=`-`
- `Emitter` → `Emitter` / `keep-instance` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/emit/EmitWriters.h.ct`

- `EmitBuf` → `EmitBuf` / `keep-instance` / naming=`ok` / pattern=`-`
- `EmitWriters` → `EmitWriters` / `keep-row` / naming=`ok` / pattern=`-`
- `Emitter` → `Emitter` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_EmitArgTemp` → `ct_EmitArgTemp` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitCall` → `ct_EmitCall` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitCallTail` → `ct_EmitCallTail` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitClosure` → `ct_EmitClosure` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitCond` → `ct_EmitCond` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitControl` → `ct_EmitControl` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitExpr` → `ct_EmitExpr` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitExprKind` → `ct_EmitExprKind` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitFunc` → `ct_EmitFunc` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitHoist` → `ct_EmitHoist` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitInit` → `ct_EmitInit` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitInline` → `ct_EmitInline` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitMatch` → `ct_EmitMatch` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitNode` → `ct_EmitNode` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitRecipe` → `ct_EmitRecipe` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitSlices` → `ct_EmitSlices` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_EmitStmtDecl` → `ct_EmitStmtDecl` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitStmtMisc` → `ct_EmitStmtMisc` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitSupport` → `ct_EmitSupport` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitTry` → `ct_EmitTry` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_EmitWritersNs` → `ct_EmitWritersNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/emit/Emitter.h.ct`

- `Emitter` → `Emitter` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_EmitBind` → `EmitBind` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_EmitCfg` → `EmitCfg` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_EmitRun` → `Emitter` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/emit/EmitterCore.h.ct`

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
- `ct_EmitName` → `ct_EmitName` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/emit/EmitterMapText.h.ct`

- `EmitterMapText` → `EmitterMapText` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_EmitMapTextNs` → `ct_EmitMapTextNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/emit/EmitterQuery.h.ct`

- `EmitterQuery` → `EmitterQuery` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_EmitQueryNs` → `ct_EmitQueryNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/emit/EmitterText.h.ct`

- `EmitterText` → `EmitterText` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_EmitTextNs` → `ct_EmitTextNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/emit/EmitterTry.h.ct`

- `Emitter` → `Emitter` / `keep-instance` / naming=`ok` / pattern=`-`
- `EmitterTry` → `EmitterTry` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/emit/EntryWriter.h.ct`

- `EntryWriter` → `EntryWriter` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_EntryMap` → `ct_EntryMap` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_EntryText` → `ct_EntryText` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/emit/Init.h.ct`

- `Init` → `Init` / `move-state-static` / naming=`ok` / pattern=`-`
- `ct_InitNs` → `Init` / `static-to-instance-or-pure` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/emit/LirPrint.h.ct`

- `LirPrint` → `LirPrint` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_LirCond` → `ct_LirCond` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_LirExpr` → `ct_LirExpr` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_LirExprLeaf` → `ct_LirExprLeaf` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_LirPrinter` → `ct_LirPrinter` / `keep-factory` / naming=`rename` / pattern=`-`
- `ct_LirStmt` → `ct_LirStmt` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_LirStmtArm` → `ct_LirStmtArm` / `keep-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/emit/ShellWriter.h.ct`

- `ShellWriter` → `ShellWriter` / `keep-instance` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/grammar/CallSite.h.ct`

- `CallSite` → `CallSite` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/grammar/Expr.h.ct`

- `Expr` → `Expr` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_ExprAtom` → `ct_ExprAtom` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprChain` → `ct_ExprChain` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprConvert` → `ct_ExprConvert` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprNs` → `ct_ExprNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_ExprPostfix` → `ct_ExprPostfix` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprScan` → `ct_ExprScan` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprTemplate` → `ct_ExprTemplate` / `keep-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/grammar/ExprAdtCtor.h.ct`

- `ct_ExprAdtCtor` → `ct_ExprAdtCtor` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_ExprAdtCtorNs` → `ct_ExprAdtCtor` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/grammar/ExprBinding.h.ct`

- `Expr` → `Expr` / `keep-instance` / naming=`ok` / pattern=`-`
- `ExprBinding` → `ExprBinding` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/grammar/ExprCallCheck.h.ct`

- `Expr` → `Expr` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_ExprCallCheck` → `ct_ExprCallCheck` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_ExprCallCheckNs` → `ct_ExprCallCheck` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/grammar/ExprClosure.h.ct`

- `Expr` → `Expr` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_ExprClosure` → `ct_ExprClosure` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprClosureNs` → `ct_ExprClosure` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/grammar/ExprCore.h.ct`

- `Expr` → `Expr` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_ExprAdtCtor` → `ct_ExprAdtCtor` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_ExprAtom` → `ct_ExprAtom` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprCallCheck` → `ct_ExprCallCheck` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_ExprChain` → `ct_ExprChain` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprClosure` → `ct_ExprClosure` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprConvert` → `ct_ExprConvert` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprCoreNs` → `ct_ExprCoreNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_ExprInstantiate` → `ct_ExprInstantiate` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprModes` → `ct_ExprModes` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_ExprOptional` → `ct_ExprOptional` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprPostfix` → `ct_ExprPostfix` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprScan` → `ct_ExprScan` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprSlices` → `ct_ExprSlices` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_ExprStaticType` → `ct_ExprStaticType` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_ExprSubscript` → `ct_ExprSubscript` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_ExprTables` → `ct_ExprTables` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_ExprTemplate` → `ct_ExprTemplate` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprTypeParse` → `ct_ExprTypeParse` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_ExprTypes` → `ct_ExprTypes` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_ExprWire` → `ct_ExprWire` / `keep-row` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/grammar/ExprInstantiate.h.ct`

- `Expr` → `Expr` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_ExprInstantiate` → `ct_ExprInstantiate` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprInstantiateNs` → `ct_ExprInstantiate` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/grammar/ExprNewObject.h.ct`

- `ExprNewObject` → `ExprNewObject` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/grammar/ExprOptional.h.ct`

- `ct_ExprOptional` → `ct_ExprOptional` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprOptionalNs` → `ct_ExprOptional` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/grammar/ExprPure.h.ct`

- `ExprPure` → `ExprPure` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_ExprPureNs` → `ct_ExprPureNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/grammar/ExprRecvMut.h.ct`

- `ExprRecvMut` → `ExprRecvMut` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/grammar/ExprStaticType.h.ct`

- `Expr` → `Expr` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_ExprStaticType` → `ct_ExprStaticType` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_ExprStaticTypeNs` → `ExprStaticType` / `singleton-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/grammar/ExprSubscript.h.ct`

- `ct_ExprSubscript` → `ct_ExprSubscript` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_ExprSubscriptLookupNs` → `Expr` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`
- `ct_ExprSubscriptNs` → `Expr` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/grammar/ExprTraitInst.h.ct`

- `ExprTraitInst` → `ExprTraitInst` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/grammar/ExprTry.h.ct`

- `ExprTry` → `ExprTry` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/grammar/ExprTypeParse.h.ct`

- `Expr` → `Expr` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_ExprTypeParse` → `ct_ExprTypeParse` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_ExprTypeParseNs` → `ExprTypeParse` / `singleton-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/grammar/ExprTypeText.h.ct`

- `ExprTypeText` → `ExprTypeText` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_ExprTypeTextNs` → `ct_ExprTypeTextNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_ExprTypeTextSubstNs` → `ct_ExprTypeTextSubstNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/grammar/ExprTypes.h.ct`

- `Expr` → `Expr` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_ExprTypes` → `ct_ExprTypes` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_ExprTypesNs` → `ExprTypes` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/grammar/MapBuild.h.ct`

- `MapBuild` → `MapBuild` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_MapBuildNs` → `ct_MapBuildNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/grammar/Mem2Writes.h.ct`

- `Mem2Writes` → `Mem2Writes` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_Mem2WritesNs` → `Arena` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`
- `ct_mem2_arg` → `ct_mem2_arg` / `reclassify-row` / naming=`rename` / pattern=`-`
- `ct_mem2_call` → `ct_mem2_call` / `reclassify-row` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/grammar/ParseSupport.h.ct`

- `ParseSupport` → `ParseSupport` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_PsDiag` → `ct_PsDiag` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_PsFlags` → `ct_PsFlags` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_PsLeakHooks` → `ct_PsLeakHooks` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_PsLeakNs` → `ct_PsLeakNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_PsMemProbe` → `ct_PsMemProbe` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_PsOwnHooks` → `ct_PsOwnHooks` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_PsOwnNs` → `ct_PsOwnNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_PsProbeNs` → `PsProbe` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_PsSem` → `ct_PsSem` / `move-state-static` / naming=`rename` / pattern=`-`
- `ct_PsTyExtra` → `ct_PsTyExtra` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_PsTyHooks` → `ct_PsTyHooks` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_PsTyNs` → `PsTy` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_PsUtilNs` → `PsUtil` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_PsWire` → `ct_PsWire` / `keep-row` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/grammar/ParseUnit.h.ct`

- `ParseUnit` → `ParseUnit` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_ParseUnitOpts` → `ct_ParseUnitOpts` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_PuCfg` → `PuCfg` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_PuFail` → `ct_PuFail` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_PuImports` → `PuImports` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_PuTables` → `PuTables` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_PuUnit` → `PuUnit` / `singleton-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/grammar/Parser.h.ct`

- `Parser` → `Parser` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_ParseBody` → `ct_ParseBody` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ParseDecl` → `ct_ParseDecl` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ParseEnum` → `ct_ParseEnum` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ParseGeneric` → `ct_ParseGeneric` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ParseImpl` → `ct_ParseImpl` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ParseSlices` → `ct_ParseSlices` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_ParseState` → `ct_ParseState` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_ParseTables` → `ct_ParseTables` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_ParseTrait` → `ct_ParseTrait` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ParserApiNs` → `Parser` / `merge-into-owner` / naming=`rename` / pattern=`-`
- `ct_ParserCallNs` → `Parser` / `merge-into-owner` / naming=`rename` / pattern=`-`
- `ct_ParserScratch` → `ct_ParserScratch` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_ParserWire` → `ct_ParserWire` / `keep-row` / naming=`rename` / pattern=`-`
- `pattern` → `none` / `drop-phantom-row` / naming=`drop` / pattern=`-`
- `struct` → `none` / `drop-phantom-row` / naming=`drop` / pattern=`-`
- `union` → `none` / `drop-phantom-row` / naming=`drop` / pattern=`-`

## `selfhost/ct-ast/grammar/PrecedenceChain.h.ct`

- `PrecedenceChain` → `PrecedenceChain` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/grammar/StdTable.h.ct`

- `ParseSupport` → `ParseSupport` / `keep-instance` / naming=`ok` / pattern=`-`
- `StdRow` → `StdRow` / `keep-row` / naming=`ok` / pattern=`-`
- `StdTable` → `StdTable` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/grammar/Stmt.h.ct`

- `Stmt` → `Stmt` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_StmtAgg` → `ct_StmtAgg` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_StmtAggNs` → `ct_StmtAggNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_StmtAssign` → `ct_StmtAssign` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_StmtBrace` → `ct_StmtBrace` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_StmtOwn` → `ct_StmtOwn` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_StmtSpecial` → `ct_StmtSpecial` / `keep-instance` / naming=`rename` / pattern=`-`
- `too` → `none` / `drop-phantom-row` / naming=`drop` / pattern=`-`

## `selfhost/ct-ast/grammar/StmtControl.h.ct`

- `ct_StmtControl` → `ct_StmtControl` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_StmtControlNs` → `ct_StmtControl` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/grammar/StmtCore.h.ct`

- `LabelRow` → `LabelRow` / `keep-row` / naming=`ok` / pattern=`-`
- `Stmt` → `Stmt` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_StmtAgg` → `ct_StmtAgg` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_StmtAssign` → `ct_StmtAssign` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_StmtBrace` → `ct_StmtBrace` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_StmtControl` → `ct_StmtControl` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_StmtDecl` → `ct_StmtDecl` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_StmtDefer` → `ct_StmtDefer` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_StmtJump` → `ct_StmtJump` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_StmtLoop` → `ct_StmtLoop` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_StmtMatch` → `ct_StmtMatch` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_StmtOwn` → `ct_StmtOwn` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_StmtSlices` → `ct_StmtSlices` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_StmtSpecial` → `ct_StmtSpecial` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_StmtSwitch` → `ct_StmtSwitch` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_StmtUninit` → `ct_StmtUninit` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_StmtWire` → `ct_StmtWire` / `keep-row` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/grammar/StmtDefer.h.ct`

- `Stmt` → `Stmt` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_StmtDefer` → `ct_StmtDefer` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_StmtDeferNs` → `ct_StmtDefer` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/grammar/StmtLoop.h.ct`

- `Stmt` → `Stmt` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_StmtLoop` → `ct_StmtLoop` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_StmtLoopNs` → `ct_StmtLoop` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/grammar/StmtMatch.h.ct`

- `PatBind` → `PatBind` / `keep-row` / naming=`ok` / pattern=`-`
- `PatCtx` → `PatCtx` / `keep-row` / naming=`ok` / pattern=`-`
- `PatGroup` → `PatGroup` / `host-instance` / naming=`ok` / pattern=`-`
- `Stmt` → `Stmt` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_MatchArmNs` → `ct_MatchArmNs` / `keep-static-shared` / naming=`rename` / pattern=`-`
- `ct_MatchGroupNs` → `PatGroup` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`
- `ct_StmtMatch` → `ct_StmtMatch` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_StmtMatchNs` → `ct_StmtMatch` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/grammar/StmtRangeScan.h.ct`

- `StmtRangeScan` → `StmtRangeScan` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_StmtRangeScanNs` → `TokenStream` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/grammar/StmtRangeText.h.ct`

- `StmtRangeText` → `StmtRangeText` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_StmtRangeTextNs` → `Symbols` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/grammar/StmtScope.h.ct`

- `StmtScope` → `StmtScope` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_StmtScopeNs` → `Symbols` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/grammar/StmtSwitch.h.ct`

- `Stmt` → `Stmt` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_StmtSwitch` → `ct_StmtSwitch` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_StmtSwitchNs` → `ct_StmtSwitch` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/grammar/StmtUninit.h.ct`

- `ct_StmtUninit` → `ct_StmtUninit` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_StmtUninitNs` → `ct_StmtUninit` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/grammar/TypeChk.h.ct`

- `TypeChk` → `TypeChk` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_ChkHost` → `ct_ChkHost` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_ChkPos` → `ct_ChkPos` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_TypeChkNs` → `ct_ChkPos` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/grammar/TypeSpelling.h.ct`

- `TypeSpelling` → `TypeSpelling` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/lex/Lexer.h.ct`

- `Lexer` → `Lexer` / `keep-instance` / naming=`ok` / pattern=`-`
- `TokView` → `TokView` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_LexCursor` → `ct_LexCursor` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_LexToken` → `ct_LexToken` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_LexView` → `ct_LexView` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_LexerNs` → `ct_LexerNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/lex/TokenStream.h.ct`

- `TokenStream` → `TokenStream` / `host-instance` / naming=`ok` / pattern=`-`
- `ct_TsSnap` → `ct_TsSnap` / `keep-row` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/lir/CleanupPlanner.h.ct`

- `CleanupPlanner` → `CleanupPlanner` / `keep-row` / naming=`ok` / pattern=`-`
- `LowerSession` → `LowerSession` / `keep-instance` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/lir/LModule.h.ct`

- `LModule` → `LModule` / `host-instance` / naming=`ok` / pattern=`-`
- `LModulePlan` → `LModulePlan` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_LmodBase` → `ct_LmodBase` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_LmodBody` → `LModule` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`
- `ct_LmodFunc` → `LModule` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`
- `ct_LmodPlanRows` → `LModule` / `move-state-static` / naming=`rename` / pattern=`-`
- `ct_LmodTypes` → `LModule` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`
- `ct_lshellrow` → `ct_lshellrow` / `keep-row` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/lir/LModuleTypes.h.ct`

- `LMapRow` → `LMapRow` / `keep-row` / naming=`ok` / pattern=`-`
- `LModule` → `LModule` / `host-instance` / naming=`ok` / pattern=`-`
- `LModulePlan` → `LModulePlan` / `keep-instance` / naming=`ok` / pattern=`-`
- `LModuleTypes` → `LModuleTypes` / `keep-row` / naming=`ok` / pattern=`-`
- `LSpellRow` → `LSpellRow` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_lblock` → `ct_lblock` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_lcleanup` → `ct_lcleanup` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_lexpr` → `ct_lexpr` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_lfunc` → `ct_lfunc` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_lparam` → `ct_lparam` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_lrawc` → `ct_lrawc` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_lscope` → `ct_lscope` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_lspan` → `ct_lspan` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_lstmt` → `ct_lstmt` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_ltemp` → `ct_ltemp` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_ltype` → `ct_ltype` / `keep-row` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/lir/LirExpect.h.ct`

- `LirExpect` → `LirExpect` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_LverNs1` → `ct_LverNs1` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_LverNs2` → `ct_LverNs1` / `singleton-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/lir/Lower.h.ct`

- `LowerConfig` → `LowerConfig` / `keep-row` / naming=`ok` / pattern=`-`
- `LowerSession` → `LowerSession` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_LwHostNs1` → `ct_LwHostNs1` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_LwHostNs2` → `ct_LwHostNs1` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_LwSessionFactory` → `ct_LwSessionFactory` / `singleton-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/lir/LowerEntry.h.ct`

- `LowerEntry` → `LowerEntry` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_LwEntryNs1` → `ct_LwEntryNs1` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_LwEntryNs2` → `ct_LwEntryNs2` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/lir/LowerExpr.h.ct`

- `LowerExpr` → `LowerExpr` / `keep-row` / naming=`ok` / pattern=`-`
- `LowerSession` → `LowerSession` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_LwExprNs` → `ct_LwExprNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_cond_text` → `ct_cond_text` / `keep-row` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/lir/LowerSession.h.ct`

- `LowerCursor` → `LowerCursor` / `keep-row` / naming=`ok` / pattern=`-`
- `LowerFlags` → `LowerFlags` / `keep-row` / naming=`ok` / pattern=`-`
- `LowerHooks` → `LowerHooks` / `keep-row` / naming=`ok` / pattern=`-`
- `LowerLoops` → `LowerLoops` / `keep-row` / naming=`ok` / pattern=`-`
- `LowerSession` → `LowerSession` / `keep-instance` / naming=`ok` / pattern=`-`
- `LowerTables` → `LowerTables` / `keep-row` / naming=`ok` / pattern=`-`
- `LowerWalk` → `LowerWalk` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_closure_binding` → `ct_closure_binding` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_closure_table` → `ct_closure_table` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_hoist_ref` → `ct_hoist_ref` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_hoist_ref_table` → `ct_hoist_ref_table` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_hoist_slot` → `ct_hoist_slot` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_hoist_slot_table` → `ct_hoist_slot_table` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_into_slot` → `ct_into_slot` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_into_table` → `ct_into_table` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_own_local` → `ct_own_local` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_own_table` → `ct_own_table` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_param_own` → `ct_param_own` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_param_table` → `ct_param_table` / `keep-row` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/lir/LowerStmt.h.ct`

- `LowerSession` → `LowerSession` / `keep-instance` / naming=`ok` / pattern=`-`
- `LowerStmt` → `LowerStmt` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/lir/LowerTypes.h.ct`

- `LowerSession` → `LowerSession` / `keep-instance` / naming=`ok` / pattern=`-`
- `LowerTypes` → `LowerTypes` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_LwTypesNs1` → `ct_LwTypesNs1` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_LwTypesNs2` → `ct_LwTypesNs2` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_lw_container_prefix` → `ct_lw_container_prefix` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_lw_own_type` → `ct_lw_own_type` / `keep-row` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/main.ct`

- `MainNs` → `MainNs` / `pure-namespace` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/pkg/Pkg.h.ct`

- `ct_PkgCommandNs` → `ct_PkgCommandNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/pkg/PkgGit.h.ct`

- `PkgGit` → `PkgGit` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_PkgGitNs` → `ct_PkgGitNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/pkg/PkgIndex.h.ct`

- `PkgIndex` → `PkgIndex` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_IndexModelNs` → `ct_IndexModelNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/pkg/PkgInstall.h.ct`

- `PkgInstall` → `PkgInstall` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_Cache` → `ct_Cache` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_Fetched` → `ct_Fetched` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_GitFetcher` → `ct_GitFetcher` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_InstallPlanner` → `ct_InstallPlanner` / `keep-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/pkg/PkgLock.h.ct`

- `LockParsedRow` → `LockParsedRow` / `keep-row` / naming=`ok` / pattern=`-`
- `LockRow` → `LockRow` / `keep-row` / naming=`ok` / pattern=`-`
- `PkgLock` → `PkgLock` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_PkgLockNs` → `ct_PkgLockNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/pkg/PkgMeta.h.ct`

- `DepList` → `DepList` / `keep-row` / naming=`ok` / pattern=`-`
- `IndexRow` → `IndexRow` / `keep-row` / naming=`ok` / pattern=`-`
- `PkgMeta` → `PkgMeta` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_PkgMetaIndexNs` → `ct_PkgMetaIndexNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_PkgMetaNs` → `ct_PkgMetaNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/pkg/PkgStore.h.ct`

- `PkgStore` → `PkgStore` / `keep-row` / naming=`ok` / pattern=`-`
- `Sha256` → `Sha256` / `keep-row` / naming=`ok` / pattern=`-`
- `ShaPaths` → `ShaPaths` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_PkgShaNs` → `ct_PkgShaNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_PkgShaNsRec` → `ct_PkgShaNsRec` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_PkgStoreNs` → `ct_PkgStoreNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_PkgStoreNsRec` → `ct_PkgStoreNsRec` / `keep-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/pkg/PkgText.h.ct`

- `Pkg` → `Pkg` / `keep-row` / naming=`ok` / pattern=`-`
- `PkgRec` → `PkgRec` / `keep-row` / naming=`ok` / pattern=`-`
- `PkgText` → `PkgText` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_LockBuffer` → `ct_LockBuffer` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_PkgTextBufNs` → `ct_PkgTextBufNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_PkgTextNs` → `ct_PkgTextNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_RecBuffer` → `ct_RecBuffer` / `keep-row` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/program/AbiPlan.h.ct`

- `AbiMethod` → `AbiMethod` / `keep-row` / naming=`ok` / pattern=`-`
- `AbiPlan` → `AbiPlan` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_AbiPlanNs` → `AbiPlan` / `singleton-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/program/BuildApi.h.ct`

- `BuildApi` → `BuildApi` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_BuildApiNs` → `ct_BuildApiNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_BuildTextNs` → `ct_BuildTextNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/program/BuildCtx.h.ct`

- `BuildCtx` → `BuildCtx` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_BuildCtxNs` → `ct_BuildCtxNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/program/ImportTable.h.ct`

- `ImportTable` → `ImportTable` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/program/MapTable.h.ct`

- `Call` → `Call` / `keep-row` / naming=`ok` / pattern=`-`
- `MapBind` → `MapBind` / `keep-row` / naming=`ok` / pattern=`-`
- `MapTable` → `MapTable` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/program/Program.h.ct`

- `Program` → `Program` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/program/RunOptions.h.ct`

- `RunOptions` → `RunOptions` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/program/Unit.h.ct`

- `Unit` → `Unit` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/program/UnitTable.h.ct`

- `UnitTable` → `UnitTable` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/semantics/BuildChecks.h.ct`

- `BuildChecks` → `BuildChecks` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_BuildChecksAbiNs` → `ct_BuildChecksAbiNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_BuildChecksNs` → `ct_BuildChecksNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/semantics/CheckEntry.h.ct`

- `CheckEntry` → `CheckEntry` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_CheckEntryNs` → `ct_CheckOpts` / `merge-into-owner` / naming=`rename` / pattern=`-`
- `ct_CheckOpts` → `ct_CheckOpts` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_CheckPoint` → `ct_CheckPoint` / `keep-row` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/semantics/DiagApi.h.ct`

- `DiagApi` → `DiagApi` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_DiagApiNs` → `ct_DiagApiNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_DiagWarnNs` → `ct_DiagWarnNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/semantics/Memory.h.ct`

- `Memory` → `Memory` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_LeakState` → `ct_LeakState` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_OwnTable` → `ct_OwnTable` / `keep-row` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/semantics/OwnershipPlanner.h.ct`

- `FldSnap` → `FldSnap` / `keep-row` / naming=`ok` / pattern=`-`
- `StrRetain` → `StrRetain` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_OwnBlock` → `ct_OwnBlock` / `keep-static-helper` / naming=`rename` / pattern=`-`
- `ct_OwnClass` → `ct_OwnClass` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_OwnDecl` → `ct_OwnHost` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`
- `ct_OwnFind` → `ct_OwnFind` / `keep-static-helper` / naming=`rename` / pattern=`-`
- `ct_OwnHost` → `ct_OwnHost` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_OwnPlanner` → `ct_OwnPlanner` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_OwnRec` → `ct_OwnHost` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`
- `ct_OwnRet` → `ct_OwnRet` / `keep-static-helper` / naming=`rename` / pattern=`-`
- `ct_OwnRows` → `OwnRows` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_OwnRowsPush` → `OwnRowsPush` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_OwnSession` → `OwnSession` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_OwnText` → `OwnText` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_OwnType` → `OwnType` / `singleton-instance` / naming=`rename` / pattern=`-`
- `sb_block_row` → `sb_block_row` / `keep-row` / naming=`rename` / pattern=`-`
- `sb_field_row` → `sb_field_row` / `keep-row` / naming=`rename` / pattern=`-`
- `sb_live_row` → `sb_live_row` / `keep-row` / naming=`rename` / pattern=`-`
- `sb_local_row` → `sb_local_row` / `keep-row` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/semantics/ParseBoundary.h.ct`

- `ParseBoundary` → `ParseBoundary` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_BndCfg` → `ct_BndCfg` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_BndImports` → `ct_BndImports` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_BndScan` → `ct_BndScan` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_BndTables` → `ct_BndTables` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_BndUnit` → `ct_BndUnit` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/semantics/ParseEntry.h.ct`

- `ParseEntry` → `ParseEntry` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_PeEntry` → `ct_PeEntry` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/semantics/TraitSlot.h.ct`

- `TraitSlot` → `TraitSlot` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_TraitSlotNs` → `TraitSlot` / `singleton-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/semantics/TypeCheck.h.ct`

- `TypeCheck` → `TypeCheck` / `host-instance` / naming=`ok` / pattern=`-`
- `ct_TypeCheckNs` → `TypeCheck` / `singleton-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/semantics/TypeInfer.h.ct`

- `TypeInfer` → `TypeInfer` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_TypeInfer` → `ct_TypeInfer` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_TypeInferBox` → `ct_TypeInferBox` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_TypeInferIface` → `ct_TypeInferIface` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_TypeInferNode` → `ct_TypeInferNode` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_TypeInferNodeExtra` → `ct_TypeInferNodeExtra` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_TypeInferQuery` → `TypeCheck` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/semantics/TypeInitRewrite.h.ct`

- `TypeInitRewrite` → `TypeInitRewrite` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_TypeInitRewriteNs` → `TypeInitRewrite` / `singleton-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/source/Intern.h.ct`

- `Intern` → `Intern` / `singleton-instance` / naming=`ok` / pattern=`-`
- `ct_InternNs` → `Intern` / `singleton-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/source/LineIndex.h.ct`

- `LineIndex` → `LineIndex` / `host-instance` / naming=`ok` / pattern=`-`
- `ct_LineIndexNs` → `LineIndex` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/source/Pos.h.ct`

- `Pos` → `Pos` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_PosNs` → `ct_PosNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/source/Sh.h.ct`

- `Sh` → `Sh` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_ScratchNs` → `Scratch` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_TextNs` → `ct_TextNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/source/SourceFile.h.ct`

- `SourceFile` → `SourceFile` / `host-instance` / naming=`ok` / pattern=`-`
- `ct_SourceFileNs` → `SourceFile` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/source/Span.h.ct`

- `Span` → `Span` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_SpanNs` → `ct_SpanNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/symbols/Limits.h.ct`

- `Limits` → `Limits` / `keep-row` / naming=`ok` / pattern=`-`

## `selfhost/ct-ast/symbols/Symbols.h.ct`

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
- `ct_SymRows` → `ct_SymRows` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/symbols/SymbolsTypeText.h.ct`

- `SymbolsTypeText` → `SymbolsTypeText` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_TypeInstNs` → `ct_TypeInstNs` / `pure-namespace` / naming=`rename` / pattern=`-`
- `ct_TypeTextNs` → `ct_TypeTextNs` / `pure-namespace` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/tir/TBuilder.h.ct`

- `BuildContext` → `BuildContext` / `keep-row` / naming=`ok` / pattern=`-`
- `TBuilder` → `TBuilder` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_BlockBuilder` → `ct_BlockBuilder` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_ExprBuilder` → `ct_ExprBuilder` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_StmtBuilder` → `ct_StmtBuilder` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_TbState` → `ct_TbState` / `keep-instance` / naming=`rename` / pattern=`-`
- `ct_TirEntry` → `TirEntry` / `singleton-instance` / naming=`rename` / pattern=`-`
- `ct_TypeBuilder` → `ct_TypeBuilder` / `keep-instance` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/tir/TGraph.h.ct`

- `TGraph` → `TGraph` / `keep-instance` / naming=`ok` / pattern=`-`
- `ct_TgNs` → `ct_layers` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`
- `ct_layers` → `ct_layers` / `host-instance` / naming=`rename` / pattern=`-`
- `ct_lneed` → `ct_lneed` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_tedge` → `ct_tedge` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_tnode` → `ct_tnode` / `keep-row` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/tir/TModule.h.ct`

- `TModule` → `TModule` / `host-instance` / naming=`ok` / pattern=`view`
- `ct_TmodAdt` → `TModule` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`
- `ct_TmodBody` → `TModule` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`
- `ct_TmodInsts` → `TModule` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`
- `ct_TmodLinks` → `TModule` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`
- `ct_TmodStore` → `TModule` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`
- `ct_TmodTypes` → `TModule` / `merge-host-facade` / naming=`rename` / pattern=`host-facade`

## `selfhost/ct-ast/tir/TModuleTypes.h.ct`

- `TModule` → `TModule` / `host-instance` / naming=`ok` / pattern=`view`
- `TModuleTypes` → `TModuleTypes` / `keep-row` / naming=`ok` / pattern=`-`
- `TirAdt` → `TirAdt` / `keep-row` / naming=`ok` / pattern=`-`
- `TirBody` → `TirBody` / `keep-row` / naming=`ok` / pattern=`-`
- `TirFiles` → `TirFiles` / `keep-row` / naming=`ok` / pattern=`-`
- `TirPools` → `TirPools` / `keep-row` / naming=`ok` / pattern=`-`
- `TirStats` → `TirStats` / `keep-row` / naming=`ok` / pattern=`-`
- `ct_tadt` → `ct_tadt` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_tadtfield` → `ct_tadtfield` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_tadvariant` → `ct_tadvariant` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_tcleanup` → `ct_tcleanup` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_tdecl` → `ct_tdecl` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_texpr` → `ct_texpr` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_tfieldinfo` → `ct_tfieldinfo` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_tinst` → `ct_tinst` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_tmark` → `ct_tmark` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_tmember` → `ct_tmember` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_troot` → `ct_troot` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_tscope` → `ct_tscope` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_tspan` → `ct_tspan` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_tstmt` → `ct_tstmt` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_tstruct` → `ct_tstruct` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_ttype` → `ct_ttype` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_tunit` → `ct_tunit` / `keep-row` / naming=`rename` / pattern=`-`
- `ct_tvar` → `ct_tvar` / `keep-row` / naming=`rename` / pattern=`-`

## `selfhost/ct-ast/tir/Verifier.h.ct`

- `Verifier` → `Verifier` / `move-state-static` / naming=`ok` / pattern=`-`

