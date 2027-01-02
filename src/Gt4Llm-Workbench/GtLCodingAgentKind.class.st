"
I am the agent kind of a coding agent's command-line program, such as Claude Code or Codex.

I hold the agent's own settings (a {{gtClass:GtLAgentSettings}} subclass, #settingsClass), which become the flags and ACP entries of a launch, and its setup type (#setup), one of the classes under my subclass's setupTypeRoot: the Claude settings type of Claude Code, the sign-in type of Codex. A profile's template has no setup type; a request gives me the first one the workbench offers ({{gtMethod:GtLCodingAgentKind>>#completeIn:environment:}}). A setup type that a profile, a script or a work session keeps stays valid when the workbench does not offer it, with a note.

What runs the same for every coding agent is here: completing the setup, its notes and problems, the form sections of the agent and its model, and putting the command line together. Every coding agent can run in a terminal and through ACP.

To add a coding agent, subclass me and give (read {{gtClass:GtLClaudeCodeAgentKind}} and {{gtClass:GtLCodexAgentKind}} beside this list):
- on the class side: a jsonType (my name in session.json), a formLabel with `<gtLWorkbenchFormChoice:>` so that the New session form offers me, and the setup types (setupTypeRoot, defaultSetupTypes);
- the settings class (a {{gtClass:GtLAgentSettings}} subclass), the form section (formSectionId, formFieldClass) and the MCP delivery (mcpDelivery);
- the command line ({{gtMethod:GtLCodingAgentKind>>#commandLineFor:conversation:in:continuing:typing:}}) and defaultExecutable, what the agent reads in its folder and what the workbench adds there (configurationContributionsIn:), and how a folder is trusted (trust:in:, untrust:in:);
- the ACP adapter that runs the agent (acpAdapter, acpClientClassName);
- the transcripts: where one is (transcriptFileFor:in:) and its reader ({{gtMethod:GtLAgentKind>>#entryReaderFor:}}), a gt4llm {{gtClass:GtLSessionEntryReader}} on a {{gtClass:GtLSessionDecoder}} of the agent's format; {{gtClass:GtLAgentActivityBuilder}} says how a third format fits;
- optionally: the hook events (installedHookEvents, eventKindOfHookNamed:data:) and the conversations a new work session can continue (continuableConversationsFor:, importConversation:into:).
"
Class {
	#name : 'GtLCodingAgentKind',
	#superclass : 'GtLAgentKind',
	#instVars : [
		'settings',
		'setup'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'testing' }
GtLCodingAgentKind class >> isAbstract [
	^ self == GtLCodingAgentKind
]

{ #category : 'tools' }
GtLCodingAgentKind class >> isOfferedByTheTools [
	^ self isAbstract not
]

{ #category : 'launching' }
GtLCodingAgentKind >> acpRequestEntries [
	^ self settings acpRequestEntriesFor: self setup
]

{ #category : 'testing' }
GtLCodingAgentKind >> actsWithoutAsking [
	^ self settings actsWithoutAsking
]

{ #category : 'environment' }
GtLCodingAgentKind >> addVariablesTo: anAgentEnvironment [
	"A profile's template has no setup type yet, so no variables of one."

	setup ifNotNil: [ setup addVariablesTo: anAgentEnvironment ]
]

{ #category : 'launching' }
GtLCodingAgentKind >> commandLineFor: aRun conversation: aConversation in: aWorkSession continuing: aBoolean [
	^ self
		commandLineFor: aRun
		conversation: aConversation
		in: aWorkSession
		continuing: aBoolean
		typing: aRun prompt
]

{ #category : 'launching' }
GtLCodingAgentKind >> commandLineFor: aRun conversation: aConversation in: aWorkSession continuing: aBoolean typing: aPrompt [
	"The command line that starts my agent for aRun, with aPrompt as its first prompt when it is not empty."

	^ self subclassResponsibility
]

{ #category : 'initialization' }
GtLCodingAgentKind >> completeIn: aWorkbench environment: anAgentEnvironmentOrNil [
	"A kind without a setup type, such as a profile's template, gets its first one (newSetupIn:environment:), once; the setup type then takes what it lacks from the workbench, each time."

	setup
		ifNil: [ setup := self newSetupIn: aWorkbench environment: anAgentEnvironmentOrNil ].
	setup completeIn: aWorkbench
]

{ #category : 'hooks' }
GtLCodingAgentKind >> detailOfRecord: aDictionary [
	^ self subclassResponsibility
]

{ #category : 'environment' }
GtLCodingAgentKind >> environmentEntries [
	^ self settings environmentEntries
]

{ #category : 'hooks' }
GtLCodingAgentKind >> fillEvent: anAgentEvent fromRecord: aDictionary [
	"Claude Code and Codex write the same keys; only the detail differs (detailOfRecord:)."

	anAgentEvent
		answer: (aDictionary at: 'last_assistant_message' ifAbsent: [ nil ]);
		detail: (self detailOfRecord: aDictionary);
		transcriptPath: (aDictionary at: 'transcript_path' ifAbsent: [ nil ]);
		conversationId: (aDictionary at: 'session_id' ifAbsent: [ nil ])
]

{ #category : 'form' }
GtLCodingAgentKind >> formFieldClass [
	"The field element of my agent's section in the request form."

	^ self subclassResponsibility
]

{ #category : 'form' }
GtLCodingAgentKind >> formSectionId [
	^ self subclassResponsibility
]

{ #category : 'form' }
GtLCodingAgentKind >> formSectionsFor: aForm [
	"The summaries ask the request's kind: a form keeps its sections while the agent stays of my kind, through another profile too."

	| aField |
	aField := self formFieldClass on: aForm.
	^ {GtLFormSection
			id: self formSectionId
			title: self label
			content: aField
			field: aField
			summary: [ :aRequest | aRequest agentKind setupSectionSummaryOf: aRequest ].
		GtLFormSection
			id: #model
			title: 'Model'
			content: aField settingsPane
			field: aField
			summary: [ :aRequest | aRequest agentKind settings summaryTextFor: aRequest agentKind setup ]}
]

{ #category : 'views' }
GtLCodingAgentKind >> inspectableSetupFor: aSpec in: aWorkbench [
	"What a work session's Overview and header open for my setup."

	^ setup
]

{ #category : 'views' }
GtLCodingAgentKind >> kindFacts [
	^ super kindFacts
		, {'Runs through ACP' -> self runsThroughAcp.
				'Settings' -> settings.
				'Setup' -> setup.
				'MCP delivery' -> self mcpDelivery}
]

{ #category : 'accessing' }
GtLCodingAgentKind >> mcpDelivery [
	"How the run's MCP servers reach my agent (GtLMcpDelivery), a default of my kind unless chosen."

	^ self subclassResponsibility
]

{ #category : 'mcp' }
GtLCodingAgentKind >> mcpDeliveryChoicesIn: aRunMode [
	"The deliveries made for my agent, as aRunMode tells them apart."

	^ aRunMode
		mcpDeliveryChoicesFrom: (self mcpDeliveryClasses
				collect: [ :each | each new formChoice -> each formLabel ])
]

{ #category : 'converting' }
GtLCodingAgentKind >> mcpDeliveryFrom: aRecord [
	| aDelivery |
	aDelivery := GtLMcpDelivery fromSpecDictionary: aRecord.
	(aDelivery isResolved not
		or: [ self class includesBehavior: aDelivery class agentKindClass ])
		ifTrue: [ ^ aDelivery ].
	^ (GtLUnresolvedRecord
		dictionary: aRecord
		role: GtLMcpDelivery jsonRole
		reason: #unreadable)
		readError: 'it is a delivery of ' , aDelivery class agentKindClass new label , ', not of '
				, self label;
		yourself
]

{ #category : 'initialization' }
GtLCodingAgentKind >> newSetupIn: aWorkbench environment: anAgentEnvironmentOrNil [
	"The first setup type the workbench offers (the setting setupTypesSettingKey), for an agent of anAgentEnvironmentOrNil."

	^ (aWorkbench offeredSetupTypeClassesOf: self class) first new
]

{ #category : 'validating' }
GtLCodingAgentKind >> notOfferedNotesIn: aWorkbench [
	"A type the workbench no longer offers stays valid: a profile, a script or an older work session keeps it."

	(self setupTypeIsOfferedIn: aWorkbench) ifTrue: [ ^ #() ].
	^ {'the ' , self class setupTypeNoun , ' ' , setup label , ' is '
			, self class notOfferedText , ' (the setting '
			, self class setupTypesSettingKey , '): Create still uses it'}
]

{ #category : 'launching' }
GtLCodingAgentKind >> prepareAgentFolderFor: aRun in: aWorkSession [
	"My delivery writes what the agent folder needs for the run's MCP servers (GtLMcpDelivery>>#prepareAgentFolderFor:in:)."

	^ self mcpDelivery prepareAgentFolderFor: aRun in: aWorkSession
]

{ #category : 'validating' }
GtLCodingAgentKind >> problemsFor: aContext [
	"A profile's template has no setup type yet: the request that completes it checks the one it takes."

	^ (self settings problemsFor: aContext)
		, (setup ifNil: [ #() ] ifNotNil: [ setup problemsFor: aContext ])
]

{ #category : 'launching' }
GtLCodingAgentKind >> putArguments: theArguments on: aStream in: aShell [
	theArguments
		do: [ :each | 
			aStream
				space;
				nextPutAll: (self shellWord: each in: aShell) ]
]

{ #category : 'converting' }
GtLCodingAgentKind >> readSpecParameters: aDictionary [
	super readSpecParameters: aDictionary.
	settings := self settingsClass
			fromSpecDictionary: (aDictionary at: 'settings' ifAbsent: [ nil ]).
	setup := self class setupTypeRoot
			fromSpecDictionary: (aDictionary at: 'setup' ifAbsent: [ nil ])
]

{ #category : 'acp' }
GtLCodingAgentKind >> runsThroughAcp [
	^ true
]

{ #category : 'accessing' }
GtLCodingAgentKind >> settings [
	^ settings ifNil: [ settings := self settingsClass new ]
]

{ #category : 'accessing' }
GtLCodingAgentKind >> settings: anAgentSettings [
	settings := anAgentSettings
]

{ #category : 'accessing' }
GtLCodingAgentKind >> settingsClass [
	"The class of my agent's own settings."

	^ self subclassResponsibility
]

{ #category : 'converting' }
GtLCodingAgentKind >> settingsDictionaryForARun [
	^ self settings asSpecDictionary
]

{ #category : 'accessing' }
GtLCodingAgentKind >> setup [
	"The setup type; nil until a request completes me (completeIn:), so a profile's template stores none."

	^ setup
]

{ #category : 'accessing' }
GtLCodingAgentKind >> setup: aSetup [
	setup := aSetup
]

{ #category : 'form' }
GtLCodingAgentKind >> setupFormSummaryOf: aRequest [
	"The summary of my agent's section in the form of aRequest."

	^ self subclassResponsibility
]

{ #category : 'form' }
GtLCodingAgentKind >> setupSectionSummaryOf: aRequest [
	"The summary of my agent's section of the form of aRequest: the setup, then the memory, whose row is in that section."

	^ ' · '
		join: {self setupFormSummaryOf: aRequest}
				, (self settings memorySummaryPartsIn: aRequest workbench layout)
]

{ #category : 'setup types' }
GtLCodingAgentKind >> setupShortTextFor: aSpec in: aWorkbench [
	^ setup shortLabel
]

{ #category : 'setup types' }
GtLCodingAgentKind >> setupSummaryIn: aWorkbench [
	"How the agent's section of the New session form sums up my setup type."

	^ (self setupTypeIsOfferedIn: aWorkbench)
		ifTrue: [ setup formSummary ]
		ifFalse: [ setup formSummary , ' · ' , self class notOfferedText ]
]

{ #category : 'setup types' }
GtLCodingAgentKind >> setupTypeIsOfferedIn: aWorkbench [
	^ setup isNil
		or: [ (aWorkbench offeredSetupTypeClassesOf: self class) includes: setup class ]
]

{ #category : 'setup types' }
GtLCodingAgentKind >> setupTypeTextIn: aWorkbenchOrNil [
	setup
		ifNil: [ ^ 'the first ' , self class setupTypeNoun , ' the workbench offers' ].
	^ (aWorkbenchOrNil notNil
		and: [ (self setupTypeIsOfferedIn: aWorkbenchOrNil) not ])
		ifTrue: [ setup label , ' (' , self class notOfferedText , ')' ]
		ifFalse: [ setup label ]
]

{ #category : 'command lines' }
GtLCodingAgentKind >> shellPrefixIn: aShell [
	^ setup
		ifNil: [ '' ]
		ifNotNil: [ setup shellPrefixWith: self environmentEntries in: aShell ]
]

{ #category : 'launching' }
GtLCodingAgentKind >> shellWord: aString in: aShell [
	"Flag values are quoted only when the shell would read them otherwise, so the command line reads as one types it."

	^ (aString notEmpty
		and: [ aString
				allSatisfy: [ :each | each isAlphaNumeric or: [ '-_.' includes: each ] ] ])
		ifTrue: [ aString ]
		ifFalse: [ aShell quoted: aString ]
]

{ #category : 'accessing' }
GtLCodingAgentKind >> subRecords [
	^ {self settings.
		setup.
		self mcpDelivery} reject: [ :each | each isNil ]
]

{ #category : 'printing' }
GtLCodingAgentKind >> summaryText [
	^ ' · '
		join: {self label.
				self setupTypeTextIn: nil.
				self settings summaryTextBesideSetup: self setup}
				, (self settings memorySummaryPartsIn: nil)
]

{ #category : 'launching' }
GtLCodingAgentKind >> terminalCommandLineFor: aRun conversation: aConversation in: aWorkSession continuing: aBoolean [
	^ self
		commandLineFor: aRun
		conversation: aConversation
		in: aWorkSession
		continuing: aBoolean
		typing: (self terminalPromptOf: aRun in: aWorkSession)
]

{ #category : 'environment' }
GtLCodingAgentKind >> variablesOriginLabel [
	^ setup ifNil: [ super variablesOriginLabel ] ifNotNil: [ setup originLabel ]
]

{ #category : 'converting' }
GtLCodingAgentKind >> writeSpecParametersTo: aDictionary [
	"A template's kind without a setup type has no setup key."

	super writeSpecParametersTo: aDictionary.
	aDictionary at: 'settings' put: self settings asSpecDictionary.
	setup ifNotNil: [ aDictionary at: 'setup' put: setup asSpecDictionary ]
]
