"
I am the deleteWorkSession tool: I delete one stopped or incomplete work session.

Its session folder goes to the trash and its agent folder stays. As for each session of Delete unused, the Delete is planned when it is submitted, and a plan that would lose work that exists nowhere else (uncommitted git work, the image's own Epicea changes) is refused with what it would lose ({{gtMethod:GtLWorkSession>>#deleteUnlessItLosesWork}}).
"
Class {
	#name : 'GtLDeleteWorkSessionTool',
	#superclass : 'GtLWorkSessionOperationTool',
	#category : 'Gt4Llm-Workbench-WorkbenchTools',
	#package : 'Gt4Llm-Workbench',
	#tag : 'WorkbenchTools'
}

{ #category : 'instance creation' }
GtLDeleteWorkSessionTool class >> deleteOne [
	^ self
		kindKey: #delete
		name: 'deleteWorkSession'
		description: 'Deletes one stopped or incomplete work session: its folder goes to the trash, its agent folder is kept. Work that exists nowhere else refuses it, and the error says what would be lost.'
]

{ #category : 'private' }
GtLDeleteWorkSessionTool >> submitTo: aWorkSession [
	^ aWorkSession deleteUnlessItLosesWork
]
