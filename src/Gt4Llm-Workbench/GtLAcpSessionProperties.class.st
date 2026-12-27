"
I am the properties of the live ACP session of a run that has not ended: the values the ACP adapter reports now.

I read them from the agent image's {{gtClass:GtLAcpSessionDriver}} through the control channel, in the background ({{gtMethod:GtLAcpSessionProperties>>#refreshThen:}}); building me asks the image nothing, and until the first reading answers I show the settings the run started with. A reading that fails, or finds no session yet because it is still starting, is asked again a few seconds later. An agent image whose driver is too old to report its options gives {{gtClass:GtLNextRunProperties}} instead, with a note that says so.

A change ({{gtMethod:GtLAcpSessionProperties>>#setConfigOption:value:}}) shows at once and goes to the running session; when it is one of the agent kind's settings it is also kept in the work session's settings, so the next conversation starts with it. A change the work session refuses now (an operation runs, the workbench is read-only) is not sent, so the live session and the settings keep agreeing.
"
Class {
	#name : 'GtLAcpSessionProperties',
	#superclass : 'GtLAgentSessionProperties',
	#instVars : [
		'liveOptions',
		'refresh',
		'readAt',
		'readFailure'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'private' }
GtLAcpSessionProperties >> applied: anId value: aValue after: anEvaluation [
	| anAnswer |
	anAnswer := anEvaluation result isSuccess
			ifTrue: [ anEvaluation result value ]
			ifFalse: [ anEvaluation result errorText ].
	anAnswer = 'ok'
		ifTrue: [ (self specSettings liveOptionIds includes: anId)
				ifTrue: [ failureText := workSession
							changeAgentSettings: (self specSettings copyWithOption: anId value: aValue) ] ]
		ifFalse: [ failureText := anAnswer asString ].
	self
		refreshThen: [ :theProperties | workSession announceAspect: #agentSessionProperties ]
]

{ #category : 'accessing' }
GtLAcpSessionProperties >> changesOf: aKey [
	(#(#model #effort #reasoningEffort #mode #ultracode) includes: aKey)
		ifTrue: [ ^ 'live, and kept for the next conversation' ].
	aKey = #language ifTrue: [ ^ 'next conversation (a system prompt)' ].
	aKey = #context ifTrue: [ ^ 'through the model ([1m])' ].
	aKey = #mcpServers ifTrue: [ ^ 'next conversation' ].
	^ 'never: the transcripts live in ' , self agentKind transcriptsPlaceText
]

{ #category : 'private' }
GtLAcpSessionProperties >> choicesIn: theOptions [
	"An adapter may group its choices."

	^ theOptions
		flatCollect: [ :each | 
			(each includesKey: 'options')
				ifTrue: [ self choicesIn: (each at: 'options') ]
				ifFalse: [ {each} ] ]
]

{ #category : 'private' }
GtLAcpSessionProperties >> claudeLivePairsFrom: aSettings [
	"The language is not an option of the adapter: it is the run's system prompt."

	^ {self
			livePair: #model
			label: 'Model'
			option: 'model'.
		self
			livePair: #effort
			label: 'Effort'
			option: 'effort'.
		self
			livePair: #mode
			label: 'Permission mode'
			option: 'mode'.
		(GtLAgentSessionProperty
			key: #language
			label: 'Language'
			value: aSettings language
			nextValue: self specSettings language)
			changes: (self changesOf: #language);
			object: aSettings;
			yourself.
		self setupProperty}
]

{ #category : 'private' }
GtLAcpSessionProperties >> claudeReadOnlyRowsFrom: aSettings [
	"Language and context size: neither is an option of the adapter."

	| aRow |
	aRow := [ :aKey :aLabel :aValue | 
		(GtLAgentSessionProperty
			key: aKey
			label: aLabel
			value: aValue
			nextValue: nil)
			changes: (self changesOf: aKey);
			object: aSettings;
			yourself ].
	^ {aRow
			value: #language
			value: 'Language'
			value: aSettings language.
		aRow
			value: #context
			value: 'Context size'
			value: aSettings contextSizeLabel}
]

{ #category : 'private' }
GtLAcpSessionProperties >> codexLivePairs [
	"The options of codex-acp; the approvals and the sandbox are its mode."

	^ {self
			livePair: #model
			label: 'Model'
			option: 'model'.
		self
			livePair: #reasoningEffort
			label: 'Reasoning effort'
			option: 'reasoning_effort'.
		self
			livePair: #mode
			label: 'Mode'
			option: 'mode'.
		self setupProperty}
]

{ #category : 'accessing' }
GtLAcpSessionProperties >> configOptions [
	"The adapter's options once read; until then the settings the run started with."

	^ liveOptions
		ifNil: [ self configOptionsFrom: (self runSettings ifNil: [ self specSettings ]) ]
]

{ #category : 'accessing' }
GtLAcpSessionProperties >> hasLiveOptions [
	^ liveOptions notNil
]

{ #category : 'accessing' }
GtLAcpSessionProperties >> isLive [
	^ true
]

{ #category : 'private' }
GtLAcpSessionProperties >> isOlderDriverFailure: aResult [
	"An older agent-image package: the image answers that its driver does not understand the selector, whatever the wording of its GT version."

	^ aResult errorText asString includesSubstring: '#configOptionsOf:'
]

{ #category : 'accessing' }
GtLAcpSessionProperties >> lastRefresh [
	"The last reading of the live options, an image evaluation; nil before the first."

	^ refresh
]

{ #category : 'accessing' }
GtLAcpSessionProperties >> launchId [
	"Empty once the run is gone: the agent image then answers that it has no session for it."

	^ workSession currentRun ifNil: [ '' ] ifNotNil: [ :aRun | aRun launchId ]
]

{ #category : 'private' }
GtLAcpSessionProperties >> liveOptionWithId: anId [
	^ (liveOptions ifNil: [ #() ])
		detect: [ :each | (each at: 'id' ifAbsent: [ nil ]) = anId ]
		ifNone: [ nil ]
]

{ #category : 'private' }
GtLAcpSessionProperties >> livePair: aKey label: aLabel option: anId [
	^ (GtLAgentSessionProperty
		key: aKey
		label: aLabel
		value: (self liveValueTextOf: anId)
		nextValue: nil)
		changes: (self changesOf: aKey);
		object: (self liveOptionWithId: anId);
		yourself
]

{ #category : 'private' }
GtLAcpSessionProperties >> liveValueTextOf: anId [
	| anOption aValue |
	anOption := (self liveOptionWithId: anId) ifNil: [ ^ 'not offered' ].
	aValue := anOption at: 'currentValue' ifAbsent: [ ^ 'not available' ].
	^ (self choicesIn: (anOption at: 'options' ifAbsent: [ #() ]))
		detect: [ :each | (each at: 'value' ifAbsent: [ nil ]) = aValue ]
		ifFound: [ :each | (each at: 'name' ifAbsent: [ aValue ]) asString ]
		ifNone: [ aValue asString ]
]

{ #category : 'testing' }
GtLAcpSessionProperties >> needsReading [
	"Not read yet and no reading on the way: before the first reading, or a while after one that had nothing to report (the session was starting) or failed."

	^ liveOptions isNil
		and: [ (refresh isNil or: [ refresh isPending not ])
				and: [ readAt isNil
						or: [ workSession environment now - readAt >= self readAgainDelay ] ] ]
]

{ #category : 'accessing' }
GtLAcpSessionProperties >> note [
	readFailure
		ifNotNil: [ ^ 'live ACP session: could not read its settings (' , readFailure
				, '); asks again shortly' ].
	^ liveOptions
		ifNil: [ 'live ACP session: reading its settings from the agent image…' ]
		ifNotNil: [ 'live ACP session: a change goes to the running session and is kept for the next conversation' ]
]

{ #category : 'private' }
GtLAcpSessionProperties >> propertiesAfter: anEvaluation [
	"An empty answer means the agent image has no session for the launch yet: the options stay unread, so the settings the run started with show and a later update of the header reads again. So does a failed reading, unless the driver is too old to report its options."

	readAt := workSession environment now.
	anEvaluation result isSuccess
		ifFalse: [ (self isOlderDriverFailure: anEvaluation result)
				ifTrue: [ ^ (GtLNextRunProperties workSession: workSession)
						extraNote: 'this agent image cannot report its live settings ('
								, anEvaluation result errorText asString , ')';
						yourself ].
			readFailure := anEvaluation result errorText asString.
			^ self ].
	readFailure := nil.
	liveOptions := (STON fromString: anEvaluation result value) ifEmpty: [ nil ].
	^ self
]

{ #category : 'accessing' }
GtLAcpSessionProperties >> readAgainDelay [
	^ 5 seconds
]

{ #category : 'accessing' }
GtLAcpSessionProperties >> readOnlyRows [
	"The setup and the MCP servers, with the rows of the agent kind's settings between them."

	| theRunSettings |
	theRunSettings := self runSettings ifNil: [ self specSettings ].
	^ {self setupRow} , (theRunSettings acpReadOnlyRowsIn: self)
		, {self mcpServersProperty}
]

{ #category : 'refreshing' }
GtLAcpSessionProperties >> refreshThen: aBlock [
	"Through the workbench's scheduler, never in the caller's process. An agent image whose driver cannot report its options (an older agent-image package) answers a failure: aBlock then gets the next-run properties, which say so."

	refresh := GtLImageEvaluation
			workSession: workSession
			source: 'GtLAcpSessionDriver current configOptionsOf: '
					, self launchId printString
			whenDone: [ :anEvaluation | aBlock value: (self propertiesAfter: anEvaluation) ].
	refresh start
]

{ #category : 'changing' }
GtLAcpSessionProperties >> setConfigOption: anId value: aValue [
	"Optimistic: the value shows at once, the agent image applies it in the background, then the options are read again. A change that maps to a Claude setting is kept for the next conversation (fast mode and agent stay live only). A change the work session refuses is not sent: the live session and the settings keep agreeing."

	workSession agentSettingsRefusal
		ifNotNil: [ :aReason | 
			failureText := aReason.
			^ workSession announceAspect: #agentSessionProperties ].
	(self liveOptionWithId: anId)
		ifNotNil: [ :anOption | anOption at: 'currentValue' put: aValue ].
	failureText := nil.
	(GtLImageEvaluation
		workSession: workSession
		source: 'GtLAcpSessionDriver current setConfigOption: ' , anId printString
				, ' value: ' , aValue printString , ' of: ' , self launchId printString
		whenDone: [ :anEvaluation | 
			self
				applied: anId
				value: aValue
				after: anEvaluation ]) start
]

{ #category : 'accessing' }
GtLAcpSessionProperties >> summaryPairs [
	"The adapter's values once read; until then those the run started with."

	| theRunSettings |
	theRunSettings := self runSettings ifNil: [ self specSettings ].
	liveOptions ifNil: [ ^ self summaryPairsFrom: theRunSettings next: nil ].
	^ theRunSettings livePairsIn: self
]
