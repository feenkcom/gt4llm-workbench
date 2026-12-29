"
I am a forking scheduler for examples whose processes record their errors instead of opening a debugger.

I fork as the real {{gtClass:GtLForkingScheduler}} does, but each process I make, of an operation, of its end or of background work, gets my {{gtMethod:GtLErrorRecordingScheduler>>#errorRecorder}} ({{gtClass:GtLExampleErrorRecorder}} unless an example gives its own) as its error handler, so an error at the bottom of one is recorded, never a debugger or the quit of a headless image; {{gtMethod:GtLErrorRecordingScheduler>>#processes}} keeps the processes for the example to look at. Used by the terminate examples of {{gtClass:GtLOperationCancelExamples}}, the {{gtClass:GtLInvariantChecker}} and {{gtMethod:GtLWorkbenchResilienceExamples>>#workSessionWhoseProbeIsHeldInItsLock}}.
"
Class {
	#name : 'GtLErrorRecordingScheduler',
	#superclass : 'GtLForkingScheduler',
	#instVars : [
		'errorRecorder',
		'processes'
	],
	#category : 'Gt4Llm-Operations-Examples-Support',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Support'
}

{ #category : 'accessing' }
GtLErrorRecordingScheduler >> errorRecorder [
	^ errorRecorder ifNil: [ errorRecorder := GtLExampleErrorRecorder new ]
]

{ #category : 'accessing' }
GtLErrorRecordingScheduler >> errorRecorder: anErrorHandler [
	"anErrorHandler gets handleError: for an error that reaches the bottom of a process I make (Process>>errorHandler:)."

	errorRecorder := anErrorHandler
]

{ #category : 'scheduling' }
GtLErrorRecordingScheduler >> newProcessFor: aBlock named: aString [
	| aProcess |
	aProcess := super newProcessFor: aBlock named: aString.
	aProcess errorHandler: self errorRecorder.
	self processes add: aProcess.
	^ aProcess
]

{ #category : 'accessing' }
GtLErrorRecordingScheduler >> processes [
	^ processes ifNil: [ processes := OrderedCollection new ]
]
