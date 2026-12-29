"
The operation core: changes made as plans that are shown first, journaled and repairable.

A {{gtClass:GtLPlanner}} makes a {{gtClass:GtLPlan}} of typed steps and changes nothing. The image's {{gtClass:GtLOperationRunner}} runs it as a {{gtClass:GtLOperation}} on a {{gtClass:GtLOperationTarget}}, journaling the undo of each step before the step runs ({{gtClass:GtLJournal}}), so that a failed or interrupted operation can be undone or retried. The examples are in `Gt4Llm-Operations-Examples`.
"
Class {
	#name : 'ManifestGt4LlmOperations',
	#superclass : 'PackageManifest',
	#category : 'Gt4Llm-Operations-Manifest',
	#package : 'Gt4Llm-Operations',
	#tag : 'Manifest'
}
