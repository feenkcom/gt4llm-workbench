"
I am the deleteUnusedWorkSessions MCP tool: I delete the work sessions nobody used since a date and time, those whose gate allows Delete.
"
Class {
	#name : 'GtLDeleteUnusedWorkSessionsTool',
	#superclass : 'GtLWorkbenchTool',
	#category : 'Gt4Llm-Workbench-Manager',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Manager'
}

{ #category : 'accessing' }
GtLDeleteUnusedWorkSessionsTool >> description [
	^ 'Deletes the work sessions that can be deleted (stopped or incomplete) and that nobody used since the given date and time (not created, no run started or ended, no agent activity since), with their session folders; their agent folders stay (except one inside the session folder), and a session whose deletion would lose work is refused with what it would lose. Answers the summaries of the work sessions whose deletion started, each with its outcome.'
]

{ #category : 'accessing' }
GtLDeleteUnusedWorkSessionsTool >> name [
	^ 'deleteUnusedWorkSessions'
]

{ #category : 'executing' }
GtLDeleteUnusedWorkSessionsTool >> privatePerformToolCall: aToolCall inContext: anExecutionContext [
	| aDateAndTime |
	aDateAndTime := [ DateAndTime fromString: (aToolCall arguments at: 'since') ]
			on: Error
			do: [ :anError | 
				^ GtLWorkbenchToolProblem new
					errorMessage: 'since is not a date and time (ISO 8601, e.g. 2026-12-01T00:00:00): '
							, (aToolCall arguments at: 'since') printString;
					yourself ].
	^ GtLWorkSessionSummaries
		ofOperations: (self workbench deleteUnusedSince: aDateAndTime)
]

{ #category : 'magritte' }
GtLDeleteUnusedWorkSessionsTool >> sinceDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Since';
		accessor: #since;
		comment: 'A date and time in ISO 8601, e.g. 2026-12-01T00:00:00+01:00.';
		beRequired
]
