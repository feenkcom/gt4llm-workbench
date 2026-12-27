"
I am a scheduler for examples that keeps the operations pending until the example runs them one by one.

I stand for the {{gtClass:GtLBackgroundScheduler}}: {{gtMethod:GtLSteppedScheduler>>#schedule:}} only queues the operation, and {{gtMethod:GtLSteppedScheduler>>#runNext}} runs the oldest one to its end. Between the two the operation is admitted but has not run, so an example looks at a work session, a menu or a tool while an operation is in flight, or starts a second operation beside it, without a real process and without timing. Many example classes use me, among them {{gtClass:GtLWorkbenchStopAllExamples}}, {{gtClass:GtLWorkbenchActionsExamples}}, {{gtClass:GtLWorkbenchLevelOperationExamples}}, GtLWorkbenchScripterExamples, GtLWorkbenchBridgeExamples and GtLWorkbenchEnablementExamples.
"
Class {
	#name : 'GtLSteppedScheduler',
	#superclass : 'GtLOperationScheduler',
	#instVars : [
		'pending'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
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
