"
I am the deleteUnusedWorkSessions tool: I delete the work sessions nobody used since a given date and time, as the workbench's Delete unused does.

I submit one Delete unused operation ({{gtMethod:GtLWorkbench>>#deleteUnusedSince:}}), whose steps run a Delete for each stopped or incomplete session; a session whose Delete would lose work is refused with what it would lose, and its folder stays. I answer a summary per session the operation covers, with how its Delete ended or that it is pending: without blocking at once, with blocking true when the Deletes ended or the Stop all timeout passed. A since that is not an ISO 8601 date and time is an error.
"
Class {
	#name : 'GtLDeleteUnusedWorkSessionsTool',
	#superclass : 'GtLWorkbenchTool',
	#category : 'Gt4Llm-Workbench-WorkbenchTools',
	#package : 'Gt4Llm-Workbench',
	#tag : 'WorkbenchTools'
}

{ #category : 'magritte' }
GtLDeleteUnusedWorkSessionsTool >> blockingDescription [
	<magritteDescription>
	^ MABooleanDescription new
		label: 'Blocking';
		accessor: #blocking;
		comment: 'true answers when the Deletes ended (or the Stop all timeout passed); by default the answer comes at once and the Deletes go on in the background.'
]

{ #category : 'accessing' }
GtLDeleteUnusedWorkSessionsTool >> description [
	^ 'Deletes the work sessions that can be deleted (stopped or incomplete) and that nobody used since the given date and time (not created, no run started or ended, no agent activity since), with their session folders; their agent folders stay (except one inside the session folder), and a session whose deletion would lose work is refused with what it would lose. It is one Delete unused operation of the workbench, whose steps run each Delete. Without blocking it answers at once and the Deletes go on in the background; with blocking true it answers when they ended (or the Stop all timeout passed). Answers the summaries of the work sessions it covers, each with its outcome so far (Delete pending, done, or refused with the reason).'
]

{ #category : 'accessing' }
GtLDeleteUnusedWorkSessionsTool >> name [
	^ 'deleteUnusedWorkSessions'
]

{ #category : 'executing' }
GtLDeleteUnusedWorkSessionsTool >> privatePerformToolCall: aToolCall inContext: anExecutionContext [
	"As the shutdown tool: without blocking the answer comes at once and the Deletes go on in the background; with blocking true it comes when they ended, or after the Stop all timeout."

	| aDateAndTime anOperation |
	aDateAndTime := [ DateAndTime fromString: (aToolCall arguments at: 'since') ]
			on: Error
			do: [ :anError | 
				^ GtLWorkbenchToolProblem new
					errorMessage: 'since is not a date and time (ISO 8601, e.g. 2026-12-01T00:00:00): '
							, (aToolCall arguments at: 'since') printString;
					yourself ].
	anOperation := self workbench deleteUnusedSince: aDateAndTime.
	anOperation isRefused
		ifTrue: [ ^ GtLWorkbenchToolProblem new
				errorMessage: anOperation summary;
				yourself ].
	(aToolCall arguments at: 'blocking' ifAbsent: [ false ]) = true
		ifTrue: [ self waitUntilEnded: {anOperation} ].
	^ GtLWorkSessionSummaries new
		setSummaries: (self summariesOfTheChildrenOf: anOperation) asArray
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

{ #category : 'private' }
GtLDeleteUnusedWorkSessionsTool >> summariesOfTheChildrenOf: anOperation [
	"One summary per work session the operation covers, with how its Delete ended or that it is pending: from the child the runner knows, or, for a child refused before its admission, from its step."

	| theChildren |
	theChildren := self workbench childOperationsOf: anOperation.
	^ (anOperation plan steps
		withIndexCollect: [ :aStep :anIndex | 
			| theOutputs aChild |
			theOutputs := anOperation outputs at: anIndex ifAbsent: [ Dictionary new ].
			aChild := theChildren
					detect: [ :each | each id = (theOutputs at: 'childOperation' ifAbsent: [ nil ]) ]
					ifNone: [ nil ].
			aChild
				ifNotNil: [ (GtLWorkSessionSummary of: aChild workSession)
						lastOutcome: aChild summary;
						yourself ]
				ifNil: [ (self workbench
						workSessionWithId: (theOutputs at: 'workSession' ifAbsent: [ aStep action at: #workSession ])
						ifNone: [ nil ])
						ifNotNil: [ :aWorkSession | 
							(GtLWorkSessionSummary of: aWorkSession)
								lastOutcome: (theOutputs
										at: 'childOutcome'
										ifAbsent: [ anOperation isEnded
												ifTrue: [ aWorkSession status label ]
												ifFalse: [ 'Delete pending' ] ]);
								yourself ] ] ]) reject: [ :each | each isNil ]
]
