"
I am one probe of a work session by the monitor: what was found, and when.

I hold what the probe observed: the session folder and the work session's problems as they were then ({{gtMethod:GtLWorkSessionProbe>>#problems}}: the blocking ones, such as those of its `session.json`, and the notes), whether the installation is complete, the image's status file and whether its process is alive, the image's pulse and a crash it left, the ports that listen (and those another process holds), whether MCP answers and the control channel is verified, the agent's liveness and the latest hook event. The status of the work session ({{gtClass:GtLWorkSessionStatus}}), its views and its gates are derived from me, so they all read one consistent observation.

Only the monitor makes me ({{gtClass:GtLWorkbenchMonitor}}), and I am not changed once cached: a hook event consumed later answers a copy ({{gtMethod:GtLWorkSessionProbe>>#withLatestAgentEvent:}}). The facts that differ from the previous probe ({{gtMethod:GtLWorkSessionProbe>>#changedFactNamesFrom:}}) make a plan judged on the older ones stale. Destructive steps do not trust me: they check fresh state themselves, read when they run ({{gtClass:GtLWorkSession}}).
"
Class {
	#name : 'GtLWorkSessionProbe',
	#superclass : 'Object',
	#instVars : [
		'probedAt',
		'hasDirectory',
		'installationComplete',
		'startupStatus',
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
		'pulseNotRespondingReason',
		'problems'
	],
	#category : 'Gt4Llm-Workbench-Status',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Status'
}

{ #category : 'accessing' }
GtLWorkSessionProbe >> agentLiveness [
	^ agentLiveness ifNil: [ GtLAgentLiveness gone ]
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> agentLiveness: anAgentLiveness [
	agentLiveness := anAgentLiveness
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> agentRunAlive [
	"An unknown liveness keeps the run alive for the gates."

	^ self agentLiveness isGone not
]

{ #category : 'comparing' }
GtLWorkSessionProbe >> changedFactNamesFrom: aFacts [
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
GtLWorkSessionProbe >> channelTimedOut [
	^ channelTimedOut ifNil: [ false ]
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> channelTimedOut: aBoolean [
	channelTimedOut := aBoolean
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> channelVerified [
	^ channelVerified ifNil: [ false ]
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> channelVerified: aBoolean [
	channelVerified := aBoolean
]

{ #category : 'comparing' }
GtLWorkSessionProbe >> comparedFacts [
	"Each fact a probe compares, name -> value: the facts whose values changed are noted on the work session's target, so a plan judged meanwhile is refused as stale with their names (changedFactNamesFrom:). Each feeds the status that the gates read."

	^ {'hasDirectory' -> self hasDirectory.
		'blockingProblems' -> self problems blocking size.
		'problemNotes' -> self problems notes.
		'installationComplete' -> self installationComplete.
		'startupStatus' -> (startupStatus ifNotNil: [ :aStatus | aStatus state ]).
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
GtLWorkSessionProbe >> crash [
	"How my image ended while no operation stopped it (a GtLImageCrash), or nil."

	^ crash
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> crash: anImageCrash [
	crash := anImageCrash
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> foreignPorts [
	^ foreignPorts ifNil: [ #() ]
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> foreignPorts: aCollection [
	foreignPorts := aCollection
]

{ #category : 'views' }
GtLWorkSessionProbe >> gtProbeFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Probe';
		priority: 10;
		question: 'What did the last probe find about this work session?';
		items: [ {'Probed at' -> probedAt.
				'Directory' -> self hasDirectory.
				'Blocking problems' -> self problems blocking.
				'Problem notes (state kept)' -> self problems notes.
				'Installation complete' -> self installationComplete.
				'Startup status' -> startupStatus.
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
		column: 'Value' text: [ :each | GtLViewText of: each value ];
		send: [ :each | each value ]
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> hasDirectory [
	^ hasDirectory ifNil: [ false ]
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> hasDirectory: aBoolean [
	hasDirectory := aBoolean
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> imageAlive [
	^ imageAlive ifNil: [ false ]
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> imageAlive: aBoolean [
	imageAlive := aBoolean
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> imageState [
	"The state the live VM's own status file reports (#starting, #ready, #failed); #starting while it wrote none; nil without a live VM."

	^ imageState
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> imageState: aSymbol [
	imageState := aSymbol
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> installationComplete [
	^ installationComplete ifNil: [ false ]
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> installationComplete: aBoolean [
	installationComplete := aBoolean
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> installationUser [
	"The name of another work session whose live image runs from this installation, as the monitor last saw it."

	^ installationUser
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> installationUser: aString [
	installationUser := aString
]

{ #category : 'testing' }
GtLWorkSessionProbe >> isImageRunning [
	"Running needs the identity alive and the image's own status ready, or a verified channel."

	^ self imageAlive and: [ imageState = #ready or: [ self channelVerified ] ]
]

{ #category : 'testing' }
GtLWorkSessionProbe >> isImageStarting [
	^ self imageAlive
		and: [ imageState = #starting and: [ self channelVerified not ] ]
]

{ #category : 'testing' }
GtLWorkSessionProbe >> isNotResponding [
	"A verified channel is not re-checked, so an image that stops answering after it was ready is known by its pulse."

	^ self imageAlive
		and: [ pulseNotRespondingReason notNil
				or: [ self channelTimedOut and: [ self mcpAnswers not ] ] ]
]

{ #category : 'testing' }
GtLWorkSessionProbe >> isStartupFailed [
	^ self imageAlive and: [ imageState = #failed ]
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> latestAgentEvent [
	^ latestAgentEvent
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> latestAgentEvent: anAgentEvent [
	latestAgentEvent := anAgentEvent
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> listeningPorts [
	^ listeningPorts ifNil: [ #() ]
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> listeningPorts: aCollection [
	listeningPorts := aCollection
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> mcpAnswers [
	^ mcpAnswers ifNil: [ false ]
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> mcpAnswers: aBoolean [
	mcpAnswers := aBoolean
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> notRespondingReason [
	^ pulseNotRespondingReason
		ifNil: [ 'image process alive, control channel and MCP time out' ]
]

{ #category : 'printing' }
GtLWorkSessionProbe >> printOn: aStream [
	aStream nextPutAll: 'probe'.
	probedAt
		ifNotNil: [ aStream
				nextPutAll: ' at ';
				nextPutAll: (GtLViewText of: probedAt) ].
	aStream
		nextPutAll: (self imageAlive ifTrue: [ ': image alive' ] ifFalse: [ ': image not running' ]).
	imageState
		ifNotNil: [ aStream
				nextPutAll: ', ';
				nextPutAll: imageState asString ]
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> probedAt [
	^ probedAt
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> probedAt: aDateAndTime [
	probedAt := aDateAndTime
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> problems [
	"The work session's problems at the probe (GtLWorkSessionProblems>>#snapshot): the blocking ones hold the state Descriptor problem, the notes change no state."

	^ problems ifNil: [ GtLWorkSessionProblems none ]
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> problems: aWorkSessionProblems [
	problems := aWorkSessionProblems
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> pulse [
	^ pulse
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> pulse: aPulse [
	pulse := aPulse
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> pulseNotRespondingReason [
	"Why the live image's own pulse says that it does not respond, or nil."

	^ pulseNotRespondingReason
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> pulseNotRespondingReason: aString [
	pulseNotRespondingReason := aString
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> startedOutside [
	^ startedOutside ifNil: [ false ]
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> startedOutside: aBoolean [
	startedOutside := aBoolean
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> startupStatus [
	^ startupStatus
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> startupStatus: aStartupStatus [
	startupStatus := aStartupStatus
]

{ #category : 'accessing' }
GtLWorkSessionProbe >> stoppedReason [
	crash ifNotNil: [ :aCrash | ^ aCrash reason ].
	^ installationUser
		ifNil: [ 'installation present, no image process' ]
		ifNotNil: [ :aName | 'installation in use by ' , aName ]
]

{ #category : 'copying' }
GtLWorkSessionProbe >> withLatestAgentEvent: anAgentEvent [
	"Facts are not changed once cached: a consumed event answers new facts."

	^ self copy
		latestAgentEvent: anAgentEvent;
		yourself
]
