"
I am one startup step as its startup run ran it: its state and message from the image status and its step record. I am a row of the startup run's Steps view, with the same protocol as a trace entry.
"
Class {
	#name : 'GtLStartupStepTrace',
	#superclass : 'Object',
	#instVars : [
		'run',
		'step'
	],
	#category : 'Gt4Llm-Workbench-Session-Trace',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Trace'
}

{ #category : 'instance creation' }
GtLStartupStepTrace class >> of: aStep in: aStartupRun [
	^ self new setStep: aStep run: aStartupRun
]

{ #category : 'accessing' }
GtLStartupStepTrace >> record [
	^ run recordOf: step
]

{ #category : 'initialization' }
GtLStartupStepTrace >> setStep: aStep run: aStartupRun [
	step := aStep.
	run := aStartupRun
]

{ #category : 'views' }
GtLStartupStepTrace >> traceChildren [
	^ self record entries
]

{ #category : 'views' }
GtLStartupStepTrace >> traceDetailText [
	^ ((run statusOf: step at: 'state') ifNil: [ 'pending' ]) asString
		, ((run statusOf: step at: 'message')
				ifNil: [ '' ]
				ifNotNil: [ :aMessage | ': ' , aMessage ])
]

{ #category : 'views' }
GtLStartupStepTrace >> traceDurationText [
	^ self record durationText
]

{ #category : 'views' }
GtLStartupStepTrace >> traceLabel [
	^ step label
]

{ #category : 'views' }
GtLStartupStepTrace >> traceTimeText [
	^ self record startedText
]
