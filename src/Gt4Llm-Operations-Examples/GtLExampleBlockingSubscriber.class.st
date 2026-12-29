"
I am a subscriber of an operation environment that holds the process appending one event, so that an example can act at that exact point.

Made with {{gtMethod:GtLExampleBlockingSubscriber class>>#blockingAt:}}, I block the process that appends the named event until {{gtMethod:GtLExampleBlockingSubscriber>>#release}}, at most 5 s, and say so in {{gtMethod:GtLExampleBlockingSubscriber>>#isBlocked}}; the example can terminate that process meanwhile, or note another lease holder. Made with {{gtMethod:GtLExampleBlockingSubscriber class>>#at:do:}}, I run a block with the operation and the event there instead.

{{gtClass:GtLOperationCancelExamples}}, {{gtClass:GtLOperationLeaseExamples}} and {{gtClass:GtLOperationRunnerExamples}} use me.
"
Class {
	#name : 'GtLExampleBlockingSubscriber',
	#superclass : 'Object',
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
GtLExampleBlockingSubscriber class >> at: anEventName do: aBlock [
	^ (self blockingAt: anEventName) setAction: aBlock
]

{ #category : 'instance creation' }
GtLExampleBlockingSubscriber class >> blockingAt: anEventName [
	^ self new setEventName: anEventName
]

{ #category : 'accessing' }
GtLExampleBlockingSubscriber >> isBlocked [
	^ isBlocked
]

{ #category : 'observing' }
GtLExampleBlockingSubscriber >> operation: anOperation appended: anEvent [
	anEvent name = eventName
		ifFalse: [ ^ self ].
	action ifNotNil: [ ^ action value: anOperation value: anEvent ].
	isBlocked := true.
	gate waitTimeoutMilliseconds: 5000
]

{ #category : 'observing' }
GtLExampleBlockingSubscriber >> release [
	gate signal
]

{ #category : 'initialization' }
GtLExampleBlockingSubscriber >> setAction: aBlock [
	action := aBlock
]

{ #category : 'initialization' }
GtLExampleBlockingSubscriber >> setEventName: anEventName [
	eventName := anEventName.
	gate := Semaphore new.
	isBlocked := false
]

{ #category : 'subscribing' }
GtLExampleBlockingSubscriber >> value: anOperationEventAppended [
	self
		operation: anOperationEventAppended operation
		appended: anOperationEventAppended event
]
