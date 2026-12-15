"
I am the status of a work session now, derived from the monitor's facts, the running operation and the spec's capabilities, so that every view, gate and tool reads the same answer. I hold its state (a row of the state table, GtLWorkSessionState) with its reason, its agent state (#none, #working, #needsPermission, #waitingForYou, #unknown, #launchFailed or #ended) and the gates: which operation is allowed and why not. The glance badge (GtLGlanceStatus) is derived from me. When the last probe of the work session failed my facts are old: isStale says so and staleReason says why.
"
Class {
	#name : 'GtLWorkSessionStatus',
	#superclass : 'Object',
	#instVars : [
		'state',
		'reason',
		'agentState',
		'busyOperation',
		'facts',
		'capabilities',
		'registry',
		'staleReason'
	],
	#category : 'Gt4Llm-Workbench-Status',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Status'
}

{ #category : 'accessing' }
GtLWorkSessionStatus class >> agentStateKeys [
	"What agentState answers (deriveAgentState)."

	^ #(#none #working #waitingForYou #needsPermission #unknown #ended #launchFailed)
]

{ #category : 'instance creation' }
GtLWorkSessionStatus class >> facts: aFacts busy: anOperation capabilities: aCapabilities registry: anOperationRegistry [
	^ self new
		setFacts: aFacts
		busy: anOperation
		capabilities: aCapabilities
		registry: anOperationRegistry
]

{ #category : 'accessing' }
GtLWorkSessionStatus >> agentLabel [
	^ {#none -> 'no agent'.
		#starting -> 'agent starting'.
		#working -> 'agent working'.
		#waitingForYou -> 'agent waiting for you'.
		#needsPermission -> 'agent needs permission'.
		#unknown -> 'agent liveness unknown'.
		#ended -> 'agent ended'.
		#launchFailed -> 'agent launch failed'} asDictionary at: agentState
]

{ #category : 'accessing' }
GtLWorkSessionStatus >> agentState [
	^ agentState
]

{ #category : 'gates' }
GtLWorkSessionStatus >> allowedOperations [
	^ (self gatedKinds
		select: [ :each | (each refusalReasonIn: self) isNil ]
		thenCollect: [ :each | each key ]) asArray
]

{ #category : 'gates' }
GtLWorkSessionStatus >> allows: anOperationKind [
	^ (self refusalReasonFor: anOperationKind) isNil
]

{ #category : 'deriving' }
GtLWorkSessionStatus >> busyReason [
	"Busy comes first: a work session being created has no facts yet, and its running step is the best now line."

	^ busyOperation currentStep
		ifNil: [ busyOperation label ]
		ifNotNil: [ :aStep | busyOperation label , ': ' , aStep label ]
]

{ #category : 'gates' }
GtLWorkSessionStatus >> capability: aKey [
	^ capabilities at: aKey ifAbsent: [ false ]
]

{ #category : 'gates' }
GtLWorkSessionStatus >> continueRefusal [
	"Why the conversation cannot be continued now, in full and in a few words; nil when it can."

	(self capability: #canResume)
		ifFalse: [ ^ #('the launch mode cannot resume' 'cannot resume') ].
	(self capability: #hasConversation)
		ifFalse: [ ^ #('there is no conversation to resume' 'no conversation') ].
	self isAgentRunAlive ifFalse: [ ^ nil ].
	(self capability: #canSendInput)
		ifFalse: [ ^ #('an agent run is alive' 'agent running') ].
	^ self isAgentWaitingForYou
		ifTrue: [ nil ]
		ifFalse: [ #('the agent is working: Continue when it waits for you, or stop it' 'agent working') ]

]

{ #category : 'deriving' }
GtLWorkSessionStatus >> deriveAgentState [
	"An alive run: first what the launch mode reports of the agent (an ACP session says whether it is prompting), then the latest hook event. A run that started without a prompt waits for one until the user sends it (#prompted)."

	| anEvent aLiveness |
	facts ifNil: [ ^ #none ].
	anEvent := facts latestAgentEvent.
	aLiveness := facts agentLiveness.
	facts agentRunAlive
		ifTrue: [ aLiveness isUnknown ifTrue: [ ^ #unknown ].
			aLiveness needsPermission ifTrue: [ ^ #needsPermission ].
			aLiveness isWorking
				ifNotNil: [ :isWorking | ^ isWorking ifTrue: [ #working ] ifFalse: [ #waitingForYou ] ].
			anEvent
				ifNotNil: [ anEvent isPermissionRequest ifTrue: [ ^ #needsPermission ].
					anEvent isTurnEnd ifTrue: [ ^ #waitingForYou ] ].
			((anEvent isNil or: [ anEvent isStart ])
				and: [ (self capability: #currentRunHasPrompt) not ])
				ifTrue: [ ^ #waitingForYou ].
			^ #working ].
	(capabilities at: #lastLaunchFailed ifAbsent: [ false ])
		ifTrue: [ ^ #launchFailed ].
	(capabilities at: #hasRuns ifAbsent: [ false ]) ifTrue: [ ^ #ended ].
	^ #none

]

{ #category : 'deriving' }
GtLWorkSessionStatus >> deriveState [
	"The rows with a live image identity come before Incomplete: a live image always offers Stop and Kill."

	busyOperation
		ifNotNil: [ ^ self state: GtLWorkSessionState busy reason: self busyReason ].
	facts
		ifNil: [ ^ self state: GtLWorkSessionState unknown reason: 'not probed yet' ].
	facts descriptorProblems
		ifNotEmpty: [ :theProblems | ^ self state: GtLWorkSessionState descriptorProblem reason: theProblems first ].
	facts isStartupFailed
		ifTrue: [ ^ self
				state: GtLWorkSessionState startupFailed
				reason: 'the image process is alive, its startup failed' ].
	facts isImageStarting
		ifTrue: [ ^ self
				state: GtLWorkSessionState starting
				reason: 'the image process is alive and has not reported ready' ].
	facts isUnresponsive
		ifTrue: [ ^ self
				state: GtLWorkSessionState unresponsive
				reason: facts unresponsiveReason ].
	facts isImageRunning
		ifTrue: [ ^ self
				state: (facts startedOutside
						ifTrue: [ GtLWorkSessionState adopted ]
						ifFalse: [ GtLWorkSessionState running ])
				reason: self agentLabel ].
	facts installationComplete
		ifFalse: [ ^ self
				state: GtLWorkSessionState incomplete
				reason: 'no complete installation' ].
	facts foreignPorts
		ifNotEmpty: [ :thePorts | 
			^ self
				state: GtLWorkSessionState conflict
				reason: 'port ' , thePorts first printString , ' is held by an unverified process' ].
	facts agentRunAlive
		ifTrue: [ ^ self
				state: GtLWorkSessionState imageDownAgentAlive
				reason: (facts crash
						ifNil: [ 'no image process, but the agent run is alive' ]
						ifNotNil: [ :aCrash | aCrash reason , '; the agent run is alive' ]) ].
	self state: GtLWorkSessionState stopped reason: facts stoppedReason
]

{ #category : 'accessing' }
GtLWorkSessionStatus >> facts [
	^ facts
]

{ #category : 'gates' }
GtLWorkSessionStatus >> gatedKinds [
	^ registry gatedKinds
]

{ #category : 'gt-extensions' }
GtLWorkSessionStatus >> gtGatesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Gates';
		priority: 10;
		question: 'Which operations may run now, on which states and conditions, and why are the others refused?';
		items: [ self gatedKinds ];
		column: 'Operation'
			text: [ :each | each label ]
			width: 170;
		column: 'Allowed'
			text: [ :each | 
				(each refusalReasonIn: self) isNil
					ifTrue: [ 'yes' asRopedText foreground: Color green darker ]
					ifFalse: [ 'no' asRopedText foreground: Color red ] ]
			width: 60;
		column: 'Why not'
			text: [ :each | (each refusalReasonIn: self) ifNil: [ '' ] ];
		column: 'Gate'
			text: [ :each | each gateText asRopedText foreground: Color gray ]
]

{ #category : 'gates' }
GtLWorkSessionStatus >> isAgentRunAlive [
	^ facts notNil and: [ facts agentRunAlive ]
]

{ #category : 'accessing' }
GtLWorkSessionStatus >> isAgentWaitingForYou [
	^ agentState = #waitingForYou

]

{ #category : 'testing' }
GtLWorkSessionStatus >> isBusy [
	^ busyOperation notNil
]

{ #category : 'gates' }
GtLWorkSessionStatus >> isImageAlive [
	^ facts notNil and: [ facts imageAlive ]
]

{ #category : 'testing' }
GtLWorkSessionStatus >> isInAgentState: anAgentState [
	^ self isInState: nil agentState: anAgentState
]

{ #category : 'testing' }
GtLWorkSessionStatus >> isInState: aStateKey [
	"aStateKey as a Symbol or a String; #running also matches a running adopted image."

	^ self isInState: aStateKey agentState: nil
]

{ #category : 'testing' }
GtLWorkSessionStatus >> isInState: aStateKeyOrNil agentState: anAgentStateOrNil [
	"Keys as Symbols or Strings, nil for either side that does not matter; #running also matches a running adopted image."

	^ (aStateKeyOrNil isNil
		or: [ state key asString = aStateKeyOrNil asString
				or: [ aStateKeyOrNil asString = 'running' and: [ state isRunning ] ] ])
		and: [ anAgentStateOrNil isNil
				or: [ agentState asString = anAgentStateOrNil asString ] ]
]

{ #category : 'testing' }
GtLWorkSessionStatus >> isStale [
	"Whether my facts are older than the last probe, which failed: they may not show the end of the last operation yet (staleReason)."

	^ staleReason notNil
]

{ #category : 'accessing' }
GtLWorkSessionStatus >> label [
	^ String
		streamContents: [ :aStream | 
			aStream
				nextPutAll: state label;
				nextPutAll: ' · ';
				nextPutAll: reason.
			self rowProblems
				do: [ :each | 
					aStream
						nextPutAll: ' · ';
						nextPutAll: each ] ]
]

{ #category : 'printing' }
GtLWorkSessionStatus >> printOn: aStream [
	aStream nextPutAll: self label
]

{ #category : 'accessing' }
GtLWorkSessionStatus >> reason [
	^ reason
]

{ #category : 'gates' }
GtLWorkSessionStatus >> refusalReasonFor: anOperationKey [
	^ (registry
		kindAt: anOperationKey
		ifAbsent: [ ^ anOperationKey , ' is not an operation of the registry' ])
		refusalReasonIn: self
]

{ #category : 'gates' }
GtLWorkSessionStatus >> refusalToContinueTheConversation [
	^ self continueRefusal ifNotNil: [ :aPair | aPair first ]

]

{ #category : 'accessing' }
GtLWorkSessionStatus >> rowProblems [
	^ facts ifNil: [ #() ] ifNotNil: [ facts rowProblems ]
]

{ #category : 'initialization' }
GtLWorkSessionStatus >> setFacts: aFacts busy: anOperation capabilities: aCapabilities registry: anOperationRegistry [
	facts := aFacts.
	busyOperation := anOperation.
	capabilities := aCapabilities.
	registry := anOperationRegistry.
	agentState := self deriveAgentState.
	self deriveState
]

{ #category : 'gates' }
GtLWorkSessionStatus >> shortRefusalToContinueTheConversation [
	^ self continueRefusal ifNotNil: [ :aPair | aPair last ]

]

{ #category : 'private' }
GtLWorkSessionStatus >> staleBecause: aProbeFailureOrNil [
	staleReason := aProbeFailureOrNil
			ifNotNil: [ :aFailure | 'not refreshed: the last probe failed: ' , aFailure ]
]

{ #category : 'accessing' }
GtLWorkSessionStatus >> staleReason [
	"Why my facts were not refreshed, or nil."

	^ staleReason
]

{ #category : 'accessing' }
GtLWorkSessionStatus >> state [
	^ state
]

{ #category : 'private' }
GtLWorkSessionStatus >> state: aState reason: aString [
	state := aState.
	reason := aString
]
