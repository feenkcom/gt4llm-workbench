"
I am a clock for examples that moves only when an example tells it to.

I stand for the {{gtClass:GtLWorkbenchClock}} of the workbench system: I start at {{gtMethod:GtLFakeClock class>>#start}}, 10:00 on 2 December 2026 in the image's time zone, and move only by {{gtMethod:GtLFakeClock>>#advance:}} (which {{gtClass:GtLFakeConditionPoller}} sends as it polls). So the times in descriptors, journals, traces and views are the same at every run and in every zone. {{gtMethod:GtLFakeClock class>>#utcStampAt:}} writes a time a number of seconds after the start as an agent writes it into its records, so fixtures of transcripts and rollouts agree with the clock.

I am the clock of the examples' fake system ({{gtMethod:GtLWorkbenchExamples>>#fakeEnvironmentWithHome:host:}}); {{gtClass:GtLClaudeTranscriptRecords}}, {{gtClass:GtLWorkbenchCodexSessionExamples}}, {{gtClass:GtLWorkSessionAgentExamples}} and {{gtClass:GtLWorkbenchScripterExamples}} use my stamps or my start directly.
"
Class {
	#name : 'GtLFakeClock',
	#superclass : 'GtLWorkbenchClock',
	#instVars : [
		'now'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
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
