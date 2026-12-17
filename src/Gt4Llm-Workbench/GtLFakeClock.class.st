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
GtLFakeClock class >> start [
	"The instant every fake clock starts at: 10:00 on 2 December 2026 in the image's time zone, so the times the views show are the same in every zone. Fixtures write the agents' record times from it (utcStampAt:)."

	^ DateAndTime
		year: 2026
		month: 12
		day: 2
		hour: 10
		minute: 0
		second: 0
]

{ #category : 'accessing' }
GtLFakeClock class >> utcStampAt: aSecond [
	"aSecond seconds after the start, as an agent writes a time into its records: in UTC, with milliseconds and a Z."

	| aTime |
	aTime := (self start + aSecond seconds) asUTC.
	^ aTime asDate yyyymmdd , 'T' , aTime asTime print24 , '.000Z'
]

{ #category : 'accessing' }
GtLFakeClock >> advance: aDuration [
	now := now + aDuration
]

{ #category : 'initialization' }
GtLFakeClock >> initialize [
	super initialize.
	now := self class start
]

{ #category : 'accessing' }
GtLFakeClock >> now [
	^ now
]
