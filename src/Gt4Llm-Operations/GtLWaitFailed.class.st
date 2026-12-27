"
I am signalled by a wait for something that cannot come.

{{gtMethod:GtLOperation>>#waitWithin:}} signals me at once when the operation can never end here (it was read back from a journal and runs in another image or ran in an earlier start) or when the active process must not block ({{gtMethod:GtLOperationEnvironment>>#waitRefusal:}}; {{gtMethod:GtLWaitFailed class>>#refusalInTheActiveProcess}} refuses a wait in the UI process). A consumer's waits signal me too, for their own reasons. My messageText says why; {{gtMethod:GtLWaitFailed>>#lastSeen}} is what the wait saw last.
"
Class {
	#name : 'GtLWaitFailed',
	#superclass : 'Error',
	#instVars : [
		'lastSeen'
	],
	#category : 'Gt4Llm-Operations-Running',
	#package : 'Gt4Llm-Operations',
	#tag : 'Running'
}

{ #category : 'testing' }
GtLWaitFailed class >> isUIProcess [
	^ BlHostPulseLoopMarker isUIProcess
		or: [ Processor activeProcess == UIManager default uiProcess ]
]

{ #category : 'testing' }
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
	"What the wait saw last: a status, or the operation."

	^ lastSeen
]

{ #category : 'initialization' }
GtLWaitFailed >> setLastSeen: anObject [
	lastSeen := anObject
]
