"
I plan Open folder: one step shows the session folder, so that a descriptor that cannot be read can be repaired by hand ({{gtClass:GtLShowFolderAction}}).

My kind is {{gtMethod:GtLOperationKind class>>#openFolder}}, for a work session with a descriptor problem. My plan is read-only: it changes nothing, is admitted beside another operation of the work session and counts in no epoch. It reads no fact, so its basis is empty; the step looks for the folder when it runs.
"
Class {
	#name : 'GtLOpenFolderPlanner',
	#superclass : 'GtLWorkSessionPlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'testing' }
GtLOpenFolderPlanner class >> isReadOnly [
	^ true
]

{ #category : 'planning' }
GtLOpenFolderPlanner >> addStepsTo: aPlan for: aRequest from: aFacts [
	aPlan add: GtLShowFolderAction new.
	^ aPlan
]

{ #category : 'accessing' }
GtLOpenFolderPlanner >> kindKey [
	^ #openFolder
]
