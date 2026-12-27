"
I am a port probe for examples that sees no port listening and pauses in my first probe until the example releases me.

I stand for a {{gtClass:GtLPortProbe}} whose socket connect yields to another process. My first {{gtMethod:GtLPausingPortProbe>>#isListening:}} signals {{gtMethod:GtLPausingPortProbe>>#entered}} and waits for {{gtMethod:GtLPausingPortProbe>>#release}} (at most two seconds), so an example starts a second port allocation at the very point where an allocator without a lock would hand out one port twice. Used by {{gtMethod:GtLWorkbenchOperationExamples>>#parallelAllocationsNeverGetTheSamePort}}.
"
Class {
	#name : 'GtLPausingPortProbe',
	#superclass : 'Object',
	#instVars : [
		'entered',
		'release',
		'calls'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'accessing' }
GtLPausingPortProbe >> entered [
	^ entered
]

{ #category : 'initialization' }
GtLPausingPortProbe >> initialize [
	super initialize.
	entered := Semaphore new.
	release := Semaphore new.
	calls := 0
]

{ #category : 'probing' }
GtLPausingPortProbe >> isHeld: aPort [
	^ self isListening: aPort
]

{ #category : 'probing' }
GtLPausingPortProbe >> isListening: aPort [
	calls := calls + 1.
	calls = 1
		ifTrue: [ entered signal.
			release waitTimeoutMilliseconds: 2000 ].
	^ false
]

{ #category : 'accessing' }
GtLPausingPortProbe >> release [
	release signal
]
