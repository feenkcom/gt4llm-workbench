"
I am an operation observer that holds the process appending one event, so that an example can act at that exact point.

Made with {{gtMethod:GtLExampleBlockingObserver class>>#blockingAt:}}, I block the process that appends the named event until {{gtMethod:GtLExampleBlockingObserver>>#release}}, at most 5 s, and say so in {{gtMethod:GtLExampleBlockingObserver>>#isBlocked}}; the example can terminate that process meanwhile, or note another lease holder. Made with {{gtMethod:GtLExampleBlockingObserver class>>#at:do:}}, I run a block with the operation and the event there instead.

{{gtClass:GtLOperationCancelExamples}}, {{gtClass:GtLOperationLeaseExamples}} and {{gtClass:GtLOperationRunnerExamples}} use me.
"
Class {
	#name : 'GtLExampleBlockingObserver',
	#superclass : 'GtLOperationObserver',
	#instVars : [
		'eventName',
		'gate',
		'isBlocked',
		'action'
	],
	#category : 'Gt4Llm-Operations-Examples-Support',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Support'
}

{ #category : 'instance creation' }
GtLExampleBlockingObserver class >> at: anEventName do: aBlock [
	^ (self blockingAt: anEventName) setAction: aBlock
]

{ #category : 'instance creation' }
GtLExampleBlockingObserver class >> blockingAt: anEventName [
	^ self new setEventName: anEventName
]

{ #category : 'accessing' }
GtLExampleBlockingObserver >> isBlocked [
	^ isBlocked
]

{ #category : 'observing' }
GtLExampleBlockingObserver >> operation: anOperation appended: anEvent [
	anEvent name = eventName
		ifFalse: [ ^ self ].
	action ifNotNil: [ ^ action value: anOperation value: anEvent ].
	isBlocked := true.
	gate waitTimeoutMilliseconds: 5000
]

{ #category : 'observing' }
GtLExampleBlockingObserver >> release [
	gate signal
]

{ #category : 'initialization' }
GtLExampleBlockingObserver >> setAction: aBlock [
	action := aBlock
]

{ #category : 'initialization' }
GtLExampleBlockingObserver >> setEventName: anEventName [
	eventName := anEventName.
	gate := Semaphore new.
	isBlocked := false
]
