"
I am an agent kind that is a coding agent's command-line program: I hold its own settings (a GtLAgentSettings subclass), which become the flags and ACP entries of a launch, and its setup (one of the setup types under my subclass's setupTypeRoot: Claude Code's Claude settings type or Codex's sign-in type), which the workbench offers by the setting setupTypesSettingKey. What runs the same for each such agent is here: completing the setup, the notes of one no longer offered, the command lines of a launch and their records; my subclasses say what their agent reads and writes.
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

{ #category : 'views' }
GtLCodingAgentKind >> inspectableSetupFor: aSpec in: aWorkbench [
	"What a work session's Overview and header open for my setup."

	^ setup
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
GtLCodingAgentKind >> shellPrefix [
	^ setup
		ifNil: [ '' ]
		ifNotNil: [ setup shellPrefixWith: self environmentEntries ]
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

{ #category : 'printing' }
GtLCodingAgentKind >> summaryText [
	^ self label , ' · ' , (self setupTypeTextIn: nil) , ' · '
		, (self settings summaryTextBesideSetup: self setup)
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
