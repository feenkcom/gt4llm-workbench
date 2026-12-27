"
I am a workbench whose journals take time to make: my {{gtMethod:GtLExampleSlowJournalWorkbench>>#journalOn:}} waits 20 ms before it does as {{gtClass:GtLWorkbench}} does.

So several processes ask a target for its journal at the same moment, and an example checks that the target makes the journal of its new folder only once. An example turns a workbench into me for a moment and back; nothing else makes me. Used by {{gtMethod:GtLWorkbenchJournalExamples>>#theTargetTakesTheJournalOfItsNewFolderOnceWhenSeveralAskAtOnce}}.
"
Class {
	#name : 'GtLExampleSlowJournalWorkbench',
	#superclass : 'GtLWorkbench',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'journal' }
GtLExampleSlowJournalWorkbench >> journalOn: aFile [
	"As my superclass, after 20 ms."

	(Delay forMilliseconds: 20) wait.
	^ super journalOn: aFile
]
