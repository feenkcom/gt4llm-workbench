"
I am the MCP error a manager tool answers when it did not get its outcome: an operation refused (gate, busy, lease, capacity) or failed, an unknown work session, a wait that timed out. My errorMessage is the reason; the agent is never told ""done"" when nothing happened.
"
Class {
	#name : 'GtLWorkbenchToolProblem',
	#superclass : 'GtLProblemDomainObject',
	#instVars : [
		'workSessionId'
	],
	#category : 'Gt4Llm-Workbench-Manager',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Manager'
}

{ #category : 'instance creation' }
GtLWorkbenchToolProblem class >> operation: anOperation [
	^ self new
		workSessionId: anOperation workSession id;
		errorMessage: anOperation summary;
		yourself
]

{ #category : 'instance creation' }
GtLWorkbenchToolProblem class >> workSession: aWorkSession reason: aString [
	^ self new
		workSessionId: aWorkSession id;
		errorMessage: aString;
		yourself
]

{ #category : 'accessing' }
GtLWorkbenchToolProblem >> workSessionId [
	^ workSessionId
]

{ #category : 'accessing' }
GtLWorkbenchToolProblem >> workSessionId: aString [
	workSessionId := aString
]

{ #category : 'magritte' }
GtLWorkbenchToolProblem >> workSessionIdDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Work session id';
		accessor: #workSessionId
]
