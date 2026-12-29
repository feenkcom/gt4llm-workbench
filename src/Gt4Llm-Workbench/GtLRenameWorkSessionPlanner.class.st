"
I plan Rename: a work session's title changes to the one I was asked with.

My kind is {{gtMethod:GtLOperationKind class>>#rename}}, allowed in every state while the work session's session.json can be written ({{gtMethod:GtLOperationCondition class>>#needsWritableDescriptor}}). No menu and no field of the UI offers it: a script renames a work session with {{gtMethod:GtLWorkSession>>#rename:}}. One step, {{gtClass:GtLRenameWorkSessionAction}}, from the title the work session has; its undo puts that title back. I plan from the title asked for, which the journal does not keep, so Plan again refuses a Rename.
"
Class {
	#name : 'GtLRenameWorkSessionPlanner',
	#superclass : 'GtLWorkSessionPlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'testing' }
GtLRenameWorkSessionPlanner class >> plansFromItsArguments [
	^ true
]

{ #category : 'planning' }
GtLRenameWorkSessionPlanner >> addStepsTo: aPlan for: aTitle from: aFacts [
	aPlan
		add: (GtLRenameWorkSessionAction from: aFacts target workSession userTitle to: aTitle).
	^ aPlan
]

{ #category : 'accessing' }
GtLRenameWorkSessionPlanner >> kindKey [
	^ #rename
]
