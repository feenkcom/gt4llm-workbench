"
I am one probe of a work session by the monitor: what was found, and when.

I hold what the probe observed: the session folder and the problems of its `session.json`, whether the installation is complete, the image's status file and whether its process is alive, the image's pulse and a crash it left, the ports that listen (and those another process holds), whether MCP answers and the control channel is verified, the agent's liveness and the latest hook event. The status of the work session ({{gtClass:GtLWorkSessionStatus}}), its views and its gates are derived from me, so they all read one consistent observation.

Only the monitor makes me ({{gtClass:GtLWorkbenchMonitor}}), and I am not changed once cached: a hook event consumed later answers a copy ({{gtMethod:GtLWorkSessionFacts>>#withLatestAgentEvent:}}). The facts that differ from the previous probe ({{gtMethod:GtLWorkSessionFacts>>#changedFactNamesFrom:}}) make a plan judged on the older ones stale. Destructive steps do not trust me: they check fresh state themselves, read when they run ({{gtClass:GtLWorkSession}}).
"
Class {
	#name : 'GtLWorkSessionFacts',
	#superclass : 'Object',
	#instVars : [
		'probedAt',
		'hasDirectory',
		'descriptorProblems',
		'rowProblems',
		'installationComplete',
		'imageStatus',
		'imageAlive',
		'startedOutside',
		'listeningPorts',
		'foreignPorts',
		'mcpAnswers',
		'channelVerified',
		'channelTimedOut',
		'latestAgentEvent',
		'imageState',
		'agentLiveness',
		'pulse',
		'crash',
		'installationUser',
		'pulseNotRespondingReason'
	],
	#category : 'Gt4Llm-Workbench-Status',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Status'
}

{ #category : 'accessing' }
GtLWorkSessionFacts >> agentLiveness [
	^ agentLiveness ifNil: [ GtLAgentLiveness gone ]
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> agentLiveness: anAgentLiveness [
	agentLiveness := anAgentLiveness
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> agentRunAlive [
	"An unknown liveness keeps the run alive for the gates."

	^ self agentLiveness isGone not
]

{ #category : 'comparing' }
GtLWorkSessionFacts >> changedFactNamesFrom: aFacts [
	"The names of my compared facts whose values differ from those of aFacts, in the order of comparedFacts; all of them when there were no facts before."

	| theMine theOthers |
	theMine := self comparedFacts.
	aFacts ifNil: [ ^ theMine collect: [ :each | each key ] ].
	theOthers := aFacts comparedFacts.
	^ (1 to: theMine size)
		select: [ :each | (theMine at: each) value ~= (theOthers at: each) value ]
		thenCollect: [ :each | (theMine at: each) key ]

]

{ #category : 'accessing' }
GtLWorkSessionFacts >> channelTimedOut [
	^ channelTimedOut ifNil: [ false ]
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> channelTimedOut: aBoolean [
	channelTimedOut := aBoolean
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> channelVerified [
	^ channelVerified ifNil: [ false ]
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> channelVerified: aBoolean [
	channelVerified := aBoolean
]

{ #category : 'comparing' }
GtLWorkSessionFacts >> comparedFacts [
	"Each fact a probe compares, name -> value: the facts whose values changed are noted on the work session's target, so a plan judged meanwhile is refused as stale with their names (changedFactNamesFrom:). Each feeds the status that the gates read."

	^ {'hasDirectory' -> self hasDirectory.
		'descriptorProblems' -> self descriptorProblems size.
		'rowProblems' -> self rowProblems asArray.
		'installationComplete' -> self installationComplete.
		'imageStatus' -> (imageStatus ifNotNil: [ :aStatus | aStatus state ]).
		'imageAlive' -> self imageAlive.
		'imageState' -> imageState.
		'startedOutside' -> self startedOutside.
		'listeningPorts' -> self listeningPorts asArray.
		'foreignPorts' -> self foreignPorts asArray.
		'mcpAnswers' -> self mcpAnswers.
		'channelVerified' -> self channelVerified.
		'channelTimedOut' -> self channelTimedOut.
		'agentRunAlive' -> self agentRunAlive.
		'agentLiveness' -> self agentLiveness printString.
		'latestAgentEvent' -> (latestAgentEvent ifNotNil: [ :anEvent | anEvent kind ]).
		'pulseNotRespondingReason' -> pulseNotRespondingReason.
		'crash' -> crash}

]

{ #category : 'accessing' }
GtLWorkSessionFacts >> crash [
	"How my image ended while no operation stopped it (a GtLImageCrash), or nil."

	^ crash
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> crash: anImageCrash [
	crash := anImageCrash
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> descriptorProblems [
	^ descriptorProblems ifNil: [ #() ]
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> descriptorProblems: aCollection [
	descriptorProblems := aCollection
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> foreignPorts [
	^ foreignPorts ifNil: [ #() ]
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> foreignPorts: aCollection [
	foreignPorts := aCollection
]

{ #category : 'gt-extensions' }
GtLWorkSessionFacts >> gtFactsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Facts';
		priority: 10;
		question: 'What did the last probe find about this work session?';
		items: [ {'Probed at' -> probedAt.
				'Directory' -> self hasDirectory.
				'Descriptor problems' -> self descriptorProblems.
				'Row problems (state kept)' -> self rowProblems.
				'Installation complete' -> self installationComplete.
				'Image status' -> imageStatus.
				'Image process alive (identity)' -> self imageAlive.
				'Image state (its status file)' -> imageState.
				'Image pulse (its watchdog)' -> pulse.
				'Not responding (its pulse)' -> pulseNotRespondingReason.
				'Crash (ended while no operation stopped it)' -> crash.
				'Started outside' -> self startedOutside.
				'Listening ports' -> self listeningPorts.
				'Ports held by others' -> self foreignPorts.
				'MCP answers' -> self mcpAnswers.
				'Channel verified' -> self channelVerified.
				'Channel timed out' -> self channelTimedOut.
				'Agent run alive' -> self agentRunAlive.
				'Agent liveness (alive, gone, unknown)' -> self agentLiveness.
				'Latest agent event' -> latestAgentEvent} ];
		column: 'Fact' text: [ :each | each key ];
		column: 'Value' text: [ :each | each value printString ];
		send: [ :each | each value ]
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> hasDirectory [
	^ hasDirectory ifNil: [ false ]
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> hasDirectory: aBoolean [
	hasDirectory := aBoolean
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> imageAlive [
	^ imageAlive ifNil: [ false ]
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> imageAlive: aBoolean [
	imageAlive := aBoolean
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> imageState [
	"The state the live VM's own status file reports (#starting, #ready, #failed); #starting while it wrote none; nil without a live VM."

	^ imageState
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> imageState: aSymbol [
	imageState := aSymbol
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> imageStatus [
	^ imageStatus
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> imageStatus: anImageStatus [
	imageStatus := anImageStatus
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> installationComplete [
	^ installationComplete ifNil: [ false ]
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> installationComplete: aBoolean [
	installationComplete := aBoolean
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> installationUser [
	"The name of another work session whose live image runs from this installation, as the monitor last saw it."

	^ installationUser
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> installationUser: aString [
	installationUser := aString
]

{ #category : 'testing' }
GtLWorkSessionFacts >> isImageRunning [
	"Running needs the identity alive and the image's own status ready, or a verified channel."

	^ self imageAlive and: [ imageState = #ready or: [ self channelVerified ] ]
]

{ #category : 'testing' }
GtLWorkSessionFacts >> isImageStarting [
	^ self imageAlive
		and: [ imageState = #starting and: [ self channelVerified not ] ]
]

{ #category : 'testing' }
GtLWorkSessionFacts >> isNotResponding [
	"A verified channel is not re-checked, so an image that stops answering after it was ready is known by its pulse."

	^ self imageAlive
		and: [ pulseNotRespondingReason notNil
				or: [ self channelTimedOut and: [ self mcpAnswers not ] ] ]
]

{ #category : 'testing' }
GtLWorkSessionFacts >> isStartupFailed [
	^ self imageAlive and: [ imageState = #failed ]
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> latestAgentEvent [
	^ latestAgentEvent
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> latestAgentEvent: anAgentEvent [
	latestAgentEvent := anAgentEvent
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> listeningPorts [
	^ listeningPorts ifNil: [ #() ]
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> listeningPorts: aCollection [
	listeningPorts := aCollection
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> mcpAnswers [
	^ mcpAnswers ifNil: [ false ]
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> mcpAnswers: aBoolean [
	mcpAnswers := aBoolean
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> notRespondingReason [
	^ pulseNotRespondingReason
		ifNil: [ 'image process alive, control channel and MCP time out' ]
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> probedAt [
	^ probedAt
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> probedAt: aDateAndTime [
	probedAt := aDateAndTime
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> pulse [
	^ pulse
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> pulse: aPulse [
	pulse := aPulse
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> pulseNotRespondingReason [
	"Why the live image's own pulse says that it does not respond, or nil."

	^ pulseNotRespondingReason
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> pulseNotRespondingReason: aString [
	pulseNotRespondingReason := aString
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> rowProblems [
	^ rowProblems ifNil: [ #() ]
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> rowProblems: aCollection [
	"Problems shown on the row that change no state, such as a known row's descriptor that turned unreadable."

	rowProblems := aCollection
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> startedOutside [
	^ startedOutside ifNil: [ false ]
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> startedOutside: aBoolean [
	startedOutside := aBoolean
]

{ #category : 'accessing' }
GtLWorkSessionFacts >> stoppedReason [
	crash ifNotNil: [ :aCrash | ^ aCrash reason ].
	^ installationUser
		ifNil: [ 'installation present, no image process' ]
		ifNotNil: [ :aName | 'installation in use by ' , aName ]
]

{ #category : 'copying' }
GtLWorkSessionFacts >> withLatestAgentEvent: anAgentEvent [
	"Facts are not changed once cached: a consumed event answers new facts."

	^ self copy
		latestAgentEvent: anAgentEvent;
		yourself
]
