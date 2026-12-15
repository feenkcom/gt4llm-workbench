"
I am the shutdownWorkSessions MCP tool: I shut down one work session, or all of them, stopping agent and image; blocking waits until they stopped.
"
Class {
	#name : 'GtLShutdownWorkSessionsTool',
	#superclass : 'GtLWorkbenchTool',
	#category : 'Gt4Llm-Workbench-Manager',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Manager'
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
	^ 'Stops the agent and the image of the work session with the given workSessionId. Without an id it stops every work session with a live image or agent and cancels the operations in flight first (busy sessions are shut down once their cancelled operation ended). The folders stay, so a session can be started and resumed later. Without blocking it answers at once and the stops go on in the background; with blocking true it answers when the stops ended (or their timeout passed). Answers the summaries of the sessions it covers, each with its outcome (shutdown pending, done, or still alive); a refused stop of one work session is an error with the reason.'
]

{ #category : 'accessing' }
GtLShutdownWorkSessionsTool >> name [
	^ 'shutdownWorkSessions'
]

{ #category : 'private' }
GtLShutdownWorkSessionsTool >> outcomeTextOf: aWorkSession in: aStopAll [
	aWorkSession queue current
		ifNotNil: [ :anOperation | ^ 'shutdown pending after ' , anOperation summary ].
	(aStopAll refusalWithoutConfirmationOf: aWorkSession)
		ifNotNil: [ :aReason | ^ 'Shut down refused: ' , aReason ].
	(aWorkSession status allows: #shutdown)
		ifTrue: [ ^ 'still alive: ' , aWorkSession status label ].
	^ aWorkSession queue lastOperation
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
	anOperation := aWorkSession shutdownWithoutConfirmation.
	isBlocking ifTrue: [ self waitUntilEnded: {anOperation} ].
	^ self outcomeOf: anOperation
]

{ #category : 'private' }
GtLShutdownWorkSessionsTool >> shutdownAllBlocking: isBlocking [
	"The scope and passes of GtLStopAll in both forms: non-blocking runs it in a background process and answers at once; the answer lists every work session it covers and, after a blocking stop, what is still alive. The manager agent cannot confirm: a session whose shutdown would lose work is left running, and its summary says why."

	| aStopAll theTargets aBlock aProcess |
	aStopAll := (GtLStopAll workbench: self workbench)
			beWithoutConfirmation;
			yourself.
	theTargets := aStopAll liveWorkSessions.
	isBlocking
		ifTrue: [ aStopAll run.
			^ self summariesOf: theTargets in: aStopAll ].
	aBlock := [ [ aStopAll run ]
			on: Error
			do: [ :anError | 
				self workbench monitor
					noteError: 'shutdown of all: ' , anError messageText asString ] ].
	aProcess := self workbench environment scheduler
			newProcessFor: aBlock
			named: 'GtL shutdown of all work sessions'
			priority: self workbench settings backgroundPriority.
	aProcess ifNil: [ aBlock value ] ifNotNil: [ aProcess resume ].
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
