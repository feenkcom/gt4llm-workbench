"
I am a fake agent image for the ACP examples: I answer the workbench image as the agent image's ACP session driver would.

In an ACP work session the agent runs over ACP (the Agent Client Protocol) inside the agent image, and the workbench image reaches its {{gtClass:GtLAcpSessionDriver}} through evaluations on the image's control channel. {{gtMethod:GtLFakeAcpImage class>>#installedIn:}} registers my answers with a {{gtClass:GtLFakeWorkbenchProcesses}} ({{gtMethod:GtLFakeAcpImage>>#setProcesses:}}), so the evaluations the workbench sends (start, state, prompt, stop, configuration options, pending requests and their answers, tool calls, opening the tools) come to me, and no adapter or agent image runs. I keep the state of each launch (one run of an agent) by its launch id, as the driver does.

My methods, by group:
- the driver's side: {{gtMethod:GtLFakeAcpImage>>#start:}} makes the launch ready with the conversation id of the agent's session; stateTextFor:, prompt:, stop: and setConfigOption: answer as the driver does;
- how the session goes: failWith:, neverReady, loseSession, restart, beWorking:, endAPromptBecause:, useContext:of:, and beCodexAdapter for the options codex-acp advertises;
- the agent's requests: {{gtMethod:GtLFakeAcpImage>>#askForPermission}} and askQuestion add a pending request; answer:with:kind:of: takes the workbench's answer, answerInTheAcpTab a person's in the agent image;
- the ACP tab a GT window opens: openTools:, closeTabs, failTabsWith:, neverSettleTabs;
- older images: {{gtMethod:GtLFakeAcpImage>>#beOlderDriver}} is a driver without the later methods, beImageWithout: an image that lacks an ACP class;
- what happened: prompts, configChanges and permissionAnswers tell an example what the workbench sent.

Examples get me with {{gtMethod:GtLWorkbenchAcpExamples>>#acpImageOf:}}, one per workbench. Besides GtLWorkbenchAcpExamples, the Codex ACP, continue-conversation, ACP scripter, image tool call, agent kind, MCP delivery, scripter and scripting examples use me through it. When the driver's evaluations change, the texts I match in setProcesses: must change with them.
"
Class {
	#name : 'GtLFakeAcpImage',
	#superclass : 'Object',
	#instVars : [
		'processes',
		'conversationId',
		'message',
		'behavior',
		'launches',
		'working',
		'prompts',
		'configOptions',
		'configChanges',
		'contextUsage',
		'isOlderDriver',
		'permissionAnswers',
		'tabOutcome',
		'pendingRequests',
		'requestCount',
		'tabRequests',
		'closedTabs',
		'requestLaunches',
		'lastLaunchId',
		'completedPrompts',
		'stopReason'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'accessing' }
GtLFakeAcpImage class >> classCheckText [
	"What the workbench image's check of the agent image's ACP classes contains (GtLAcpLaunchMode>>#checkImageCanDriveAcpIn:)."

	^ 'Smalltalk includesKey: each'
]

{ #category : 'instance creation' }
GtLFakeAcpImage class >> installedIn: aFakeProcessService [
	^ self new
		setProcesses: aFakeProcessService;
		yourself
]

{ #category : 'driver' }
GtLFakeAcpImage >> answer: aRequestId with: anAnswer kind: aKind of: aLaunchId [
	"As the driver: only a live session answers, only a request of the run that asked, and a permission only with an option the request offers."

	| aRequest |
	(#('starting' 'ready') includes: ((self launchAt: aLaunchId) at: 'state'))
		ifFalse: [ ^ 'the agent image has no ACP session for run ' , aLaunchId ].
	aRequest := (self pendingRequestsOf: aLaunchId)
			detect: [ :each | (each at: 'requestId') = aRequestId and: [ (each at: 'kind') = aKind ] ]
			ifNone: [ ^ 'not pending' ].
	(aKind = 'permission'
		and: [ ((aRequest at: 'options') anySatisfy: [ :each | (each at: 'id') = anAnswer ])
				not ])
		ifTrue: [ ^ 'the permission request has no option ' , anAnswer printString ].
	self pendingRequests remove: aRequest.
	self permissionAnswers add: aRequestId -> anAnswer.
	^ 'answered'
]

{ #category : 'accessing' }
GtLFakeAcpImage >> answerInTheAcpTab [
	"As a person who answers the oldest request in the ACP tab of the agent image."

	self pendingRequests removeFirst
]

{ #category : 'driver' }
GtLFakeAcpImage >> answerOfAnOlderDriverTo: aSource [
	"An older driver does not respond to the selector the source guards: the image answers the guard's ifFalse: text."

	^ (RBParser parseExpression: aSource) arguments second body statements first
		value
]

{ #category : 'driver' }
GtLFakeAcpImage >> answerPermission: aSource [
	| theArguments |
	isOlderDriver ifTrue: [ ^ self answerOfAnOlderDriverTo: aSource ].
	theArguments := self argumentsOf: #answerPermission:with:of: in: aSource.
	^ self
		answer: theArguments first
		with: theArguments second
		kind: 'permission'
		of: theArguments third
]

{ #category : 'driver' }
GtLFakeAcpImage >> answerQuestion: aSource [
	| theArguments |
	isOlderDriver ifTrue: [ ^ self answerOfAnOlderDriverTo: aSource ].
	theArguments := self argumentsOf: #answerQuestion:with:of: in: aSource.
	^ self
		answer: theArguments first
		with: (STON fromString: theArguments second)
		kind: 'question'
		of: theArguments third
]

{ #category : 'driver' }
GtLFakeAcpImage >> argumentOf: aSource [
	"The workbench image sends the driver one literal argument."

	^ (RBParser parseExpression: aSource) arguments first value
]

{ #category : 'driver' }
GtLFakeAcpImage >> argumentsOf: aSelector in: aSource [
	"The literal arguments the workbench image sends the driver's aSelector, inside the respondsTo: guard of a newer API."

	^ ((RBParser parseExpression: aSource) allChildren
		detect: [ :each | each isMessage and: [ each selector = aSelector ] ])
		arguments collect: [ :each | each value ]
]

{ #category : 'accessing' }
GtLFakeAcpImage >> ask: aRequest [
	"The run started last asks (ask:in: names another)."

	^ self ask: aRequest in: lastLaunchId
]

{ #category : 'accessing' }
GtLFakeAcpImage >> ask: aRequest in: aLaunchId [
	requestCount := (requestCount ifNil: [ 0 ]) + 1.
	aRequest
		at: 'requestId'
		put: (aRequest at: 'kind') , '-' , requestCount printString.
	self pendingRequests add: aRequest.
	self requestLaunches at: (aRequest at: 'requestId') put: aLaunchId.
	^ aRequest at: 'requestId'
]

{ #category : 'accessing' }
GtLFakeAcpImage >> askForPermission [
	"One request with two options, as GtLACPExamples>>pendingPermission; each request has a new id."

	^ self askForPermissionOf: nil
]

{ #category : 'accessing' }
GtLFakeAcpImage >> askForPermissionOf: anAgentNameOrNil [
	^ self ask: (self permissionRequestOf: anAgentNameOrNil)
]

{ #category : 'accessing' }
GtLFakeAcpImage >> askQuestion [
	"An AskUserQuestion form as the driver lists it: one choice and a text of one's own."

	^ self
		ask: (Dictionary new
				at: 'kind' put: 'question';
				at: 'agent' put: nil;
				at: 'message' put: 'How should we build the interface?';
				at: 'supported' put: true;
				at: 'fields'
					put: {Dictionary new
								at: 'key' put: 'question_0';
								at: 'title' put: 'Layout';
								at: 'description' put: 'Choose the main layout.';
								at: 'type' put: 'string';
								at: 'options'
									put: {Dictionary new
												at: 'value' put: 'List';
												at: 'title' put: 'List';
												yourself.
											Dictionary new
												at: 'value' put: 'Cards';
												at: 'title' put: 'Cards';
												yourself};
								yourself.
							Dictionary new
								at: 'key' put: 'question_0_custom';
								at: 'title' put: 'Other';
								at: 'description' put: 'Your own answer or a note (optional).';
								at: 'type' put: 'string';
								at: 'options' put: #();
								yourself};
				yourself)
]

{ #category : 'accessing' }
GtLFakeAcpImage >> beCodexAdapter [
	"The options codex-acp advertises: the model, the reasoning effort and the mode, which stands for the approvals with the sandbox."

	configOptions := {self
				selectOption: 'model'
				name: 'Model'
				value: 'gpt-5.5'
				choices: #('gpt-5.5' 'gpt-5.4-mini').
			self
				selectOption: 'reasoning_effort'
				name: 'Reasoning effort'
				value: 'high'
				choices: #('low' 'medium' 'high' 'xhigh').
			self
				selectOption: 'mode'
				name: 'Mode'
				value: 'workspace-write'
				choices: #('read-only' 'workspace-write' 'agent' 'agent-full-access')}
]

{ #category : 'accessing' }
GtLFakeAcpImage >> beImageWithout: aClassName [
	"An image of an older GT, or one without Gt4Llm-ACP: it has no class named aClassName."

	processes
		answer: [ :aSource | (aSource includesSubstring: aClassName) not printString ]
		toEvaluationsIncluding: self class classCheckText
]

{ #category : 'accessing' }
GtLFakeAcpImage >> beOlderDriver [
	"An older agent-image package: its driver has neither configOptionsOf: nor setConfigOption:value:of:, nor the later openToolsInMarkedWorld, permissionsOf: and answerPermission:with:of:."

	isOlderDriver := true
]

{ #category : 'accessing' }
GtLFakeAcpImage >> beWorking: aBoolean [
	"As the real driver reports a ready session: prompting or waiting for a prompt."

	working := aBoolean

]

{ #category : 'accessing' }
GtLFakeAcpImage >> closeTabs [
	"As a person who closes the ACP tab and keeps the world."

	launches
		keysAndValuesDo: [ :aLaunchId :aLaunch | 
			(aLaunch at: 'tab' ifAbsent: [ '' ]) = 'opened'
				ifTrue: [ self closedTabs add: aLaunchId ] ]
]

{ #category : 'accessing' }
GtLFakeAcpImage >> closedTabs [
	"Launches whose ACP tab the person closed: the driver still says opened, but asks again."

	^ closedTabs ifNil: [ closedTabs := Set new ]
]

{ #category : 'accessing' }
GtLFakeAcpImage >> configChanges [
	"The changes the workbench image sent, as id -> value."

	^ configChanges
]

{ #category : 'accessing' }
GtLFakeAcpImage >> configOptions [
	^ configOptions
		ifNil: [ configOptions := {self
						selectOption: 'model'
						name: 'Model'
						value: 'default'
						choices: #('default' 'opus' 'sonnet' 'opus[1m]').
					self
						selectOption: 'effort'
						name: 'Effort'
						value: 'medium'
						choices: #('low' 'medium' 'high' 'xhigh' 'max').
					self
						selectOption: 'ultracode'
						name: 'Ultracode'
						value: 'off'
						choices: #('on' 'off').
					self
						selectOption: 'mode'
						name: 'Mode'
						value: 'auto'
						choices: #('default' 'acceptEdits' 'auto' 'plan')} ]
]

{ #category : 'driver' }
GtLFakeAcpImage >> configOptionsTextFor: aSource [
	isOlderDriver
		ifTrue: [ self
				error: 'Instance of GtLAcpSessionDriver did not understand #configOptionsOf:' ].
	((self launchAt: (self argumentOf: aSource)) at: 'state') = 'ready'
		ifFalse: [ ^ STON toString: #() ].
	^ STON toString: self configOptions
]

{ #category : 'accessing' }
GtLFakeAcpImage >> conversationId [
	^ conversationId
]

{ #category : 'accessing' }
GtLFakeAcpImage >> countEndedPrompts [
	"As an agent image whose driver counts the prompts that ended (endAPromptBecause:); an older one does not."

	completedPrompts := 0
]

{ #category : 'accessing' }
GtLFakeAcpImage >> endAPromptBecause: aStopReason [
	"As the real driver reports a prompt that ended: the agent ended its turn (end_turn) or the user cancelled it in the ACP tab (cancelled). The session then waits for a prompt."

	completedPrompts := (completedPrompts ifNil: [ 0 ]) + 1.
	stopReason := aStopReason.
	working := false
]

{ #category : 'accessing' }
GtLFakeAcpImage >> endTheRunWhileTheTabOpens [
	tabOutcome := #endsTheRun
]

{ #category : 'accessing' }
GtLFakeAcpImage >> failTabsWith: aMessage [
	tabOutcome := 'failed: ' , aMessage
]

{ #category : 'accessing' }
GtLFakeAcpImage >> failWith: aMessage [
	behavior := #failed.
	message := aMessage
]

{ #category : 'driver' }
GtLFakeAcpImage >> launchAt: aLaunchId [
	^ launches
		at: aLaunchId
		ifAbsent: [ Dictionary new
				at: 'state' put: 'unknown';
				yourself ]
]

{ #category : 'accessing' }
GtLFakeAcpImage >> loseSession [
	launches do: [ :each | each at: 'state' put: 'ended' ]
]

{ #category : 'accessing' }
GtLFakeAcpImage >> neverReady [
	behavior := #neverReady
]

{ #category : 'accessing' }
GtLFakeAcpImage >> neverSettleTabs [
	"As a driver that never hears from the world: the tab stays requested."

	tabOutcome := 'requested'
]

{ #category : 'accessing' }
GtLFakeAcpImage >> openTabs [
	"Tabs open again after failTabsWith: or neverSettleTabs."

	tabOutcome := nil
]

{ #category : 'driver' }
GtLFakeAcpImage >> openTools: aSource [
	"As the driver after a GT window opened: every ready launch whose tab is not shown asks for one; it is requested at once and opens (or fails as told) later."

	| theLaunchIds |
	isOlderDriver ifTrue: [ ^ self answerOfAnOlderDriverTo: aSource ].
	theLaunchIds := (launches keys
			select: [ :each | 
				((launches at: each) at: 'state') = 'ready'
					and: [ ((launches at: each) at: 'tab' ifAbsent: [ '' ]) ~= 'opened'
							or: [ self closedTabs includes: each ] ] ]) asSortedCollection asArray.
	theLaunchIds
		do: [ :each | 
			(launches at: each) at: 'tab' put: 'requested'.
			self closedTabs remove: each ifAbsent: [ nil ].
			self tabRequests add: each ].
	^ STON toString: theLaunchIds
]

{ #category : 'accessing' }
GtLFakeAcpImage >> pendingRequests [
	"What the agent waits for, as the driver lists it: permission requests and questions."

	^ pendingRequests ifNil: [ pendingRequests := OrderedCollection new ]
]

{ #category : 'driver' }
GtLFakeAcpImage >> pendingRequestsOf: aLaunchId [
	^ self pendingRequests
		select: [ :each | (self requestLaunches at: (each at: 'requestId') ifAbsent: [ nil ]) = aLaunchId ]
]

{ #category : 'driver' }
GtLFakeAcpImage >> pendingRequestsTextFor: aSource [
	isOlderDriver ifTrue: [ ^ self answerOfAnOlderDriverTo: aSource ].
	^ STON
		toString: (self
				pendingRequestsOf: (self argumentsOf: #pendingRequestsOf: in: aSource) first)
				asArray
]

{ #category : 'accessing' }
GtLFakeAcpImage >> permissionAnswers [
	"The answers the workbench image gave, as request id -> option id or the question's reply."

	^ permissionAnswers ifNil: [ permissionAnswers := OrderedCollection new ]
]

{ #category : 'accessing' }
GtLFakeAcpImage >> permissionRequestOf: anAgentNameOrNil [
	"One request with two options, as GtLACPExamples>>pendingPermission."

	^ Dictionary new
		at: 'kind' put: 'permission';
		at: 'agent' put: anAgentNameOrNil;
		at: 'title' put: 'Read directory';
		at: 'options'
			put: {Dictionary new
						at: 'id' put: 'allow';
						at: 'name' put: 'Allow once';
						at: 'kind' put: 'allow_once';
						yourself.
					Dictionary new
						at: 'id' put: 'deny';
						at: 'name' put: 'Reject once';
						at: 'kind' put: 'reject_once';
						yourself};
		yourself
]

{ #category : 'driver' }
GtLFakeAcpImage >> prompt: aSource [
	"As the driver's live session takes a prompt: a ready launch takes it, any other has no session."

	| aLaunchId |
	aLaunchId := ((RBParser parseExpression: aSource) allChildren
			detect: [ :each | each isMessage and: [ each selector = #sessionAt: ] ]) arguments first value.
	((self launchAt: aLaunchId) at: 'state') = 'ready'
		ifFalse: [ ^ 'the agent image has no ACP session for run ' , aLaunchId ].
	prompts add: aSource.
	^ 'sent'

]

{ #category : 'accessing' }
GtLFakeAcpImage >> prompts [
	"The sources of the prompts the workbench image gave a live session."

	^ prompts

]

{ #category : 'accessing' }
GtLFakeAcpImage >> requestLaunches [
	"Request id -> the launch whose session asked."

	^ requestLaunches ifNil: [ requestLaunches := Dictionary new ]
]

{ #category : 'accessing' }
GtLFakeAcpImage >> restart [
	"A restarted agent image knows none of the launches of the VM before it."

	launches removeAll
]

{ #category : 'private' }
GtLFakeAcpImage >> selectOption: anId name: aName value: aValue choices: theValues [
	^ Dictionary new
		at: 'id' put: anId;
		at: 'name' put: aName;
		at: 'type' put: 'select';
		at: 'currentValue' put: aValue;
		at: 'options'
			put: (theValues
					collect: [ :each | 
						Dictionary new
							at: 'value' put: each;
							at: 'name' put: each;
							yourself ]);
		yourself
]

{ #category : 'driver' }
GtLFakeAcpImage >> setConfigOption: aSource [
	"As the driver applies a change of the header to the live session: the option takes the value."

	| theArguments anOption |
	isOlderDriver
		ifTrue: [ self
				error: 'GtLAcpSessionDriver does not understand #setConfigOption:value:of:' ].
	theArguments := (RBParser parseExpression: aSource) arguments
			collect: [ :each | each value ].
	anOption := self configOptions
			detect: [ :each | (each at: 'id') = theArguments first ]
			ifNone: [ ^ 'the adapter does not offer ' , theArguments first ].
	anOption at: 'currentValue' put: theArguments second.
	configChanges add: theArguments first -> theArguments second.
	^ 'ok'
]

{ #category : 'initialization' }
GtLFakeAcpImage >> setProcesses: aFakeProcessService [
	processes := aFakeProcessService.
	behavior := #ready.
	conversationId := 'acp-remote-session-1'.
	launches := Dictionary new.
	prompts := OrderedCollection new.
	configChanges := OrderedCollection new.
	isOlderDriver := false.
	processes
		answer: [ :aSource | 'true' ]
		toEvaluationsIncluding: self class classCheckText.
	processes
		answer: [ :aSource | isOlderDriver not printString ]
		toEvaluationsIncluding: 'canUnderstand: #defaultClientClassName'.
	processes
		answer: [ :aSource | self start: (STON fromString: (self argumentOf: aSource)) ]
		toEvaluationsIncluding: 'startFromSton:'.
	processes
		answer: [ :aSource | self stateTextFor: aSource ]
		toEvaluationsIncluding: 'stateOf:'.
	processes
		answer: [ :aSource | 
			#('starting' 'ready')
				includes: ((self launchAt: (self argumentOf: aSource)) at: 'state') ]
		toEvaluationsIncluding: 'isRunning:'.
	processes
		answer: [ :aSource | self stop: (self argumentOf: aSource) ]
		toEvaluationsIncluding: 'current stop:'.
	processes
		answer: [ :aSource | self prompt: aSource ]
		toEvaluationsIncluding: 'current sessionAt:'.
	processes
		answer: [ :aSource | self configOptionsTextFor: aSource ]
		toEvaluationsIncluding: 'current configOptionsOf:'.
	processes
		answer: [ :aSource | self setConfigOption: aSource ]
		toEvaluationsIncluding: 'current setConfigOption:'.
	processes
		answer: [ :aSource | self toolCallFor: aSource ]
		toEvaluationsIncluding: 'current toolCallWithId:'.
	processes
		answer: [ :aSource | self openTools: aSource ]
		toEvaluationsIncluding: 'openToolsInMarkedWorldWithin:'.
	processes
		answer: [ :aSource | self pendingRequestsTextFor: aSource ]
		toEvaluationsIncluding: 'pendingRequestsOf:'.
	processes
		answer: [ :aSource | self answerPermission: aSource ]
		toEvaluationsIncluding: 'answerPermission:with:of:'.
	processes
		answer: [ :aSource | self answerQuestion: aSource ]
		toEvaluationsIncluding: 'answerQuestion:with:of:'
]

{ #category : 'driver' }
GtLFakeAcpImage >> settleTabOf: aLaunchId [
	(self tabRequests includes: aLaunchId) ifFalse: [ ^ self ].
	self tabRequests remove: aLaunchId.
	tabOutcome = #endsTheRun
		ifTrue: [ ^ (self launchAt: aLaunchId) at: 'state' put: 'ended' ].
	(self launchAt: aLaunchId) at: 'tab' put: self tabOutcome
]

{ #category : 'driver' }
GtLFakeAcpImage >> start: aRequest [
	"As the driver: a continue closes the live session of its conversation (one adapter per run); a start told not to wait for a world defers its tab."

	| aResume aLaunch |
	aResume := aRequest at: 'resume' ifAbsent: [ nil ].
	aResume
		ifNotNil: [ launches
				do: [ :each | 
					((each at: 'conversationId' ifAbsent: [ nil ]) = aResume
						and: [ (each at: 'state') = 'ready' ])
						ifTrue: [ each at: 'state' put: 'ended' ] ] ].
	aLaunch := Dictionary new.
	behavior = #ready
		ifTrue: [ aLaunch
				at: 'state' put: 'ready';
				at: 'conversationId' put: (aResume ifNil: [ conversationId ]);
				at: 'tab'
					put: ((aRequest at: 'worldTimeoutSeconds' ifAbsent: [ nil ]) = 0
							ifTrue: [ 'deferred: opens with the next world' ]
							ifFalse: [ 'requested' ]) ].
	behavior = #neverReady ifTrue: [ aLaunch at: 'state' put: 'starting' ].
	behavior = #failed
		ifTrue: [ aLaunch
				at: 'state' put: 'failed';
				at: 'message' put: message ].
	launches at: (aRequest at: 'launchId') put: aLaunch.
	lastLaunchId := aRequest at: 'launchId'.
	^ 'starting'
]

{ #category : 'driver' }
GtLFakeAcpImage >> stateTextFor: aSource [
	"A tab asked for answers requested to this poll and settles for the next, as the driver's forked open does."

	| aLaunchId aState |
	aLaunchId := self argumentOf: aSource.
	aState := (self launchAt: aLaunchId) copy.
	aState at: 'needsPermission' put: (self pendingRequestsOf: aLaunchId) notEmpty.
	working ifNotNil: [ aState at: 'working' put: working ].
	completedPrompts
		ifNotNil: [ aState at: 'completedPrompts' put: completedPrompts.
			stopReason ifNotNil: [ aState at: 'stopReason' put: stopReason ] ].
	contextUsage
		ifNotNil: [ aState
				at: 'contextUsed' put: contextUsage key;
				at: 'contextSize' put: contextUsage value ].
	self settleTabOf: aLaunchId.
	^ STON toString: aState
]

{ #category : 'driver' }
GtLFakeAcpImage >> stop: aLaunchId [
	| aLaunch |
	aLaunch := self launchAt: aLaunchId.
	(#('starting' 'ready') includes: (aLaunch at: 'state'))
		ifFalse: [ ^ 'notRunning' ].
	aLaunch at: 'state' put: 'ended'.
	^ 'stopped'
]

{ #category : 'accessing' }
GtLFakeAcpImage >> tabOutcome [
	^ (tabOutcome isNil or: [ tabOutcome = #endsTheRun ])
		ifTrue: [ 'opened' ]
		ifFalse: [ tabOutcome ]
]

{ #category : 'accessing' }
GtLFakeAcpImage >> tabRequests [
	^ tabRequests ifNil: [ tabRequests := Set new ]
]

{ #category : 'driver' }
GtLFakeAcpImage >> toolCallFor: aSource [
	"A local stand-in for the remote ACP tool call."

	| theArguments |
	isOlderDriver
		ifTrue: [ self error: 'GtLAcpSessionDriver does not understand #toolCallWithId:of:' ].
	theArguments := (RBParser parseExpression: aSource) arguments
			collect: [ :each | each value ].
	^ GtLACPToolCall new
		data: (Dictionary new
				at: 'toolCallId' put: theArguments first;
				at: 'title' put: 'smalltalkCodeEvaluation';
				at: 'launchId' put: theArguments second;
				yourself)
]

{ #category : 'accessing' }
GtLFakeAcpImage >> useContext: aUsedCount of: aWindowCount [
	"As the adapter reports a usage update of the session."

	contextUsage := aUsedCount -> aWindowCount
]
