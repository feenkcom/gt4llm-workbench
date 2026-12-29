"
I am the workbench as the target of operations: Stop all, Delete unused and a change of a setting run on me.

My journal is `journal.jsonl` at the root, the workbench journal ({{gtMethod:GtLWorkbench>>#journal}}). Create and Delete of a work session journal there too, since they make or remove its folder ({{gtMethod:GtLOperationKind>>#beJournalingInParent}}), and so does the line of a workbench image that took the lease. The planners of my kinds are the subclasses of {{gtClass:GtLWorkbenchPlanner}}.

Stop all must always work. When another operation holds me and has not ended after Stop all cancelled it, Stop all runs on a second target beside me instead ({{gtMethod:GtLWorkbenchOperationEnvironment>>#stopAllTarget}}, made by {{gtMethod:GtLWorkbenchOperationTarget class>>#besideTheWorkbenchTargetIn:}}). That target writes to my journal but counts its own operations and epoch, so it never makes a plan of mine stale.
"
Class {
	#name : 'GtLWorkbenchOperationTarget',
	#superclass : 'GtLOperationTarget',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'accessing' }
GtLWorkbenchOperationTarget class >> besideId [
	"The id of the target Stop all runs on beside an operation that holds the workbench target: a place, not an action type."

	^ 'beside-the-workbench'
]

{ #category : 'instance creation' }
GtLWorkbenchOperationTarget class >> besideTheWorkbenchTargetIn: anEnvironment [
	^ self
		id: self besideId
		environment: anEnvironment
		journal: anEnvironment workbenchTarget journal
		factSource: GtLBlockFactSource new
]

{ #category : 'instance creation' }
GtLWorkbenchOperationTarget class >> environment: anEnvironment [
	"My journal is the root's journal.jsonl."

	^ self
		id: 'workbench'
		environment: anEnvironment
		journal: (anEnvironment workbench journalOn: anEnvironment workbench layout journalFile)
		factSource: GtLBlockFactSource new
]
