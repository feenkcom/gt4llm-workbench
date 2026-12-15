"
I am the MCP tool that deletes one work session, as Delete unused does for each: work that exists nowhere else refuses it, and the error says what would be lost.
"
Class {
	#name : 'GtLDeleteWorkSessionTool',
	#superclass : 'GtLWorkSessionOperationTool',
	#category : 'Gt4Llm-Workbench-Manager',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Manager'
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
