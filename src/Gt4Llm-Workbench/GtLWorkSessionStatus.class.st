"
I am the status of a work session: its state, its agent's state and which operations it allows, derived from the monitor's latest probe.

I am made from the latest probe ({{gtClass:GtLWorkSessionProbe}}), the operation that holds the work session, the spec's capabilities and the operation registry ({{gtMethod:GtLWorkSession>>#status}}), so that every view, gate and workbench MCP tool reads the same answer. I hold:
- the state ({{gtClass:GtLWorkSessionState}}) with its reason, and the problem notes of the work session that change no state ({{gtMethod:GtLWorkSessionStatus>>#problemNotes}}, after the reason in my label);
- the agent state: #none, #working, #needsPermission, #waitingForYou, #unknown, #launchFailed or #ended ({{gtMethod:GtLWorkSessionStatus>>#deriveAgentState}});
- the gates: which operation kinds are allowed and why the others are refused ({{gtMethod:GtLWorkSessionStatus>>#allows:}}, my Gates view).

Scripts compare me with the keys the waits take: {{gtMethod:GtLWorkSessionStatus>>#isInState:}}, isInAgentState: and isInState:agentState:, as {{gtMethod:GtLWorkSession>>#waitUntilState:within:}} does. When the last probe failed my probe is older than it looks: {{gtMethod:GtLWorkSessionStatus>>#isStale}} says so and staleReason says why. The badge a user sees at a glance ({{gtClass:GtLStatusBadge}}) is derived from me.
"
Class {
	#name : 'GtLWorkSessionStatus',
	#superclass : 'Object',
	#instVars : [
		'state',
		'reason',
		'agentState',
		'busyOperation',
		'probe',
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
GtLWorkSessionStatus class >> probe: aProbe busy: anOperation capabilities: aCapabilities registry: anOperationRegistry [
	^ self new
		setProbe: aProbe
		busy: anOperation
		capabilities: aCapabilities
		registry: anOperationRegistry
]

{ #category : 'accessing' }
GtLWorkSessionStatus >> agentLabel [
	"The agent's state as a reason of the image's state (label), in the same words as agentStateLabel."

	agentState = #none ifTrue: [ ^ self agentStateLabel ].
	^ 'agent ' , self agentStateLabel
]

{ #category : 'accessing' }
GtLWorkSessionStatus >> agentState [
	^ agentState
]

{ #category : 'accessing' }
GtLWorkSessionStatus >> agentStateLabel [
	"The agent's state in the words of the Details' and Overview's Agent row and of the At a glance card: what the agent does, without the word agent."

	^ {#none -> 'no agent'.
		#working -> 'working'.
		#waitingForYou -> 'waiting for your prompt'.
		#needsPermission -> 'needs your permission'.
		#unknown -> 'state unknown'.
		#ended -> 'ended'.
		#launchFailed -> 'launch failed'} asDictionary at: agentState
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
	"Busy comes first: a work session being created has no probe yet, and its running step is the best now line. An operation read back from another workbench image runs there, or may: the runner's words."

	busyOperation state = #runningElsewhere
		ifTrue: [ ^ busyOperation label , ' still runs in another workbench image ('
				, busyOperation id , ')' ].
	busyOperation state = #livenessUnknown
		ifTrue: [ ^ 'cannot tell whether ' , busyOperation label
				, ' still runs in another workbench image (' , busyOperation id
				, '): the lease holder is not known yet' ].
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

	(self capability: #canContinue)
		ifFalse: [ ^ #('the run mode cannot continue' 'cannot continue') ].
	(self capability: #hasConversation)
		ifFalse: [ ^ #('there is no conversation to continue' 'no conversation') ].
	self isAgentRunAlive ifFalse: [ ^ nil ].
	(self capability: #canSendInput)
		ifFalse: [ ^ #('an agent run is alive' 'stop the agent first') ].
	^ self isAgentWaitingForYou
		ifTrue: [ nil ]
		ifFalse: [ #('the agent is working: Continue when it waits for you, or stop it' 'not while Working') ]
]

{ #category : 'deriving' }
GtLWorkSessionStatus >> deriveAgentState [
	"An alive run: first what the run mode reports of the agent (an ACP session says whether it is prompting), then whether the user interrupted the turn of the latest prompt (Claude Code runs no hook on an interrupt), then the latest hook event. At a start the agent waits for a prompt when the run has none, or when it ended a turn or the conversation since its latest prompt (it went back to an earlier conversation, GtLAgentRun>>#waitsForAPromptAfterStart); after the agent ended its conversation (/clear) it waits until the next one starts."

	| anEvent aLiveness |
	probe ifNil: [ ^ #none ].
	anEvent := probe latestAgentEvent.
	aLiveness := probe agentLiveness.
	probe agentRunAlive
		ifTrue: [ aLiveness isUnknown ifTrue: [ ^ #unknown ].
			aLiveness needsPermission ifTrue: [ ^ #needsPermission ].
			aLiveness isWorking
				ifNotNil: [ :isWorking | ^ isWorking ifTrue: [ #working ] ifFalse: [ #waitingForYou ] ].
			(self capability: #latestPromptInterrupted) ifTrue: [ ^ #waitingForYou ].
			anEvent
				ifNotNil: [ anEvent isPermissionRequest ifTrue: [ ^ #needsPermission ].
					(anEvent isTurnEnd or: [ anEvent isConversationEnd ])
						ifTrue: [ ^ #waitingForYou ] ].
			((anEvent isNil or: [ anEvent isStart ])
				and: [ self capability: #currentRunWaitsAfterStart ])
				ifTrue: [ ^ #waitingForYou ].
			^ #working ].
	(capabilities at: #lastLaunchFailed ifAbsent: [ false ])
		ifTrue: [ ^ #launchFailed ].
	(capabilities at: #hasRuns ifAbsent: [ false ]) ifTrue: [ ^ #ended ].
	^ #none
]

{ #category : 'deriving' }
GtLWorkSessionStatus >> deriveState [
	"The rows with a live image identity come before Incomplete: a live image always offers Stop and Kill. A deleted work session (isDeleted) is Deleted whatever its last probe saw, once no operation holds it."

	busyOperation
		ifNotNil: [ ^ self state: GtLWorkSessionState busy reason: self busyReason ].
	(self capability: #isDeleted)
		ifTrue: [ ^ self state: GtLWorkSessionState deleted reason: GtLWorkSession deletedText ].
	probe
		ifNil: [ ^ self state: GtLWorkSessionState unknown reason: 'not probed yet' ].
	probe problems blocking
		ifNotEmpty: [ :theProblems | ^ self state: GtLWorkSessionState descriptorProblem reason: theProblems first ].
	probe isStartupFailed
		ifTrue: [ ^ self
				state: GtLWorkSessionState startupFailed
				reason: 'the image process is alive, its startup failed' ].
	probe isImageStarting
		ifTrue: [ ^ self
				state: GtLWorkSessionState starting
				reason: 'the image process is alive and has not reported ready' ].
	probe isNotResponding
		ifTrue: [ ^ self
				state: GtLWorkSessionState unresponsive
				reason: probe notRespondingReason ].
	probe isImageRunning
		ifTrue: [ ^ self
				state: (probe startedOutside
						ifTrue: [ GtLWorkSessionState adopted ]
						ifFalse: [ GtLWorkSessionState running ])
				reason: self agentLabel ].
	probe installationComplete
		ifFalse: [ ^ self state: GtLWorkSessionState incomplete reason: self incompleteReason ].
	probe foreignPorts
		ifNotEmpty: [ :thePorts | 
			^ self
				state: GtLWorkSessionState conflict
				reason: 'port ' , thePorts first printString , ' is held by an unverified process' ].
	probe agentRunAlive
		ifTrue: [ ^ self
				state: GtLWorkSessionState imageDownAgentAlive
				reason: (probe crash
						ifNil: [ 'no image process, but the agent run is alive' ]
						ifNotNil: [ :aCrash | aCrash reason , '; the agent run is alive' ]) ].
	self state: GtLWorkSessionState stopped reason: probe stoppedReason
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
			text: [ :each | each gateText asRopedText foreground: GtLTextStyles hintColor ]
]

{ #category : 'views' }
GtLWorkSessionStatus >> gtStatusFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Status';
		priority: 5;
		question: 'Which state is the work session in and why, what does its agent do, is this status older than it looks, and which operation holds the work session?';
		items: [ {'State' -> state label.
				'Reason' -> reason.
				'Agent' -> self agentStateLabel.
				'Stale' -> (self isStale ifTrue: [ staleReason ] ifFalse: [ false ]).
				'Busy with' -> busyOperation.
				'Problem notes' -> self problemNotes.
				'Probe' -> probe} ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 120;
		column: 'Value' text: [ :each | GtLViewText of: each value ];
		send: [ :each | each value ]
]

{ #category : 'accessing' }
GtLWorkSessionStatus >> imageLabel [
	"The image's state in words: the state, and its reason unless the image runs, where the reason is the agent's state (agentLabel), which the Agent row says."

	^ (#(#running #adopted) includes: state key)
		ifTrue: [ state label ]
		ifFalse: [ state label , ' · ' , reason ]
]

{ #category : 'deriving' }
GtLWorkSessionStatus >> incompleteReason [
	"Why the installation is not complete: how this workbench image's latest Create ended (cancelled or interrupted, at its step), else that there is no complete installation."

	^ (capabilities at: #endedCreation ifAbsent: [ nil ])
		ifNil: [ 'no complete installation' ]
]

{ #category : 'gates' }
GtLWorkSessionStatus >> isAgentRunAlive [
	^ probe notNil and: [ probe agentRunAlive ]
]

{ #category : 'accessing' }
GtLWorkSessionStatus >> isAgentWaitingForYou [
	^ agentState = #waitingForYou
]

{ #category : 'testing' }
GtLWorkSessionStatus >> isAgentWorking [
	"Whether the agent is in the middle of a turn: it works, or it waits for a permission in the middle of its work."

	^ #(#working #needsPermission) includes: agentState
]

{ #category : 'testing' }
GtLWorkSessionStatus >> isBusy [
	^ busyOperation notNil
]

{ #category : 'gates' }
GtLWorkSessionStatus >> isImageAlive [
	^ probe notNil and: [ probe imageAlive ]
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
	"Whether the last probe failed, so my probe is an older one: it may not show the end of the last operation yet (staleReason)."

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
			self problemNotes
				do: [ :each | 
					aStream
						nextPutAll: ' · ';
						nextPutAll: each ] ]
]

{ #category : 'gates' }
GtLWorkSessionStatus >> noAgentRunRefusal [
	"Why an agent run may still be alive, in words, or nil when none is: a live run, or one whose liveness is unknown."

	self isAgentRunAlive ifFalse: [ ^ nil ].
	^ agentState = #unknown
		ifTrue: [ 'whether the agent run is alive is not known: wait until the monitor knows, or stop the agent' ]
		ifFalse: [ 'an agent run is alive: stop the agent first' ]
]

{ #category : 'accessing' }
GtLWorkSessionStatus >> noAnswerText [
	"What a turn the agent did not end says: it has no answer, and why; its texts are not an answer. A turn the user interrupted, also by an ACP cancel, says so in its own state's text (GtLSessionChatTurnState class>>#interrupted), which the now text takes (GtLWorkSessionChatRun>>#nowTextIn:)."

	agentState = #unknown ifTrue: [ ^ 'answer unknown' ].
	agentState = #ended ifTrue: [ ^ 'no answer: the agent stopped' ].
	agentState = #launchFailed ifTrue: [ ^ 'no answer: the launch failed' ].
	agentState = #waitingForYou ifTrue: [ ^ 'no answer: the turn did not end' ].
	^ GtLSessionChatTurnState noAnswerText
]

{ #category : 'printing' }
GtLWorkSessionStatus >> printOn: aStream [
	aStream nextPutAll: self label
]

{ #category : 'accessing' }
GtLWorkSessionStatus >> probe [
	^ probe
]

{ #category : 'accessing' }
GtLWorkSessionStatus >> problemNotes [
	"The notes of the work session's problems at the probe: shown on the row, they change no state."

	^ probe ifNil: [ #() ] ifNotNil: [ probe problems notes ]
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

{ #category : 'initialization' }
GtLWorkSessionStatus >> setProbe: aProbe busy: anOperation capabilities: aCapabilities registry: anOperationRegistry [
	probe := aProbe.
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
	"Why my probe was not refreshed, or nil."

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

{ #category : 'accessing' }
GtLWorkSessionStatus >> withoutBusyOperation [
	^ self class
		probe: probe
		busy: nil
		capabilities: capabilities
		registry: registry
]
