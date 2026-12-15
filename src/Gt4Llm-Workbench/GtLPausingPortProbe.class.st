"
I am a port probe that sees no port listening and pauses in my first probe until I am released, like a socket connect that yields: examples interleave two allocations at the point where an allocator without a lock would hand out one port twice.
"
Class {
	#name : 'GtLPausingPortProbe',
	#superclass : 'Object',
	#instVars : [
		'entered',
		'release',
		'calls'
	],
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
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
