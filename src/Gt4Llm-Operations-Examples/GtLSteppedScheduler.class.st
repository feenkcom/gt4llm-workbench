"
I am a scheduler for examples that keeps operations and background work pending until the example runs them one by one.

I stand in for the {{gtClass:GtLForkingScheduler}}. {{gtMethod:GtLSteppedScheduler>>#schedule:}} only queues the operation. {{gtMethod:GtLSteppedScheduler>>#promiseOf:named:}} queues background work that ends with a value (a read, the settle of an end; a probe's process is not held back). {{gtMethod:GtLSteppedScheduler>>#runNext}} runs the oldest one to its end, together with the background work it set off meanwhile. In between, the operation is admitted but pending, so an example can look at a work session, a menu or a tool while an operation is in flight, or start a second one beside it, without a real process and without timing. {{gtClass:GtLOperationRunnerExamples}} and many example classes of the workbench use me.
"
Class {
	#name : 'GtLSteppedScheduler',
	#superclass : 'GtLOperationScheduler',
	#instVars : [
		'pending'
	],
	#category : 'Gt4Llm-Operations-Examples-Support',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Support'
}

{ #category : 'accessing' }
GtLSteppedScheduler >> pending [
	^ pending ifNil: [ pending := OrderedCollection new ]
]

{ #category : 'scheduling' }
GtLSteppedScheduler >> promiseOf: aBlock named: aString [
	"Background work that ends with a value waits for runNext, as an operation does. A process asked for (a probe of the monitor) is not held back."

	| aPromise |
	aPromise := AsyncManualPromise new.
	self pending
		add: [ (super promiseOf: aBlock named: aString)
				then: [ :aValue | aPromise fulfillWithValue: aValue ]
				otherwise: [ :anError | aPromise rejectWithError: anError ] ].
	^ aPromise
]

{ #category : 'private' }
GtLSteppedScheduler >> run: anOperationOrBlock [
	anOperationOrBlock isBlock
		ifTrue: [ anOperationOrBlock value ]
		ifFalse: [ super run: anOperationOrBlock ]
]

{ #category : 'scheduling' }
GtLSteppedScheduler >> runNext [
	"The oldest pending operation or background work to its end, then the background work it gave me meanwhile (a settle after its end, a read it asked for), so one step is an operation with what it set off; operations it submitted stay pending."

	| aCount theQueued |
	self pending ifEmpty: [ ^ self ].
	aCount := self pending size - 1.
	self run: self pending removeFirst.
	theQueued := (self pending allButFirst: aCount)
			select: [ :each | each isBlock ].
	self pending removeAll: theQueued.
	theQueued do: [ :each | self run: each ]
]

{ #category : 'scheduling' }
GtLSteppedScheduler >> schedule: anOperation [
	self pending add: anOperation
]
