"
I am the driver of the ACP sessions of an agent image: with me an agent (Claude Code or Codex) works in a GT tab of the agent image, the ACP tab, instead of a Terminal window.

The workbench image drives {{gtMethod:GtLAcpSessionDriver class>>#current}} through the control channel with literals only, by sources my class side builds (such as {{gtMethod:GtLAcpSessionDriver class>>#startFromStonSource:}}): one ACP session per agent run, keyed by the run's launch id.
- {{gtMethod:GtLAcpSessionDriver>>#startFromSton:}} starts a run from its request ({{gtMethod:GtLAcpSessionDriver class>>#requestFormat}}) with the client it names: a new session, or the Continue of a stored conversation, resumed or loaded by its id ({{gtMethod:GtLAcpSessionDriver>>#storedSessionWithId:in:}}); then the request's options and its first prompt. A later prompt is sent to the run's ACP session itself ({{gtMethod:GtLAcpSessionDriver class>>#promptSource:of:}}).
- {{gtMethod:GtLAcpSessionDriver>>#stateOf:}} answers a run's state as STON (starting, ready, stopping, failed or ended; the conversation id, whether it works or waits for a permission, its ended prompts, its tab, a message). {{gtMethod:GtLAcpSessionDriver>>#stop:}} closes it; a run stopped while it starts is closed by its start as soon as it can, and is ended then.
- The workbench image lists and answers what a run waits for ({{gtMethod:GtLAcpSessionDriver>>#pendingRequestsOf:}}, {{gtMethod:GtLAcpSessionDriver>>#answerPermission:with:of:}}, {{gtMethod:GtLAcpSessionDriver>>#answerQuestion:with:of:}}) and changes its live options ({{gtMethod:GtLAcpSessionDriver>>#setConfigOption:value:of:}}), as the ACP tab does.

Rules:
- A start and the opening of tabs in a GT window opened later each run in a process of their own, so a failure becomes the state of the run or of its tab, never an error in the channel. A request of a newer format fails at once.
- The adapter process starts without this image's agent harness variables, which the request names by name and by prefix ({{gtMethod:GtLAcpSessionDriver>>#variablesToRemoveFor:}}).
- The language of Claude Code is its language setting in the client's SDK options, as a Terminal passes it in --settings, because a conversation keeps the system prompt of its first request; a client without SDK options gets it as an appended system prompt, with a note ({{gtMethod:GtLAcpSessionDriver>>#clientFor:}}). The memory's settings go into the settings of the same options; an adapter or an image that cannot pass them fails the start with each cause and its remedy ({{gtMethod:GtLAcpSessionDriver>>#checkTheAdapterOf:takesTheOptionsOf:}}).
- The tabs of my runs are {{gtClass:GtLAcpTabs}}'s ({{gtMethod:GtLAcpSessionDriver>>#tabs}}).
- My processes and the channel's evaluations share my dictionaries without a lock: they only add or remove whole entries.
"
Class {
	#name : 'GtLAcpSessionDriver',
	#superclass : 'Object',
	#instVars : [
		'sessions',
		'failures',
		'starting',
		'registry',
		'transportFactory',
		'clients',
		'abandoned',
		'inheritedEnvironment',
		'tabs',
		'notes'
	],
	#classInstVars : [
		'current'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Agent',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Agent'
}

{ #category : 'remote' }
GtLAcpSessionDriver class >> answerPermissionSource: aRequestId with: anOptionId of: aLaunchId [
	^ self
		currentSends: #answerPermission:with:of:
		with: {aRequestId.
				anOptionId.
				aLaunchId}
]

{ #category : 'remote' }
GtLAcpSessionDriver class >> answerQuestionSource: aRequestId with: aStonReply of: aLaunchId [
	^ self
		currentSends: #answerQuestion:with:of:
		with: {aRequestId.
				aStonReply.
				aLaunchId}
]

{ #category : 'formats' }
GtLAcpSessionDriver class >> codexClientClassName [
	"The ACP client of a request for Codex."

	^ 'GtLACPCodexClient'
]

{ #category : 'remote' }
GtLAcpSessionDriver class >> configOptionsOfSource: aLaunchId [
	^ self currentSends: #configOptionsOf: with: {aLaunchId}
]

{ #category : 'accessing' }
GtLAcpSessionDriver class >> current [
	^ current ifNil: [ current := self new ]
]

{ #category : 'private' }
GtLAcpSessionDriver class >> currentSends: aSelector with: theArguments [
	^ GtLRemoteSource
		to: 'GtLAcpSessionDriver current'
		send: aSelector
		with: theArguments
]

{ #category : 'formats' }
GtLAcpSessionDriver class >> defaultClientClassName [
	"The ACP client of a request that names none: Claude Code's."

	^ 'GtLACPClaudeCodeClient'
]

{ #category : 'remote' }
GtLAcpSessionDriver class >> hasClassesNamedSource: theClassNames [
	"Whether the agent image has every class of theClassNames, as 'true' or 'false': the classes of Gt4Llm-ACP, which only some images have, are looked up by name."

	^ '(' , theClassNames asArray printString
		, ' allSatisfy: [ :each | Smalltalk includesKey: each ]) printString'
]

{ #category : 'remote' }
GtLAcpSessionDriver class >> openToolsInMarkedWorldWithinSource: aNumberOfSeconds [
	^ self currentSends: #openToolsInMarkedWorldWithin: with: {aNumberOfSeconds}
]

{ #category : 'remote' }
GtLAcpSessionDriver class >> pendingRequestsOfSource: aLaunchId [
	^ self currentSends: #pendingRequestsOf: with: {aLaunchId}
]

{ #category : 'remote' }
GtLAcpSessionDriver class >> promptSource: aString of: aLaunchId [
	"Uses only sessionAt: of the driver and canPrompt and prompt: of the ACP session, which only sends the request; answers 'sent' or why not."

	^ '(' , (self currentSends: #sessionAt: with: {aLaunchId}) , ') ifNil: [ '
		, ('the agent image has no ACP session for run ' , aLaunchId) printString
		, ' ] ifNotNil: [ :aSession | '
		, (GtLRemoteSource
				to: 'aSession'
				send: #canPrompt
				with: #()) , ' ifTrue: [ '
		, (GtLRemoteSource
				to: 'aSession'
				send: #prompt:
				with: {aString})
		, '. ''sent'' ] ifFalse: [ ''the ACP session cannot take a prompt now'' ] ]'
]

{ #category : 'formats' }
GtLAcpSessionDriver class >> readsClaudeCodeOptions [
	"Whether I pass a request's claudeCodeOptions (such as strictMcpConfig) to Claude Code: this image's gt4llm takes Claude Agent SDK options (GtLACPClaudeCodeClientConfiguration>>#sdkOptions:). An agent image whose gt4llm has none runs Claude through ACP with the run's servers, not strict; the workbench image asks me before it sends the options."

	^ (Smalltalk globals at: #GtLACPClaudeCodeClientConfiguration ifAbsent: [ nil ])
		ifNil: [ false ]
		ifNotNil: [ :aClass | aClass canUnderstand: #sdkOptions: ]
]

{ #category : 'remote' }
GtLAcpSessionDriver class >> readsClaudeCodeOptionsSource [
	^ GtLRemoteSource
		to: 'GtLAcpSessionDriver readsClaudeCodeOptions'
		send: #printString
		with: #()
]

{ #category : 'formats' }
GtLAcpSessionDriver class >> requestFormat [
	"The request the workbench image writes for a start or a continue (acp-<launchId>.json, passed to startFromSton:). A request of a newer format fails its start. A request that names no client is for Claude Code (defaultClientClassName)."

	<gtLJsonFormat: #record>
	^ GtLFileFormat named: 'acp-<launchId>.json' version: 1
]

{ #category : 'formats' }
GtLAcpSessionDriver class >> resumesSessions [
	"Whether this image's gt4llm resumes an ACP session (session/resume on one connection, GtLACPClient>>#adoptSession:in:connection:). Every GT release up to now has none: there a Codex conversation is continued by load, and the workbench image asks me before it starts and says so."

	^ (Smalltalk globals at: #GtLACPClient ifAbsent: [ nil ])
		ifNil: [ false ]
		ifNotNil: [ :aClass | aClass canUnderstand: #adoptSession:in:connection: ]
]

{ #category : 'remote' }
GtLAcpSessionDriver class >> resumesSessionsSource [
	^ GtLRemoteSource
		to: 'GtLAcpSessionDriver resumesSessions'
		send: #printString
		with: #()
]

{ #category : 'remote' }
GtLAcpSessionDriver class >> setConfigOptionSource: anId value: aValue of: aLaunchId [
	^ self
		currentSends: #setConfigOption:value:of:
		with: {anId.
				aValue.
				aLaunchId}
]

{ #category : 'remote' }
GtLAcpSessionDriver class >> startFromStonSource: aStonString [
	^ self currentSends: #startFromSton: with: {aStonString}
]

{ #category : 'remote' }
GtLAcpSessionDriver class >> stateOfSource: aLaunchId [
	^ self currentSends: #stateOf: with: {aLaunchId}
]

{ #category : 'remote' }
GtLAcpSessionDriver class >> stopSource: aLaunchId [
	^ self currentSends: #stop: with: {aLaunchId}
]

{ #category : 'formats' }
GtLAcpSessionDriver class >> strictAdapterName [
	"The one ACP adapter that takes Claude Code options from the _meta of session/new, session/load and session/resume."

	^ '@agentclientprotocol/claude-agent-acp'
]

{ #category : 'remote' }
GtLAcpSessionDriver class >> toolCallWithIdSource: aToolUseId of: aLaunchId [
	^ self
		currentSends: #toolCallWithId:of:
		with: {aToolUseId.
				aLaunchId}
]

{ #category : 'private' }
GtLAcpSessionDriver >> addContextOf: aSession to: aState [
	"Older gt4llm has no context window; an adapter that did not report usage yet has an empty one."

	| aWindow |
	(aSession respondsTo: #contextWindow) ifFalse: [ ^ self ].
	aWindow := aSession contextWindow.
	(aWindow notNil
		and: [ aWindow usedTokens notNil and: [ aWindow totalTokens notNil ] ])
		ifFalse: [ ^ self ].
	aState
		at: 'contextUsed' put: aWindow usedTokens;
		at: 'contextSize' put: aWindow totalTokens
]

{ #category : 'private' }
GtLAcpSessionDriver >> addEndedPromptsOf: aSession to: aState [
	"How many prompts of aSession ended, and the ACP stop reason of the latest (end_turn, cancelled, ...), so that the workbench image sees every end of a turn, also one between its probes. A turn that ended has a stop reason; a replayed one has none."

	| theEnded |
	theEnded := (aSession turns ifNil: [ #() ])
			select: [ :each | each stopReason notNil ].
	aState at: 'completedPrompts' put: theEnded size.
	theEnded ifNotEmpty: [ aState at: 'stopReason' put: theEnded last stopReason ]
]

{ #category : 'private' }
GtLAcpSessionDriver >> addNote: aString for: aLaunchId [
	self notes
		at: aLaunchId
		put: ((self notes at: aLaunchId ifAbsent: [ nil ])
				ifNil: [ aString ]
				ifNotNil: [ :aNote | aNote , '; ' , aString ])
]

{ #category : 'private' }
GtLAcpSessionDriver >> agentNameOf: aRequestSession in: aSession [
	"nil for the run's own agent; a subagent by its title."

	aRequestSession == aSession ifTrue: [ ^ nil ].
	^ aRequestSession parentSubagent
		ifNil: [ 'a subagent' ]
		ifNotNil: [ :aSubagent | aSubagent title asString ]
]

{ #category : 'private' }
GtLAcpSessionDriver >> answer: aValue forField: aFieldOrNil [
	"A number travels as the text the user typed."

	(aValue isString
		and: [ aFieldOrNil notNil
				and: [ #('number' 'integer') includes: (aFieldOrNil at: 'type' ifAbsent: [ '' ]) ] ])
		ifFalse: [ ^ aValue ].
	^ aValue isEmpty ifTrue: [ nil ] ifFalse: [ aValue asNumber ]
]

{ #category : 'api' }
GtLAcpSessionDriver >> answerPermission: aRequestId with: anOptionId of: aLaunchId [
	"The workbench image's answer to a permission request, as the ACP tab gives it: 'answered', or why not; a failure is an answer, never an error in the channel."

	| aSession aRequest |
	aSession := sessions
			at: aLaunchId
			ifAbsent: [ ^ 'the agent image has no ACP session for run ' , aLaunchId ].
	aRequest := (self pendingPermissionsOf: aSession)
			detect: [ :each | each requestId = aRequestId ]
			ifNone: [ ^ 'not pending' ].
	(aRequest options anySatisfy: [ :each | each id = anOptionId ])
		ifFalse: [ ^ 'the permission request has no option ' , anOptionId printString ].
	^ [ aRequest resolve: anOptionId.
	'answered' ]
		on: Error
		do: [ :anError | 'not answered: ' , (self failureTextOf: anError) ]
]

{ #category : 'api' }
GtLAcpSessionDriver >> answerQuestion: aRequestId with: aReplyString of: aLaunchId [
	"The workbench image's answer to a question of the agent, as the ACP tab gives it: aReplyString is STON with the action (accept or decline) and the answers by field key. Answers 'answered', or why not; a failure is an answer, never an error in the channel."

	| aSession aQuestion aReply |
	aSession := sessions
			at: aLaunchId
			ifAbsent: [ ^ 'the agent image has no ACP session for run ' , aLaunchId ].
	aQuestion := (self pendingQuestionsOf: aSession)
			detect: [ :each | each requestId = aRequestId ]
			ifNone: [ ^ 'not pending' ].
	^ [ aReply := STON fromString: aReplyString.
	(aReply at: 'action') = 'accept'
		ifTrue: [ (aReply at: 'answers' ifAbsent: [ Dictionary new ])
				keysAndValuesDo: [ :aKey :aValue | 
					aQuestion
						answerAt: aKey
						put: (self answer: aValue forField: (aQuestion fields at: aKey ifAbsent: [ nil ])) ].
			aQuestion submit ]
		ifFalse: [ aQuestion decline ].
	'answered' ]
		on: Error
		do: [ :anError | 'not answered: ' , (self failureTextOf: anError) ]
]

{ #category : 'private' }
GtLAcpSessionDriver >> applyOptionsOf: aRequest to: aSession for: aLaunchId [
	"Only the options the adapter advertises are sent; any other, or a rejected value, is a note of the launch and never fails it."

	(self configOptionsIn: aRequest)
		do: [ :anOption | 
			| anId aValue |
			anId := anOption key.
			aValue := anOption value.
			(self option: anId of: aSession)
				ifNil: [ (anId = 'ultracode' and: [ aValue = 'off' ])
						ifFalse: [ self
								addNote: anId , ' ' , aValue asString , ' skipped: the adapter does not offer it'
								for: aLaunchId ] ]
				ifNotNil: [ :anAdvertised | 
					[ aSession setConfigOption: anId value: (self value: aValue for: anAdvertised) ]
						on: Error
						do: [ :anError | 
							self
								addNote: anId , ' ' , aValue asString , ' rejected: ' , (self failureTextOf: anError)
								for: aLaunchId ] ] ]
]

{ #category : 'private' }
GtLAcpSessionDriver >> checkTheAdapterOf: aSession takesTheOptionsOf: aRequest [
	"Claude Code options reach only one adapter (strictAdapterName): with another the run would not be strict, or would not get the settings of its memory choice, so its start fails before any prompt, with each reason and what to choose instead."

	| aName theOptions theCauses theRemedies |
	theOptions := self claudeCodeOptionsIn: aRequest.
	theOptions ifEmpty: [ ^ self ].
	aName := aSession connection agentInfo
			ifNil: [ nil ]
			ifNotNil: [ :anInfo | anInfo at: 'name' ifAbsent: [ nil ] ].
	aName = self class strictAdapterName ifTrue: [ ^ self ].
	theCauses := OrderedCollection new.
	theRemedies := OrderedCollection with: self class strictAdapterName.
	(theOptions includesKey: 'strictMcpConfig')
		ifTrue: [ theCauses add: 'run with only the run''s MCP servers'.
			theRemedies
				add: 'the MCP delivery '
						, (aRequest at: 'nonStrictDeliveryLabel' ifAbsent: [ 'that is not strict' ]) ].
	(theOptions includesKey: 'settings')
		ifTrue: [ theCauses add: 'pass the settings of the memory choice'.
			theRemedies add: 'the memory Claude''s default' ].
	theCauses ifEmpty: [ theCauses add: 'pass them' ].
	self
		error: 'the ACP adapter ' , (aName ifNil: [ 'that answered' ]) asString
				, ' takes no Claude Code options, so it cannot ' , (' nor ' join: theCauses)
				, ': use ' , theRemedies first
				, (theRemedies size = 1
						ifTrue: [ '' ]
						ifFalse: [ ', or ' , (' or ' join: theRemedies allButFirst) ])
]

{ #category : 'private' }
GtLAcpSessionDriver >> claudeCodeOptionsIn: aRequest [
	^ (aRequest at: 'claudeCodeOptions' ifAbsent: [ nil ])
		ifNil: [ Dictionary new ]
		ifNotNil: [ :theOptions | theOptions asDictionary copy ]
]

{ #category : 'private' }
GtLAcpSessionDriver >> clientClassFor: aRequest [
	| aName |
	aName := aRequest at: 'client' ifAbsent: [ self class defaultClientClassName ].
	^ Smalltalk
		at: aName asSymbol
		ifAbsent: [ self error: 'this agent image has no ACP client ' , aName ]
]

{ #category : 'private' }
GtLAcpSessionDriver >> clientFor: aRequest [
	"The adapter starts with the variables removed through the host (env -u, the fallback, because this image's gt4llm only sets variables), so that it does not inherit this image's agent harness variables (an adopted image or one started from an agent's shell has them). The client is the one the request names (Claude Code without a name). The model and the mode are applied when the session is created. The language is Claude Code's language setting in the client's SDK options, as a Terminal passes it in --settings: a conversation keeps the system prompt of its first request, so an appended system prompt would be lost after a start in another run mode. A client without SDK options gets the language as an appended system prompt, with a note. The request's Claude Code options (claudeCodeOptions, such as strictMcpConfig) become the client's SDK options too."

	| aClient aCommand theOptions |
	aClient := (self clientClassFor: aRequest) new.
	transportFactory ifNotNil: [ aClient transportFactory: transportFactory ].
	self host refuseUnless: #acpLaunch.
	aCommand := self host processes
			commandRemoving: (self variablesToRemoveFor: aRequest)
			from: (GtLCommand
					executable: (aRequest at: 'executable')
					arguments: (aRequest at: 'arguments') asArray).
	aClient configuration
		environment: (aRequest at: 'environment');
		mcpServers: (self expandedMcpServersOf: aRequest);
		executable: aCommand executable;
		arguments: aCommand arguments;
		mode: (aRequest at: 'permissionMode' ifAbsent: [ nil ]);
		model: (aRequest at: 'model' ifAbsent: [ nil ]).
	theOptions := self claudeCodeOptionsIn: aRequest.
	(aRequest at: 'language' ifAbsent: [ nil ])
		ifNotNil: [ :aLanguage | 
			(aClient configuration respondsTo: #sdkOptions:)
				ifTrue: [ theOptions
						at: 'settings'
						put: ((theOptions at: 'settings' ifAbsent: [ Dictionary new ]) copy
								at: 'language' put: aLanguage;
								yourself) ]
				ifFalse: [ aClient configuration
						systemPrompt: (GtLACPSystemPrompt append: 'Always respond in ' , aLanguage , '.').
					self
						addNote: self languageAsSystemPromptNote
						for: (aRequest at: 'launchId') ] ].
	theOptions
		ifNotEmpty: [ (aClient configuration respondsTo: #sdkOptions:)
				ifFalse: [ self
						error: 'this agent image''s gt4llm cannot pass Claude Code options through ACP' ].
			aClient configuration sdkOptions: theOptions ].
	^ aClient
]

{ #category : 'private' }
GtLAcpSessionDriver >> close: aSession [
	[ aSession close ] ensure: [ aSession client stop ]
]

{ #category : 'private' }
GtLAcpSessionDriver >> configOptionsIn: aRequest [
	"The options the driver sets once the session exists, in order, as id -> value. A request for Claude Code has its effort and ultracode under their own keys instead: effort first, a bare effort change turns ultracode off in newer Claude Code."

	^ (aRequest at: 'configOptions' ifAbsent: [ nil ])
		ifNil: [ (#('effort' 'ultracode')
				collect: [ :anId | anId -> (aRequest at: anId ifAbsent: [ nil ]) ])
				reject: [ :each | each value isNil ] ]
		ifNotNil: [ :theOptions | theOptions collect: [ :each | (each at: 'id') -> (each at: 'value') ] ]
]

{ #category : 'api' }
GtLAcpSessionDriver >> configOptionsOf: aLaunchId [
	"The live configuration options of the launch's session as the adapter advertises them, for the workbench image's header; none without a session."

	^ STON
		toString: ((sessions at: aLaunchId ifAbsent: [ nil ])
				ifNil: [ #() ]
				ifNotNil: [ :aSession | (aSession configOptions ifNil: [ #() ]) asArray ])
]

{ #category : 'private' }
GtLAcpSessionDriver >> continue: aConversationId with: aClient in: aRequest [
	"A run is one adapter process: its environment keys the agent's hook records by the run's launch id. A live session of the conversation that waits for its user is closed, then the conversation goes on in the new adapter: a Codex conversation by resume when this image can (continuesByResumeOnly:in:), else loaded by its id, as a Claude Code conversation is, with its stored session handed to the client (load:with:in:). A working turn is never interrupted."

	(self liveSessionWithId: aConversationId)
		ifNotNil: [ :aLiveSession | 
			aLiveSession isPrompting
				ifTrue: [ self error: 'the conversation is working: Continue waits until its turn ends' ].
			self close: aLiveSession ].
	^ self registry
		registerSession: ((self continuesByResumeOnly: aClient in: aRequest)
				ifTrue: [ self
						resume: aConversationId
						with: aClient
						in: aRequest ]
				ifFalse: [ self
						load: aConversationId
						with: aClient
						in: aRequest ])
]

{ #category : 'private' }
GtLAcpSessionDriver >> continuesByResumeOnly: aClient in: aRequest [
	"A stored Codex session is continued by resume, never by a replay, when this image's gt4llm can resume and the request does not say that it is continued by load (codexContinuesBy, which the workbench image writes when this image cannot resume); otherwise it is loaded, as before resume came."

	(self isCodexRequest: aRequest) ifFalse: [ ^ false ].
	(aRequest at: 'codexContinuesBy' ifAbsent: [ nil ]) = 'load'
		ifTrue: [ ^ false ].
	^ aClient respondsTo: #adoptSession:in:connection:
]

{ #category : 'private' }
GtLAcpSessionDriver >> dictionaryOfField: aField key: aKey of: aQuestion [
	"A boolean is a choice of Yes and No, as the ACP tab shows it."

	^ Dictionary new
		at: 'key' put: aKey;
		at: 'title' put: (aField at: 'title' ifAbsent: [ aKey ]);
		at: 'description' put: (aField at: 'description' ifAbsent: [ '' ]);
		at: 'type' put: (aField at: 'type' ifAbsent: [ 'string' ]);
		at: 'options'
			put: ((aField at: 'type' ifAbsent: [ '' ]) = 'boolean'
					ifTrue: [ {Dictionary new
								at: 'value' put: true;
								at: 'title' put: 'Yes';
								yourself.
							Dictionary new
								at: 'value' put: false;
								at: 'title' put: 'No';
								yourself} ]
					ifFalse: [ ((aQuestion optionsFor: aField)
							collect: [ :each | 
								Dictionary new
									at: 'value' put: (each at: 'const');
									at: 'title'
										put: (each at: 'title' ifAbsent: [ (each at: 'const') asString ]);
									yourself ]) asArray ]);
		yourself
]

{ #category : 'private' }
GtLAcpSessionDriver >> dictionaryOfPermission: aPermissionRequest in: aSession [
	^ Dictionary new
		at: 'kind' put: 'permission';
		at: 'requestId' put: aPermissionRequest requestId;
		at: 'agent' put: (self agentNameOf: aPermissionRequest session in: aSession);
		at: 'title'
			put: (aPermissionRequest toolCall
					ifNil: [ '' ]
					ifNotNil: [ :aToolCall | aToolCall title ifNil: [ '' ] ]);
		at: 'options'
			put: (aPermissionRequest options
					collect: [ :each | 
						Dictionary new
							at: 'id' put: each id;
							at: 'name' put: each name;
							at: 'kind' put: each kind;
							yourself ]) asArray;
		yourself
]

{ #category : 'private' }
GtLAcpSessionDriver >> dictionaryOfQuestion: aQuestion in: aSession [
	"An unsupported form lists no fields: it can only be skipped."

	^ Dictionary new
		at: 'kind' put: 'question';
		at: 'requestId' put: aQuestion requestId;
		at: 'agent' put: (self agentNameOf: aQuestion session in: aSession);
		at: 'message' put: aQuestion message;
		at: 'supported' put: aQuestion isSupported;
		at: 'fields'
			put: (aQuestion isSupported
					ifTrue: [ (aQuestion fields associations
							collect: [ :each | 
								self
									dictionaryOfField: each value
									key: each key
									of: aQuestion ]) asArray ]
					ifFalse: [ #() ]);
		yourself
]

{ #category : 'private' }
GtLAcpSessionDriver >> expanded: aString from: anEnvironment [
	| aStream aStart anEnd anIndex |
	(aString includesSubstring: '${') ifFalse: [ ^ aString ].
	aStream := WriteStream on: String new.
	anIndex := 1.
	[ (aStart := aString indexOfSubCollection: '${' startingAt: anIndex) > 0
		and: [ (anEnd := aString indexOf: $} startingAt: aStart) > 0 ] ]
		whileTrue: [ aStream nextPutAll: (aString copyFrom: anIndex to: aStart - 1).
			aStream
				nextPutAll: (anEnvironment
						at: (aString copyFrom: aStart + 2 to: anEnd - 1)
						ifAbsent: [ aString copyFrom: aStart to: anEnd ]).
			anIndex := anEnd + 1 ].
	aStream nextPutAll: (aString copyFrom: anIndex to: aString size).
	^ aStream contents
]

{ #category : 'private' }
GtLAcpSessionDriver >> expandedMcpServer: aServer from: anEnvironment [
	| aCopy |
	aCopy := aServer copy.
	#('url' 'command')
		do: [ :aKey | 
			(aServer at: aKey ifAbsent: [ nil ])
				ifNotNil: [ :aString | aCopy at: aKey put: (self expanded: aString from: anEnvironment) ] ].
	(aServer at: 'args' ifAbsent: [ nil ])
		ifNotNil: [ :theArguments | 
			aCopy
				at: 'args'
				put: (theArguments collect: [ :each | self expanded: each from: anEnvironment ])
						asArray ].
	#('headers' 'env')
		do: [ :aKey | 
			(aServer at: aKey ifAbsent: [ nil ])
				ifNotNil: [ :thePairs | 
					aCopy
						at: aKey
						put: (thePairs
								collect: [ :aPair | 
									aPair copy
										at: 'value'
											put: (self expanded: (aPair at: 'value') from: anEnvironment);
										yourself ]) asArray ] ].
	^ aCopy
]

{ #category : 'private' }
GtLAcpSessionDriver >> expandedMcpServersOf: aRequest [
	"The request names secrets of MCP servers as ${NAME} in the URL, the command, the arguments, headers and env, as Claude Code expands them in --mcp-config; the values come from the request's environment, which never reaches a file. A name it does not set stays as written."

	| anEnvironment |
	anEnvironment := aRequest at: 'environment' ifAbsent: [ Dictionary new ].
	^ ((aRequest at: 'mcpServers' ifAbsent: [ #() ])
		collect: [ :aServer | self expandedMcpServer: aServer from: anEnvironment ])
		asArray
]

{ #category : 'private' }
GtLAcpSessionDriver >> failureTextOf: anError [
	"An ACP error carries the agent's error object (code, message, data) as its message text."

	| aText |
	aText := anError messageText.
	aText isDictionary
		ifTrue: [ ^ (aText at: 'message' ifAbsent: [ aText printString ]) asString
				, ((aText at: 'code' ifAbsent: [ nil ])
						ifNil: [ '' ]
						ifNotNil: [ :aCode | ' (' , aCode printString , ')' ]) ].
	^ aText asString

]

{ #category : 'views' }
GtLAcpSessionDriver >> gtSessionsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Sessions';
		priority: 10;
		question: 'Which runs does the workbench image drive here, in which state?';
		items: [ self launchIds
				collect: [ :each | each -> (STON fromString: (self stateOf: each)) ] ];
		column: 'Launch id' text: [ :each | each key ];
		column: 'State' text: [ :each | each value at: 'state' ];
		column: 'Conversation'
			text: [ :each | (each value at: 'conversationId' ifAbsent: [ nil ]) ifNil: [ '' ] ];
		column: 'Working'
			text: [ :each | (each value at: 'working' ifAbsent: [ false ]) printString ];
		column: 'Needs permission'
			text: [ :each | (each value at: 'needsPermission' ifAbsent: [ false ]) printString ];
		column: 'Tab'
			text: [ :each | (each value at: 'tab' ifAbsent: [ nil ]) ifNil: [ '' ] ];
		column: 'Message'
			text: [ :each | (each value at: 'message' ifAbsent: [ nil ]) ifNil: [ '' ] ];
		send: [ :each | (self sessionAt: each key) ifNil: [ each value ] ];
		actionUpdateButton
]

{ #category : 'views' }
GtLAcpSessionDriver >> gtTabsFor: aView [
	<gtView>
	^ aView forward
		title: 'Tabs';
		priority: 15;
		question: 'Which run has an ACP tab, in which state, and is it shown?';
		object: [ tabs ];
		view: #gtTabsFor:
]

{ #category : 'accessing' }
GtLAcpSessionDriver >> host [
	"The operating system of this agent image (GtLHost class>>current)."

	^ GtLHost current
]

{ #category : 'accessing' }
GtLAcpSessionDriver >> inheritedEnvironment [
	^ inheritedEnvironment ifNil: [ Smalltalk os environment asDictionary ]
]

{ #category : 'private' }
GtLAcpSessionDriver >> initialize [
	super initialize.
	sessions := Dictionary new.
	clients := Dictionary new.
	failures := Dictionary new.
	tabs := GtLAcpTabs new.
	starting := Set new.
	abandoned := Set new
]

{ #category : 'private' }
GtLAcpSessionDriver >> isCodexRequest: aRequest [
	"Whether aRequest is for Codex: a request names its client by its class name (clientClassFor:)."

	^ (aRequest at: 'client' ifAbsent: [ self class defaultClientClassName ])
		= self class codexClientClassName
]

{ #category : 'private' }
GtLAcpSessionDriver >> isLive: aSession [
	^ (self stateNameOfSession: aSession) = 'ready'
]

{ #category : 'api' }
GtLAcpSessionDriver >> isRunning: aLaunchId [
	^ #('starting' 'stopping' 'ready') includes: (self stateNameOf: aLaunchId)
]

{ #category : 'private' }
GtLAcpSessionDriver >> languageAsSystemPromptNote [
	^ 'the language is an appended system prompt: the client takes no Claude Code settings, and a conversation begun in another run mode keeps the system prompt of its first request'
]

{ #category : 'accessing' }
GtLAcpSessionDriver >> launchIds [
	^ (Set new
		addAll: sessions keys;
		addAll: failures keys;
		addAll: starting;
		yourself) asSortedCollection asArray
]

{ #category : 'private' }
GtLAcpSessionDriver >> liveLaunchIds [
	^ (sessions keys select: [ :each | self isLive: (sessions at: each) ])
		asSortedCollection asArray
]

{ #category : 'private' }
GtLAcpSessionDriver >> liveSessionWithId: aConversationId [
	^ sessions values
		detect: [ :each | each remoteSessionId = aConversationId and: [ self isLive: each ] ]
		ifNone: [ nil ]
]

{ #category : 'private' }
GtLAcpSessionDriver >> load: aConversationId with: aClient in: aRequest [
	"session/load of the conversation (a replay). The client gets the conversation's stored session when this image's gt4llm reads it, so the chat keeps its stored title."

	(aClient respondsTo: #storedSession:)
		ifTrue: [ (self storedSessionWithId: aConversationId in: aRequest)
				ifNotNil: [ :aStoredSession | aClient storedSession: aStoredSession ] ].
	^ aClient
		loadSession: aConversationId
		in: (aRequest at: 'directory') asFileReference
]

{ #category : 'private' }
GtLAcpSessionDriver >> newSessionWith: aClient in: aRequest [
	^ self registry
		newSessionWithClient: aClient
		in: (aRequest at: 'directory') asFileReference
]

{ #category : 'channel' }
GtLAcpSessionDriver >> newerRequestProblemOf: aRequest [
	"Why this driver does not start a request of a newer format, or nil: an image that keeps older workbench code of its own gets the requests of a newer workbench image."

	| aReading |
	aReading := self class requestFormat read: aRequest.
	aReading isNewer ifFalse: [ ^ nil ].
	^ 'the ACP request is format ' , aReading fileVersion printString
		, ', newer than format ' , self class requestFormat version printString
		, ', the newest the workbench code of this image reads: the image keeps older workbench code of its own; start it with Agent image code: Take the workbench image''s code'
]

{ #category : 'accessing' }
GtLAcpSessionDriver >> notes [
	"Per launch, what the start could not apply without failing, such as an option the adapter does not offer."

	^ notes ifNil: [ notes := Dictionary new ]
]

{ #category : 'api' }
GtLAcpSessionDriver >> openToolsInMarkedWorldWithin: aNumberOfSeconds [
	"After the workbench image opened a GT window: every live session whose tab is not shown asks for one in the marked world, waiting for that world up to aNumberOfSeconds. Its tab is 'requested' before I answer, so no poll reads an older state; like a start, the rest runs in a protected process. Answers the launch ids asked for (STON)."

	| aWorld theLaunchIds |
	tabs forgetAllBut: self liveLaunchIds.
	aWorld := tabs markedWorld.
	theLaunchIds := self liveLaunchIds
			select: [ :each | tabs needsATab: each in: aWorld ].
	theLaunchIds ifEmpty: [ ^ STON toString: #() ].
	tabs request: theLaunchIds.
	[ [ self
		openToolsOf: theLaunchIds
		in: (tabs waitForMarkedWorldWithin: aNumberOfSeconds seconds) ]
		on: Error
		do: [ :anError | 
			tabs
				mark: theLaunchIds
				notOpenedWith: 'failed: ' , (self failureTextOf: anError) ] ]
		forkAt: Processor userBackgroundPriority
		named: 'GtL ACP tabs'.
	^ STON toString: theLaunchIds
]

{ #category : 'windows' }
GtLAcpSessionDriver >> openToolsOf: theLaunchIds in: aWorldOrNil [
	aWorldOrNil
		ifNil: [ ^ tabs
				mark: theLaunchIds
				notOpenedWith: 'no world: the ACP tab was not opened' ].
	theLaunchIds
		do: [ :each | 
			(sessions at: each ifAbsent: [ nil ])
				ifNotNil: [ :aSession | 
					tabs
						open: aSession
						for: each
						in: aWorldOrNil ] ]
]

{ #category : 'private' }
GtLAcpSessionDriver >> option: anId of: aSession [
	^ (aSession configOptions ifNil: [ #() ])
		detect: [ :each | (each at: 'id' ifAbsent: [ nil ]) = anId ]
		ifNone: [ nil ]
]

{ #category : 'private' }
GtLAcpSessionDriver >> pendingPermissionsOf: aSession [
	^ (self turnsOf: aSession)
		flatCollect: [ :aTurn | aTurn permissionRequests select: [ :each | each state = #pending ] ]
]

{ #category : 'private' }
GtLAcpSessionDriver >> pendingQuestionsOf: aSession [
	^ (self turnsOf: aSession)
		flatCollect: [ :aTurn | aTurn elicitationRequests select: [ :each | each state = #pending ] ]
]

{ #category : 'api' }
GtLAcpSessionDriver >> pendingRequestsOf: aLaunchId [
	"The permission requests and the questions the launch's session waits for, its subagents' included, as needsPermission of stateOf: counts them, for the workbench image to answer without the ACP tab; none without a session. A failure is a text, never an error in the channel."

	^ [ STON
		toString: ((sessions at: aLaunchId ifAbsent: [ nil ])
				ifNil: [ #() ]
				ifNotNil: [ :aSession | 
					((self pendingPermissionsOf: aSession)
						collect: [ :each | self dictionaryOfPermission: each in: aSession ])
						asArray
						, ((self pendingQuestionsOf: aSession)
								collect: [ :each | self dictionaryOfQuestion: each in: aSession ])
								asArray ]) ]
		on: Error
		do: [ :anError | 'the agent image could not list the requests: ' , (self failureTextOf: anError) ]
]

{ #category : 'accessing' }
GtLAcpSessionDriver >> registry [
	^ registry ifNil: [ GtLACPSessionRegistry current ]
]

{ #category : 'accessing' }
GtLAcpSessionDriver >> registry: aRegistry [
	registry := aRegistry
]

{ #category : 'private' }
GtLAcpSessionDriver >> release: aLaunchId [
	"A start that failed or was stopped while starting closes what it created: its session and its adapter process. The failure itself is already recorded."

	starting remove: aLaunchId ifAbsent: [ nil ].
	(sessions at: aLaunchId ifAbsent: [ nil ])
		ifNotNil: [ :aSession | [ aSession close ] on: Error do: [ :anError | nil ] ].
	(clients at: aLaunchId ifAbsent: [ nil ])
		ifNotNil: [ :aClient | [ aClient stop ] on: Error do: [ :anError | nil ] ]
]

{ #category : 'private' }
GtLAcpSessionDriver >> resume: aConversationId with: aClient in: aRequest [
	"session/resume of the conversation in the run's folder, on one connection: the session built from its stored file (its turns, without a replay) goes live. This image's gt4llm can resume (continuesByResumeOnly:in:): an adapter that cannot resume then fails the Continue with the reason, and the conversation is not replayed (session/load). An image whose gt4llm cannot resume loads it instead."

	| aDirectory aConnection aSession |
	aDirectory := (aRequest at: 'directory') asFileReference asAbsolute.
	aConnection := aClient connectionIn: aDirectory.
	(aConnection capabilities notNil
		and: [ aConnection capabilities supportsResume ])
		ifFalse: [ aConnection stop.
			^ self
				error: 'the ACP adapter cannot resume a session (session/resume): this agent image''s gt4llm continues a Codex conversation only by resume, so the conversation is not replayed (session/load) instead' ].
	aSession := (self storedSessionWithId: aConversationId in: aRequest)
			ifNil: [ GtLACPSession new
					state: GtLACPSessionClosedState new;
					yourself ]
			ifNotNil: [ :aStoredSession | aStoredSession newAcpSession ].
	^ [ aClient
		adoptSession: aSession
		in: aDirectory
		connection: aConnection.
	aSession remoteSessionId: aConversationId.
	aSession reopen.
	aSession ]
		on: Error
		do: [ :anError | 
			aClient sessions remove: aSession ifAbsent: [ nil ].
			aConnection stop.
			anError pass ]
]

{ #category : 'accessing' }
GtLAcpSessionDriver >> sessionAt: aLaunchId [
	^ sessions at: aLaunchId ifAbsent: [ nil ]
]

{ #category : 'api' }
GtLAcpSessionDriver >> setConfigOption: anId value: aValue of: aLaunchId [
	"A change from the workbench image's header: 'ok', or why it was not applied; a failure is an answer, never an error in the channel."

	| aSession anOption |
	aSession := sessions
			at: aLaunchId
			ifAbsent: [ ^ 'the agent image has no ACP session for run ' , aLaunchId ].
	(self isLive: aSession)
		ifFalse: [ ^ 'the ACP session of run ' , aLaunchId , ' is not ready' ].
	anOption := (self option: anId of: aSession)
			ifNil: [ ^ 'the adapter does not offer ' , anId ].
	^ [ aSession setConfigOption: anId value: (self value: aValue for: anOption).
	'ok' ]
		on: Error
		do: [ :anError | anId , ' ' , aValue asString , ' rejected: ' , (self failureTextOf: anError) ]
]

{ #category : 'private' }
GtLAcpSessionDriver >> start: aRequest [
	| aLaunchId aClient aSession aWorld aTimeout |
	aLaunchId := aRequest at: 'launchId'.
	(abandoned includes: aLaunchId) ifTrue: [ ^ self release: aLaunchId ].
	aTimeout := self worldTimeoutIn: aRequest.
	aWorld := tabs waitForMarkedWorldWithin: aTimeout.
	tabs
		noteStartOf: aLaunchId
		in: aWorld
		waited: aTimeout.
	aClient := self clientFor: aRequest.
	clients at: aLaunchId put: aClient.
	aSession := (aRequest at: 'resume' ifAbsent: [ nil ])
			ifNil: [ self newSessionWith: aClient in: aRequest ]
			ifNotNil: [ :aConversationId | 
				self
					continue: aConversationId
					with: aClient
					in: aRequest ].
	sessions at: aLaunchId put: aSession.
	(abandoned includes: aLaunchId) ifTrue: [ ^ self release: aLaunchId ].
	self checkTheAdapterOf: aSession takesTheOptionsOf: aRequest.
	self
		applyOptionsOf: aRequest
		to: aSession
		for: aLaunchId.
	starting remove: aLaunchId ifAbsent: [ nil ].
	tabs
		open: aSession
		for: aLaunchId
		in: aWorld.
	(aRequest at: 'prompt' ifAbsent: [ '' ])
		ifNotEmpty: [ :aPrompt | aSession prompt: aPrompt ]
]

{ #category : 'api' }
GtLAcpSessionDriver >> startFromSton: aString [
	"A start that fails with a model asked for names it: the adapter may have rejected it. A request of a newer format fails at once, with the reason."

	| aRequest aLaunchId |
	aRequest := STON fromString: aString.
	aLaunchId := aRequest at: 'launchId'.
	failures removeKey: aLaunchId ifAbsent: [ nil ].
	self notes removeKey: aLaunchId ifAbsent: [ nil ].
	(self newerRequestProblemOf: aRequest)
		ifNotNil: [ :aProblem | 
			failures at: aLaunchId put: aProblem.
			^ 'failed' ].
	starting add: aLaunchId.
	[ [ self start: aRequest ]
		on: Error
		do: [ :anError | 
			failures
				at: aLaunchId
				put: (self failureTextOf: anError)
						, ((aRequest at: 'model' ifAbsent: [ nil ])
								ifNil: [ '' ]
								ifNotNil: [ :aModel | ' (the model asked for: ' , aModel , ')' ]).
			self release: aLaunchId ] ]
		forkAt: Processor userBackgroundPriority
		named: 'GtL ACP session ' , aLaunchId.
	^ 'starting'
]

{ #category : 'private' }
GtLAcpSessionDriver >> stateNameOf: aLaunchId [
	"A start leaves starting only after it recorded its session (start:) or its failure (startFromSton:), so starting is asked first: a launch is never answered unknown, or with its session's state, while its start ends."

	(starting includes: aLaunchId)
		ifTrue: [ ^ (abandoned includes: aLaunchId)
				ifTrue: [ 'stopping' ]
				ifFalse: [ 'starting' ] ].
	(failures includesKey: aLaunchId) ifTrue: [ ^ 'failed' ].
	(sessions at: aLaunchId ifAbsent: [ nil ])
		ifNotNil: [ :aSession | ^ self stateNameOfSession: aSession ].
	^ (abandoned includes: aLaunchId) ifTrue: [ 'ended' ] ifFalse: [ 'unknown' ]
]

{ #category : 'private' }
GtLAcpSessionDriver >> stateNameOfSession: aSession [
	aSession isFailed ifTrue: [ ^ 'failed' ].
	(aSession isClosed or: [ aSession isDisconnected ]) ifTrue: [ ^ 'ended' ].
	aSession remoteSessionId ifNil: [ ^ 'starting' ].
	^ 'ready'
]

{ #category : 'api' }
GtLAcpSessionDriver >> stateOf: aLaunchId [
	| aState |
	aState := Dictionary new.
	aState at: 'state' put: (self stateNameOf: aLaunchId).
	(sessions at: aLaunchId ifAbsent: [ nil ])
		ifNotNil: [ :aSession | 
			aState
				at: 'conversationId' put: aSession remoteSessionId;
				at: 'working' put: aSession isPrompting;
				at: 'needsPermission' put: aSession pendingInteractions notEmpty.
			self addEndedPromptsOf: aSession to: aState.
			self addContextOf: aSession to: aState ].
	(tabs stateOf: aLaunchId) ifNotNil: [ :aTab | aState at: 'tab' put: aTab ].
	(failures at: aLaunchId ifAbsent: [ nil ])
		ifNotNil: [ :aMessage | aState at: 'message' put: aMessage ].
	(self notes at: aLaunchId ifAbsent: [ nil ])
		ifNotNil: [ :aNote | aState at: 'notes' put: aNote ].
	^ STON toString: aState
]

{ #category : 'api' }
GtLAcpSessionDriver >> stop: aLaunchId [
	| aSession |
	(starting includes: aLaunchId)
		ifTrue: [ abandoned add: aLaunchId.
			^ 'stopped while starting' ].
	aSession := sessions at: aLaunchId ifAbsent: [ ^ 'notRunning' ].
	(self isLive: aSession) ifFalse: [ ^ 'notRunning' ].
	tabs forget: aLaunchId.
	^ [ self close: aSession.
	'stopped' ]
		on: Error
		do: [ :anError | 'stopped (' , anError messageText asString , ')' ]
]

{ #category : 'private' }
GtLAcpSessionDriver >> storeRootIn: aRequest [
	"The folder of the agent's own store, as the run's environment names it: CODEX_HOME for Codex; CLAUDE_CONFIG_DIR, else .claude in HOME, for Claude Code. nil when it names none."

	| anEnvironment aPath |
	anEnvironment := (aRequest at: 'environment' ifAbsent: [ nil ])
			ifNil: [ Dictionary new ].
	(self isCodexRequest: aRequest)
		ifTrue: [ aPath := anEnvironment at: 'CODEX_HOME' ifAbsent: [ nil ].
			^ aPath isEmptyOrNil ifTrue: [ nil ] ifFalse: [ aPath asFileReference ] ].
	aPath := anEnvironment at: 'CLAUDE_CONFIG_DIR' ifAbsent: [ nil ].
	aPath isEmptyOrNil ifFalse: [ ^ aPath asFileReference ].
	aPath := anEnvironment at: 'HOME' ifAbsent: [ nil ].
	^ aPath isEmptyOrNil
		ifTrue: [ nil ]
		ifFalse: [ aPath asFileReference / '.claude' ]
]

{ #category : 'private' }
GtLAcpSessionDriver >> storedSessionWithId: aConversationId in: aRequest [
	"The stored session of the conversation in the agent's own store (gt4llm's GtLCodexSessionStore or GtLClaudeCodeSessionStore), found by its id without reading the whole store; nil when this image's gt4llm has no such store or the store has no such session."

	| aRoot aStoreClass |
	aRoot := (self storeRootIn: aRequest) ifNil: [ ^ nil ].
	aRoot exists ifFalse: [ ^ nil ].
	aStoreClass := Smalltalk globals
			at: ((self isCodexRequest: aRequest)
					ifTrue: [ #GtLCodexSessionStore ]
					ifFalse: [ #GtLClaudeCodeSessionStore ])
			ifAbsent: [ ^ nil ].
	^ [ (aStoreClass on: aRoot)
		storedSessionWithId: aConversationId
		ifAbsent: [ nil ] ] on: Error do: [ :anError | anError return: nil ]
]

{ #category : 'accessing' }
GtLAcpSessionDriver >> tabs [
	^ tabs
]

{ #category : 'api' }
GtLAcpSessionDriver >> toolCallWithId: anId of: aLaunchId [
	"The ACP tool call of the launch's session with the tool use id of the transcript, for the workbench image's inspector; nil once the session or the call is gone."

	^ (sessions at: aLaunchId ifAbsent: [ nil ])
		ifNotNil: [ :aSession | aSession allToolCalls detect: [ :each | each id = anId ] ifNone: [ nil ] ]
]

{ #category : 'accessing' }
GtLAcpSessionDriver >> transportFactory: aBlock [
	"Examples run the ACP protocol in memory; by default the client starts the adapter."

	transportFactory := aBlock
]

{ #category : 'private' }
GtLAcpSessionDriver >> turnAndItsDelegatedTurns: aTurn [
	^ {aTurn}
		, (aTurn delegatedTurns
				flatCollect: [ :each | self turnAndItsDelegatedTurns: each ]) asArray
]

{ #category : 'private' }
GtLAcpSessionDriver >> turnsOf: aSession [
	"The session's current turn and the turns it delegated to its subagents, as pendingInteractions walks them."

	^ aSession currentTurn
		ifNil: [ #() ]
		ifNotNil: [ :aTurn | self turnAndItsDelegatedTurns: aTurn ]
]

{ #category : 'private' }
GtLAcpSessionDriver >> value: aValue for: anOption [
	"Ultracode travels as on or off; an adapter that declares it boolean gets a Boolean."

	(anOption at: 'type' ifAbsent: [ 'select' ]) = 'boolean'
		ifTrue: [ ^ aValue = 'on' or: [ aValue = true ] ].
	^ aValue
]

{ #category : 'private' }
GtLAcpSessionDriver >> variablesToRemoveFor: aRequest [
	"The variables the workbench image names, and the ones of this image's environment that start with a prefix it names, except the ones the run sets."

	| theSetVariables thePrefixes theNames |
	theSetVariables := aRequest at: 'environment'.
	thePrefixes := aRequest at: 'removedPrefixes' ifAbsent: [ #() ].
	theNames := Set withAll: (aRequest at: 'removedVariables' ifAbsent: [ #() ]).
	self inheritedEnvironment
		keysDo: [ :each | 
			(thePrefixes anySatisfy: [ :aPrefix | each beginsWith: aPrefix ])
				ifTrue: [ theNames add: each ] ].
	^ (theNames reject: [ :each | theSetVariables includesKey: each ])
		asSortedCollection asArray
]

{ #category : 'starting' }
GtLAcpSessionDriver >> worldTimeoutIn: aRequest [
	^ (aRequest at: 'worldTimeoutSeconds' ifAbsent: [ 10 ]) seconds
]
