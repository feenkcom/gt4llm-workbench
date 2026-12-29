"
I am the shutdownWorkSessions tool: I stop the agent and the image of one work session, or of all of them.

The folders stay, so the work sessions can be started again. One work session is shut down with no person confirming it ({{gtMethod:GtLWorkSession>>#shutdown}}): the runner's confirmation rule refuses a plan that would lose work, and the error says what it would lose. Without an id I run a Stop all of every work session with a live image or agent ({{gtClass:GtLStopAll}}), which cancels the operations in flight first and leaves running a session whose shutdown would lose work; I answer a summary per session it covers, with its outcome. Without blocking I answer at once and the stops go on in the background, still journaled as asked by me; with blocking true I answer when they ended or their timeout passed.
"
Class {
	#name : 'GtLShutdownWorkSessionsTool',
	#superclass : 'GtLWorkbenchMcpTool',
	#category : 'Gt4Llm-Workbench-McpTools',
	#package : 'Gt4Llm-Workbench',
	#tag : 'McpTools'
}

{ #category : 'magritte' }
GtLShutdownWorkSessionsTool >> blockingDescription [
	<magritteDescription>
	^ MABooleanDescription new
		label: 'Blocking';
		accessor: #blocking;
		comment: 'true answers when the stops ended; by default the answer comes at once and the stops go on in the background.'
]

{ #category : 'accessing' }
GtLShutdownWorkSessionsTool >> description [
	^ 'Stops the agent and the image of the work session with the given workSessionId. Without an id it stops every work session with a live image or agent and cancels the operations in flight first (busy work sessions are shut down once their cancelled operation ended). The folders stay, so a work session can be started and resumed later. Without blocking it answers at once and the stops go on in the background; with blocking true it answers when the stops ended (or their timeout passed). With a workSessionId it answers the summary of that work session, with the outcome of its shutdown in lastOutcome; a refused stop of one work session is an error with the reason. Without an id it answers the summaries of the work sessions it covers, each with its outcome in lastOutcome (shutdown pending, done, or still alive).'
]

{ #category : 'accessing' }
GtLShutdownWorkSessionsTool >> name [
	^ 'shutdownWorkSessions'
]

{ #category : 'private' }
GtLShutdownWorkSessionsTool >> outcomeTextOf: aWorkSession in: aStopAll [
	aWorkSession submissions current
		ifNotNil: [ :anOperation | ^ 'Shut down pending after ' , anOperation summary ].
	(aStopAll refusalWithoutConfirmationOf: aWorkSession)
		ifNotNil: [ :aReason | ^ 'Shut down refused: ' , aReason ].
	(aWorkSession status allows: #shutdown)
		ifTrue: [ ^ 'still alive: ' , aWorkSession status label ].
	^ aWorkSession submissions lastOperation
		ifNil: [ aWorkSession status label ]
		ifNotNil: [ :anOperation | anOperation summary ]
]

{ #category : 'executing' }
GtLShutdownWorkSessionsTool >> privatePerformToolCall: aToolCall inContext: anExecutionContext [
	| isBlocking |
	isBlocking := (aToolCall arguments at: 'blocking' ifAbsent: [ false ]) = true.
	(aToolCall arguments at: 'workSessionId' ifAbsent: [ nil ])
		ifNil: [ ^ self shutdownAllBlocking: isBlocking ].
	^ self
		workSessionIn: aToolCall
		ifFound: [ :aWorkSession | self shutdown: aWorkSession blocking: isBlocking ]
]

{ #category : 'executing' }
GtLShutdownWorkSessionsTool >> shutdown: aWorkSession blocking: isBlocking [
	| anOperation |
	anOperation := aWorkSession shutdown.
	isBlocking ifTrue: [ self waitUntilEnded: {anOperation} ].
	^ self outcomeOf: anOperation
]

{ #category : 'private' }
GtLShutdownWorkSessionsTool >> shutdownAllBlocking: isBlocking [
	"The scope and passes of GtLStopAll in both forms: non-blocking runs it in a background process, asked by this tool, and answers at once; the answer lists every work session it covers and, after a blocking stop, what is still alive. The workbench agent cannot confirm: a session whose shutdown would lose work is left running, and its summary says why."

	| aStopAll theTargets |
	aStopAll := (GtLStopAll workbench: self workbench)
			beWithoutConfirmation;
			yourself.
	theTargets := aStopAll liveWorkSessions.
	isBlocking
		ifTrue: [ aStopAll run ]
		ifFalse: [ aStopAll runInBackgroundRequestedBy: GtLOperationRequester value ].
	^ self summariesOf: theTargets in: aStopAll
]

{ #category : 'private' }
GtLShutdownWorkSessionsTool >> summariesOf: theWorkSessions in: aStopAll [
	^ GtLWorkSessionSummaries new
		setSummaries: (theWorkSessions
				collect: [ :each | 
					(GtLWorkSessionSummary of: each)
						lastOutcome: (self outcomeTextOf: each in: aStopAll);
						yourself ]) asArray
]

{ #category : 'magritte' }
GtLShutdownWorkSessionsTool >> workSessionIdDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Work session id';
		accessor: #workSessionId;
		comment: 'The workSessionId of one work session; without it every work session with a live image or agent stops.'
]
