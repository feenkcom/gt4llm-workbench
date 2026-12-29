"
I am the error a workbench MCP tool answers when its call did not get its outcome.

That is an operation refused (by a rule of the admission, as a busy work session, the lease or the running limit) or ended without doing it, an argument the tool cannot take, or a wait that cannot be reached or timed out. My errorMessage is the reason, and my workSessionId names the work session when there is one, so the agent is never told that something was done when nothing happened. An unknown workSessionId is one of these too, with the id it was given and where the known ones come from ({{gtMethod:GtLWorkbenchMcpToolProblem class>>#unknownWorkSessionId:}}), and so is an unknown profile name, with the name ({{gtClass:GtLWorkbenchMcpUnknownProfile}}).
"
Class {
	#name : 'GtLWorkbenchMcpToolProblem',
	#superclass : 'GtLProblemDomainObject',
	#instVars : [
		'workSessionId'
	],
	#category : 'Gt4Llm-Workbench-McpTools',
	#package : 'Gt4Llm-Workbench',
	#tag : 'McpTools'
}

{ #category : 'instance creation' }
GtLWorkbenchMcpToolProblem class >> operation: anOperation [
	^ self new
		workSessionId: anOperation workSession id;
		errorMessage: anOperation summary;
		yourself
]

{ #category : 'instance creation' }
GtLWorkbenchMcpToolProblem class >> unknownWorkSessionId: anId [
	^ self new
		workSessionId: anId;
		errorMessage: 'no work session has the workSessionId ' , anId printString
				, ': listWorkSessions answers the workSessionId of each';
		yourself
]

{ #category : 'instance creation' }
GtLWorkbenchMcpToolProblem class >> workSession: aWorkSession reason: aString [
	^ self new
		workSessionId: aWorkSession id;
		errorMessage: aString;
		yourself
]

{ #category : 'accessing' }
GtLWorkbenchMcpToolProblem >> workSessionId [
	^ workSessionId
]

{ #category : 'accessing' }
GtLWorkbenchMcpToolProblem >> workSessionId: aString [
	workSessionId := aString
]

{ #category : 'magritte' }
GtLWorkbenchMcpToolProblem >> workSessionIdDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Work session id';
		accessor: #workSessionId
]
