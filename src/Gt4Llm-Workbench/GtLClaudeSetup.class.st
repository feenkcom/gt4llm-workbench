"
I am how Claude Code runs for a work session: which Claude folder it uses and, by my subclass, which Claude settings the workbench writes for the session.

The Claude folder ({{gtMethod:GtLClaudeSetup>>#claudeFolder}}) is passed as CLAUDE_CONFIG_DIR and holds Claude Code's login, user settings and transcripts. Nil is Claude's default, ~/.claude of the agent's HOME, which sets no variable; {{gtClass:GtLClaudeFolder}} has the rules of a folder as a person types it. The folder is chosen apart from the settings: a switch to another subclass keeps it.

My subclass is the Claude settings type: {{gtClass:GtLNoSettingsClaudeSetup}} (None, the default) writes nothing, {{gtClass:GtLBedrockClaudeSetup}} writes the Bedrock keys, and a client adds its own subclass. A subclass decides:
- {{gtMethod:GtLClaudeSetup>>#settingsEntries}}: the keys written into the agent folder's .claude/settings.local.json
- addVariablesTo: and {{gtMethod:GtLClaudeSetup>>#removedVariableNames}}: the variables set for Claude Code and those it must not inherit
- notesIn:folder: and {{gtMethod:GtLClaudeSetup>>#problemsIn:folder:}}: what the form notes or refuses for a workbench and an agent folder

{{gtMethod:GtLClaudeSetup>>#claudeFolderIn:home:}} and {{gtMethod:GtLClaudeSetup>>#trustFileIn:home:}} name the folder and the .claude.json Claude Code uses once the agent's environment is resolved. My Setup view says what Claude Code gets from me alone, {{gtClass:GtLResolvedClaudeSetup}} the same for one work session; my Models view lists the {{gtClass:GtLClaudeModelChoice}}s the form offers.
"
Class {
	#name : 'GtLClaudeSetup',
	#superclass : 'GtLAgentSetup',
	#instVars : [
		'claudeFolder'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'accessing' }
GtLClaudeSetup class >> agentKindClass [
	^ GtLClaudeCodeAgentKind
]

{ #category : 'variables' }
GtLClaudeSetup class >> bedrockVariableNames [
	"What Claude Code reads to reach Bedrock: a setup that does not use Bedrock may remove them (as the example GtLExampleGatewayClaudeSetup does), so a user's shell profile cannot bring them back."

	^ #('CLAUDE_CODE_USE_BEDROCK' 'AWS_PROFILE' 'AWS_REGION' 'AWS_BEARER_TOKEN_BEDROCK' 'ANTHROPIC_BEDROCK_BASE_URL')
		, (self modelFamilies collect: [ :each | self modelVariableFor: each ])
]

{ #category : 'testing' }
GtLClaudeSetup class >> isAbstract [
	^ self == GtLClaudeSetup
]

{ #category : 'persistence' }
GtLClaudeSetup class >> jsonRole [
	^ #claudeSetup
]

{ #category : 'models' }
GtLClaudeSetup class >> modelFamilies [
	"The model aliases Claude Code maps to an id through ANTHROPIC_DEFAULT_<FAMILY>_MODEL."

	^ #('opus' 'sonnet' 'haiku' 'fable')
]

{ #category : 'models' }
GtLClaudeSetup class >> modelVariableFor: aFamily [
	^ 'ANTHROPIC_DEFAULT_' , aFamily asUppercase , '_MODEL'
]

{ #category : 'environment' }
GtLClaudeSetup >> addVariablesTo: anAgentEnvironment [
	claudeFolder
		ifNotNil: [ anAgentEnvironment at: 'CLAUDE_CONFIG_DIR' literal: claudeFolder ]
]

{ #category : 'accessing' }
GtLClaudeSetup >> claudeFolder [
	^ claudeFolder
]

{ #category : 'accessing' }
GtLClaudeSetup >> claudeFolder: aPathOrNil [
	claudeFolder := self trimmedPathOf: aPathOrNil
]

{ #category : 'data locations' }
GtLClaudeSetup >> claudeFolderIn: aResolvedEnvironment home: aHome [
	"The resolved environment has my folder as CLAUDE_CONFIG_DIR, or one the agent environment sets; else Claude Code's default."

	^ (aResolvedEnvironment at: 'CLAUDE_CONFIG_DIR' ifAbsent: [ nil ])
		ifNil: [ GtLClaudeFolder defaultDirectoryIn: aHome ]
		ifNotNil: [ :aPath | aHome fileSystem referenceTo: aPath ]
]

{ #category : 'validating' }
GtLClaudeSetup >> claudeFolderNotesForHome: aHome in: aWorkbench [
	^ (self onboardingNoteForHome: aHome in: aWorkbench)
		ifNil: [ #() ]
		ifNotNil: [ :aNote | {aNote} ]
]

{ #category : 'models' }
GtLClaudeSetup >> defaultModelAlias [
	^ 'opus'
]

{ #category : 'accessing' }
GtLClaudeSetup >> folderNoun [
	^ 'the Claude folder'
]

{ #category : 'accessing' }
GtLClaudeSetup >> folderPath [
	^ claudeFolder
]

{ #category : 'views' }
GtLClaudeSetup >> folderRowsIn: aResolvedEnvironmentOrNil home: aHomeOrNil [
	"Resolved, the folder row says which HOME ~ is: the agent's environment may set its own, a profile's for instance."

	| aFolder aFolderText theOrigins |
	aResolvedEnvironmentOrNil
		ifNil: [ ^ {{'Claude folder'.
					claudeFolder ifNil: [ '~/.claude (Claude''s default)' ].
					claudeFolder}.
				{'Trust file'.
					claudeFolder
						ifNil: [ '~/.claude.json' ]
						ifNotNil: [ claudeFolder , '/.claude.json' ].
					nil}} ].
	aFolder := self claudeFolderIn: aResolvedEnvironmentOrNil home: aHomeOrNil.
	aFolderText := GtLClaudeFolder textOf: aFolder in: aHomeOrNil.
	theOrigins := OrderedCollection new.
	(aResolvedEnvironmentOrNil includesKey: 'CLAUDE_CONFIG_DIR')
		ifTrue: [ claudeFolder ifNil: [ theOrigins add: 'the profile''s' ] ]
		ifFalse: [ theOrigins add: 'Claude''s default' ].
	(aFolderText beginsWith: '~')
		ifTrue: [ theOrigins add: '~ is ' , aHomeOrNil fullName ].
	^ {{'Claude folder'.
			aFolderText
				, (theOrigins ifEmpty: [ '' ] ifNotEmpty: [ ' (' , ('; ' join: theOrigins) , ')' ]).
			aFolder}.
		{'Trust file'.
			GtLClaudeFolder
				textOf: (self trustFileIn: aResolvedEnvironmentOrNil home: aHomeOrNil)
				in: aHomeOrNil.
			self trustFileIn: aResolvedEnvironmentOrNil home: aHomeOrNil}}
]

{ #category : 'printing' }
GtLClaudeSetup >> folderSummaryText [
	^ claudeFolder
		ifNil: [ 'Claude''s default folder' ]
		ifNotNil: [ 'folder ' , claudeFolder ]
]

{ #category : 'views' }
GtLClaudeSetup >> gtModelsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Models';
		priority: 10;
		question: 'Which models does the New session form offer for this setup, and what context window does each have by default?';
		items: [ self modelChoices ];
		column: 'Model'
			text: [ :each | each label ]
			width: 110;
		column: 'Passed as'
			text: [ :each | 
				each value
					ifNil: [ '(no --model: ' , self defaultModelAlias , ' or the provider''s default)' ] ];
		column: 'Default window'
			text: [ :each | each defaultContextWindow printString ]
			width: 110;
		column: 'Ultracode'
			text: [ :each | each supportsUltracode ifTrue: [ 'known' ] ifFalse: [ 'not known' ] ]
			width: 90
]

{ #category : 'views' }
GtLClaudeSetup >> gtSetupFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Setup';
		priority: 5;
		question: 'What does Claude Code get from this setup: which Claude folder, which Claude settings the workbench writes into the agent folder, and which variables are set, inherited or removed?';
		items: [ self setupRowsIn: nil home: nil ];
		column: 'Part'
			text: [ :each | each first ]
			width: 185;
		column: 'Value' text: [ :each | each second ];
		send: [ :each | each third ifNil: [ each second ] ]
]

{ #category : 'testing' }
GtLClaudeSetup >> isWithoutSessionSettings [
	"Whether I write nothing for the session and have nothing to fill in, so the form needs no part for me when I am all it offers."

	^ false
]

{ #category : 'environment' }
GtLClaudeSetup >> literalEntries [
	| anEnvironment |
	anEnvironment := GtLAgentEnvironmentVariables new.
	self addVariablesTo: anEnvironment.
	^ (anEnvironment variables associations
		select: [ :each | (each value at: 'source') = 'literal' ])
		collect: [ :each | each key -> (each value at: 'value') ]
]

{ #category : 'login' }
GtLClaudeSetup >> loginFor: aSpec in: aWorkbench [
	"Into the Claude folder the Claude Code of aSpec runs with."

	^ GtLClaudeLogin workbench: aWorkbench spec: aSpec
]

{ #category : 'models' }
GtLClaudeSetup >> modelChoiceFor: aModelIdOrAlias [
	"The choice of the alias itself first, else the first whose alias the model id names: opusplan is its own choice, not opus's. Nil for a model none names."

	| theChoices |
	theChoices := self modelChoices.
	^ theChoices
		detect: [ :each | each isNamedBy: aModelIdOrAlias ]
		ifNone: [ theChoices detect: [ :each | each matches: aModelIdOrAlias ] ifNone: [ nil ] ]
]

{ #category : 'models' }
GtLClaudeSetup >> modelChoices [
	"The same aliases for every setup; the context windows are editable data, used only to estimate the context of a Terminal run. Opus, the default model alias, runs with a 1M window by default (measured through ACP for claude-opus-5-5 on Bedrock)."

	^ {GtLClaudeModelChoice
			value: nil
			label: 'Default'
			defaultContextWindow: 1000000
			supportsUltracode: false.
		GtLClaudeModelChoice
			value: 'opus'
			label: 'opus'
			defaultContextWindow: 1000000
			supportsUltracode: true.
		GtLClaudeModelChoice
			value: 'sonnet'
			label: 'sonnet'
			defaultContextWindow: 200000
			supportsUltracode: false.
		GtLClaudeModelChoice
			value: 'haiku'
			label: 'haiku'
			defaultContextWindow: 200000
			supportsUltracode: false.
		GtLClaudeModelChoice
			value: 'fable'
			label: 'fable'
			defaultContextWindow: 200000
			supportsUltracode: false.
		GtLClaudeModelChoice
			value: 'opusplan'
			label: 'opusplan'
			defaultContextWindow: 200000
			supportsUltracode: true}
]

{ #category : 'form' }
GtLClaudeSetup >> newFormElementOn: aForm [
	"The element of the values I need in the New session form, under the choice of the Claude settings written for the session (a GtLRequestFieldElement), or nil when I need none."

	^ nil
]

{ #category : 'validating' }
GtLClaudeSetup >> notesIn: aWorkbench [
	^ #()
]

{ #category : 'validating' }
GtLClaudeSetup >> notesIn: aWorkbench folder: anAgentFolderOrNil [
	^ self notesIn: aWorkbench
]

{ #category : 'validating' }
GtLClaudeSetup >> onboardingNoteForHome: aHome in: aWorkbench [
	"A folder chosen as CLAUDE_CONFIG_DIR keeps the login and the first-run onboarding of Claude Code in its .claude.json: until the onboarding is done (GtLClaudeFolder>>#hasCompletedOnboarding), Claude Code in a Terminal stops at it, while a run through ACP does not. aHome is the HOME of the agent, against which the note abbreviates the folder. While the workbench image's login token logs Claude Code in, the folder needs no login (offersLoginIn:). Nil when there is nothing to say."

	| aFolder |
	(claudeFolder notNil and: [ GtLHost current isAbsolutePath: claudeFolder ])
		ifFalse: [ ^ nil ].
	aFolder := GtLClaudeFolder on: (aHome fileSystem referenceTo: claudeFolder).
	aFolder hasCompletedOnboarding ifTrue: [ ^ nil ].
	^ 'the Claude folder ' , (aFolder textIn: aHome)
		, (aFolder directory exists
				ifTrue: [ aFolder hasLogin
						ifTrue: [ ' has not been through Claude Code''s first-run onboarding yet' ]
						ifFalse: [ ' has no login yet' ] ]
				ifFalse: [ ' does not exist yet' ]) , ': '
		, ((self offersLoginIn: aWorkbench)
				ifTrue: [ 'log in first (Log in…)' ]
				ifFalse: [ 'run Claude Code with it once first' ])
		, ', or Claude Code in a Terminal stops at its first-run onboarding'
]

{ #category : 'accessing' }
GtLClaudeSetup >> originNoun [
	^ 'Claude settings type'
]

{ #category : 'validating' }
GtLClaudeSetup >> problemsIn: aWorkbench folder: anAgentFolderOrNil [
	"What keeps a work session of the workbench, in anAgentFolderOrNil when it exists already, from running with me; problemsFor: checks my values alone."

	^ #()
]

{ #category : 'converting' }
GtLClaudeSetup >> readSpecParameters: aDictionary [
	claudeFolder := aDictionary at: 'configDirectory' ifAbsent: [ nil ]
]

{ #category : 'environment' }
GtLClaudeSetup >> removedVariableNames [
	^ #()
]

{ #category : 'settings files' }
GtLClaudeSetup >> settingsEntries [
	"The keys I write into the agent folder's Claude settings: none unless the provider is configured there."

	^ #()
]

{ #category : 'settings files' }
GtLClaudeSetup >> settingsEntryAt: theKeys value: aValue [
	^ GtLClaudeSettingsEntry
		inFile: self settingsFile
		keys: theKeys
		value: aValue
		from: self originLabel
]

{ #category : 'settings files' }
GtLClaudeSetup >> settingsFile [
	^ GtLClaudeSettingsEntry localFile
]

{ #category : 'views' }
GtLClaudeSetup >> setupRowsIn: aResolvedEnvironmentOrNil home: aHomeOrNil [
	"Part, value, object. With the environment an agent of a work session is resolved with and its HOME, the Claude folder and the trust file are those Claude Code uses; without, those I set alone. An empty part says none."

	| anEnvironment |
	anEnvironment := GtLAgentEnvironmentVariables new.
	self addVariablesTo: anEnvironment.
	^ {{GtLClaudeCodeAgentKind setupTypeNoun capitalized.
			self typeLabel.
			self}} , (self folderRowsIn: aResolvedEnvironmentOrNil home: aHomeOrNil)
		, {{'Settings written'.
					self settingsEntries
						ifEmpty: [ 'none: the folders'' own settings decide' ]
						ifNotEmpty: [ :theEntries | 
							(', '
								join: (theEntries collect: [ :each | each keyText , '=' , each valueText ]))
								, ' in ' , self settingsFile ].
					self settingsEntries}.
				{'Variables set'.
					self literalEntries
						ifEmpty: [ 'none' ]
						ifNotEmpty: [ :theEntries | ', ' join: (theEntries collect: [ :each | each key ]) ].
					self literalEntries}.
				{'Inherited'.
					(anEnvironment variables associations
						select: [ :each | (each value at: 'source') = 'inherited' ]
						thenCollect: [ :each | each key ])
						ifEmpty: [ 'the agent''s environment but the removed ones' ]
						ifNotEmpty: [ :theNames | ', ' join: theNames ].
					anEnvironment}.
				{'Removed'.
					self removedVariableNames
						ifEmpty: [ 'none: inherited ones still reach it' ]
						ifNotEmpty: [ :theNames | ', ' join: theNames ].
					self removedVariableNames}}
]

{ #category : 'environment' }
GtLClaudeSetup >> shellPrefixWith: theEntries in: aShell [
	"What runs Claude Code outside a wrapper (a resume line, a login): my names removed, my literals and theEntries set. Empty when there is nothing to change."

	^ aShell
		envPrefixOf: self literalEntries , theEntries asArray
		removing: self removedVariableNames
]

{ #category : 'settings files' }
GtLClaudeSetup >> switchSettingsEntryAt: theKeys on: aBoolean [
	"A required on/off key, such as the provider switch: '1' or '0', and any spelling Claude Code reads alike agrees."

	^ (self
		settingsEntryAt: theKeys
		value: (aBoolean ifTrue: [ '1' ] ifFalse: [ '0' ]))
		beRequired;
		beSwitch;
		yourself
]

{ #category : 'data locations' }
GtLClaudeSetup >> trustFileIn: aResolvedEnvironment home: aHome [
	"Claude Code keeps its .claude.json inside CLAUDE_CONFIG_DIR when that is set, as my folder or by the agent environment; else in the home."

	^ (aResolvedEnvironment at: 'CLAUDE_CONFIG_DIR' ifAbsent: [ nil ])
		ifNil: [ aHome / '.claude.json' ]
		ifNotNil: [ :aPath | (aHome fileSystem referenceTo: aPath) / '.claude.json' ]
]

{ #category : 'accessing' }
GtLClaudeSetup >> typeLabel [
	"The name of my Claude settings type, as the Setup view's first row shows it."

	^ self shortLabel
]

{ #category : 'testing' }
GtLClaudeSetup >> usesAws [
	^ false
]

{ #category : 'converting' }
GtLClaudeSetup >> writeSpecParametersTo: aDictionary [
	aDictionary at: 'configDirectory' put: claudeFolder
]

{ #category : 'testing' }
GtLClaudeSetup >> writesBedrockSettings [
	^ false
]
