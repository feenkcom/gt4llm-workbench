"
I am a scheduler that keeps operations pending until runNext; examples use me to look at a work session while an operation is in flight.
"
Class {
	#name : 'GtLSteppedScheduler',
	#superclass : 'GtLOperationScheduler',
	#instVars : [
		'pending'
	],
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'accessing' }
GtLSteppedScheduler >> pending [
	^ pending ifNil: [ pending := OrderedCollection new ]
]

{ #category : 'scheduling' }
GtLSteppedScheduler >> runNext [
	self pending ifNotEmpty: [ self pending removeFirst run ]
]

{ #category : 'scheduling' }
GtLSteppedScheduler >> schedule: anOperation [
	self pending add: anOperation
]
