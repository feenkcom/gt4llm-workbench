"
I am the error a workbench tool answers when its call did not get its outcome.

That is an operation refused (by its gate, a busy work session, the lease, the capacity) or ended without doing it, an argument the tool cannot take, or a wait that cannot be reached or timed out. My errorMessage is the reason, and my workSessionId names the work session when there is one, so the agent is never told that something was done when nothing happened. An unknown work session or profile is answered as a {{gtClass:GtLMissingDomainObject}} instead.
"
Class {
	#name : 'GtLWorkbenchToolProblem',
	#superclass : 'GtLProblemDomainObject',
	#instVars : [
		'workSessionId'
	],
	#category : 'Gt4Llm-Workbench-WorkbenchTools',
	#package : 'Gt4Llm-Workbench',
	#tag : 'WorkbenchTools'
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
