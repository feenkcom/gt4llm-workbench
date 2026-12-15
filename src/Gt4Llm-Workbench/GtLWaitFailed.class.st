"
I am signalled by the waits of scripts (GtLWorkSessionOperation>>#waitWithin:, GtLWorkSession>>#waitUntilState:agentState:within:) when what they wait for cannot come: it is refused at once (an unknown state key, an agent state of a work session without an agent, an operation never submitted or run by another manager, a wait in the UI process), or it can no longer come (the operation followed failed, the work session stopped). My messageText says why; lastSeen is what the wait saw last, the work session's status or the operation.
"
Class {
	#name : 'GtLWaitFailed',
	#superclass : 'Error',
	#instVars : [
		'lastSeen'
	],
	#category : 'Gt4Llm-Workbench-Status',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Status'
}

{ #category : 'refusals' }
GtLWaitFailed class >> isUIProcess [
	^ BlHostPulseLoopMarker isUIProcess
		or: [ Processor activeProcess == UIManager default uiProcess ]
]

{ #category : 'refusals' }
GtLWaitFailed class >> refusalInTheActiveProcess [
	"A wait blocks the process that calls it: in the UI process it would freeze GT, and a step that needs the UI could not run."

	^ self isUIProcess
		ifTrue: [ 'a wait blocks the UI process, which a step may need: react with whenEnded: instead, or wait in a process of your own that handles Error' ]
		ifFalse: [ nil ]
]

{ #category : 'signalling' }
GtLWaitFailed class >> signal: aReason lastSeen: anObject [
	^ self new
		setLastSeen: anObject;
		signal: aReason
]

{ #category : 'texts' }
GtLWaitFailed class >> textOf: aDuration [
	"Whole seconds, or milliseconds under a second."

	^ aDuration asMilliSeconds < 1000
		ifTrue: [ aDuration asMilliSeconds printString , ' ms' ]
		ifFalse: [ aDuration asSeconds printString , ' s' ]
]

{ #category : 'accessing' }
GtLWaitFailed >> lastSeen [
	"What the wait saw last: the work session's status, or the operation."

	^ lastSeen
]

{ #category : 'initialization' }
GtLWaitFailed >> setLastSeen: anObject [
	lastSeen := anObject
]
