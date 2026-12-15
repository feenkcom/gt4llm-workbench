"
I am a clock for examples that moves only when told (advance:). Stamps in descriptors, journals and traces are then the same at every run.
"
Class {
	#name : 'GtLFakeClock',
	#superclass : 'GtLWorkbenchClock',
	#instVars : [
		'now'
	],
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'accessing' }
GtLFakeClock >> advance: aDuration [
	now := now + aDuration
]

{ #category : 'initialization' }
GtLFakeClock >> initialize [
	super initialize.
	now := DateAndTime
			year: 2026
			month: 12
			day: 2
			hour: 10
			minute: 0
			second: 0
]

{ #category : 'accessing' }
GtLFakeClock >> now [
	^ now
]
