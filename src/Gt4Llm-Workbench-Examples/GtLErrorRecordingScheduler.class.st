"
I am a background scheduler for examples whose processes record their errors instead of opening a debugger.

I fork as the real {{gtClass:GtLBackgroundScheduler}} does, but each background process I make gets my {{gtMethod:GtLErrorRecordingScheduler>>#errorRecorder}} ({{gtClass:GtLExampleErrorRecorder}}) as its error handler, so an error at the bottom of a probe is recorded, never a debugger or the quit of a headless image; {{gtMethod:GtLErrorRecordingScheduler>>#processes}} keeps the processes for the example to look at. Used by {{gtMethod:GtLWorkbenchResilienceExamples>>#workSessionWhoseProbeIsHeldInItsLock}}.
"
Class {
	#name : 'GtLErrorRecordingScheduler',
	#superclass : 'GtLBackgroundScheduler',
	#instVars : [
		'errorRecorder',
		'processes'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'accessing' }
GtLErrorRecordingScheduler >> errorRecorder [
	^ errorRecorder ifNil: [ errorRecorder := GtLExampleErrorRecorder new ]
]

{ #category : 'scheduling' }
GtLErrorRecordingScheduler >> newProcessFor: aBlock named: aString priority: aPriority [
	| aProcess |
	aProcess := super
			newProcessFor: aBlock
			named: aString
			priority: aPriority.
	aProcess errorHandler: self errorRecorder.
	self processes add: aProcess.
	^ aProcess
]

{ #category : 'accessing' }
GtLErrorRecordingScheduler >> processes [
	^ processes ifNil: [ processes := OrderedCollection new ]
]
