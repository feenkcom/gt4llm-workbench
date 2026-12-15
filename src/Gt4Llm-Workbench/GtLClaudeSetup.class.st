"
I am how Claude Code runs for a work session: its Claude folder (configDirectory, nil for Claude's default, which needs no CLAUDE_CONFIG_DIR; GtLClaudeFolder has the rules of a typed folder) and, by my subclass, the Claude settings for the session that the workbench writes: none (GtLNoSettingsClaudeSetup, the default), Bedrock, or a client's. I give the keys the agent folder's Claude settings files get (settingsEntries), add the variables the agent needs, name those it must not inherit, and say where the Claude folder and its trust file are. I take what I lack from the workbench (completeIn:); the workbench offers the subclasses its setting claudeSignInTypes names.
"
Class {
	#name : 'GtLClaudeSetup',
	#superclass : 'GtLWorkbenchStrategy',
	#instVars : [
		'configDirectory'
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
	"What Claude Code reads to reach Bedrock: a setup without Bedrock removes them, so a user's shell profile cannot bring them back."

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

{ #category : 'sign-in types' }
GtLClaudeSetup class >> offerSettingName [
	"How settings.json names me in the setting claudeSignInTypes."

	^ self new formChoice asString
]

{ #category : 'sign-in types' }
GtLClaudeSetup class >> signInTypeAliases [
	"The other names that still mean me in the setting claudeSignInTypes and in the choice edits: my JSON type and my older JSON types."

	^ {self jsonType} , self jsonTypeAliases collect: [ :each | each asSymbol ]
]

{ #category : 'environment' }
GtLClaudeSetup >> addVariablesTo: anAgentEnvironment [
	configDirectory
		ifNotNil: [ anAgentEnvironment at: 'CLAUDE_CONFIG_DIR' literal: configDirectory ]
]

{ #category : 'validating' }
GtLClaudeSetup >> claudeFolderNotesForHome: aHome [
	"A folder chosen as CLAUDE_CONFIG_DIR keeps the login and onboarding of Claude Code in its .claude.json: without one Claude Code stops at its first-run onboarding. aHome is the HOME of the agent, against which the note abbreviates the folder."

	| aFolder |
	(configDirectory notNil and: [ configDirectory beginsWith: '/' ])
		ifFalse: [ ^ #() ].
	aFolder := GtLClaudeFolder on: (aHome fileSystem referenceTo: configDirectory).
	aFolder hasLogin ifTrue: [ ^ #() ].
	^ {'the Claude folder ' , (aFolder textIn: aHome)
			, (aFolder directory exists
					ifTrue: [ ' has no login yet' ]
					ifFalse: [ ' does not exist yet' ]) , ': '
			, (self offersLogin
					ifTrue: [ 'log in first (Log in…)' ]
					ifFalse: [ 'run Claude Code with it once first' ])
			, ', or Claude Code stops at its first-run onboarding'}
]

{ #category : 'initialization' }
GtLClaudeSetup >> completeIn: aWorkbench [
	"A setup takes what it needs from the workbench that creates the work session unless it has it, such as Bedrock's values. Not the Claude folder: the workbench's claudeFolder is applied once, when a request's Claude Code gets its first setup (GtLClaudeCodeAgentKind>>#newSetupIn:environment:)."

	
]

{ #category : 'accessing' }
GtLClaudeSetup >> configDirectory [
	^ configDirectory
]

{ #category : 'accessing' }
GtLClaudeSetup >> configDirectory: aPathOrNil [
	configDirectory := (aPathOrNil isNil or: [ aPathOrNil trimBoth isEmpty ])
			ifFalse: [ aPathOrNil trimBoth ]
]

{ #category : 'data locations' }
GtLClaudeSetup >> configDirectoryIn: aResolvedEnvironment home: aHome [
	"The resolved environment has my folder as CLAUDE_CONFIG_DIR, or one the agent environment sets; else Claude Code's default."

	^ (aResolvedEnvironment at: 'CLAUDE_CONFIG_DIR' ifAbsent: [ nil ])
		ifNil: [ GtLClaudeFolder defaultDirectoryIn: aHome ]
		ifNotNil: [ :aPath | aHome fileSystem referenceTo: aPath ]
]

{ #category : 'models' }
GtLClaudeSetup >> defaultModelAlias [
	^ 'opus'
]

{ #category : 'views' }
GtLClaudeSetup >> folderRowsIn: aResolvedEnvironmentOrNil home: aHomeOrNil [
	"Resolved, the folder row says which HOME ~ is: the agent's environment may set its own, a profile's for instance."

	| aFolder aFolderText theOrigins |
	aResolvedEnvironmentOrNil
		ifNil: [ ^ {{'Claude folder'.
					configDirectory ifNil: [ '~/.claude (Claude''s default)' ].
					configDirectory}.
				{'Trust file'.
					configDirectory
						ifNil: [ '~/.claude.json' ]
						ifNotNil: [ configDirectory , '/.claude.json' ].
					nil}} ].
	aFolder := self configDirectoryIn: aResolvedEnvironmentOrNil home: aHomeOrNil.
	aFolderText := GtLClaudeFolder textOf: aFolder in: aHomeOrNil.
	theOrigins := OrderedCollection new.
	(aResolvedEnvironmentOrNil includesKey: 'CLAUDE_CONFIG_DIR')
		ifTrue: [ configDirectory ifNil: [ theOrigins add: 'the profile''s' ] ]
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

{ #category : 'accessing' }
GtLClaudeSetup >> formChoice [
	^ self subclassResponsibility
]

{ #category : 'printing' }
GtLClaudeSetup >> formSummary [
	"How the Claude Code section sums me up."

	^ self shortLabel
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
GtLClaudeSetup >> hasRelativeFolder [
	"A typed folder the rules keep as typed: not absolute, so refused."

	^ configDirectory notNil and: [ (configDirectory beginsWith: '/') not ]
]

{ #category : 'testing' }
GtLClaudeSetup >> isWithoutSessionSettings [
	"Whether I write nothing for the session and have nothing to fill in, so the form needs no part for me when I am all it offers."

	^ false
]

{ #category : 'accessing' }
GtLClaudeSetup >> label [
	^ self class formLabel
]

{ #category : 'environment' }
GtLClaudeSetup >> literalEntries [
	| anEnvironment |
	anEnvironment := GtLAgentEnvironment new.
	self addVariablesTo: anEnvironment.
	^ (anEnvironment variables associations
		select: [ :each | (each value at: 'source') = 'literal' ])
		collect: [ :each | each key -> (each value at: 'value') ]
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

{ #category : 'validating' }
GtLClaudeSetup >> notesIn: aWorkbench [
	^ #()
]

{ #category : 'validating' }
GtLClaudeSetup >> notesIn: aWorkbench folder: anAgentFolderOrNil [
	^ self notesIn: aWorkbench
]

{ #category : 'testing' }
GtLClaudeSetup >> offersLogin [
	^ false
]

{ #category : 'accessing' }
GtLClaudeSetup >> originLabel [
	^ 'Claude setup (' , self shortLabel , ')'
]

{ #category : 'validating' }
GtLClaudeSetup >> problemsFor: aContext [
	self hasRelativeFolder
		ifTrue: [ ^ {'the Claude folder must be an absolute path: ' , configDirectory} ].
	^ #()
]

{ #category : 'validating' }
GtLClaudeSetup >> problemsIn: aWorkbench folder: anAgentFolderOrNil [
	"What keeps a work session of the workbench, in anAgentFolderOrNil when it exists already, from running with me; problemsFor: checks my values alone."

	^ #()
]

{ #category : 'converting' }
GtLClaudeSetup >> readSpecParameters: aDictionary [
	configDirectory := aDictionary at: 'configDirectory' ifAbsent: [ nil ]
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
	anEnvironment := GtLAgentEnvironment new.
	self addVariablesTo: anEnvironment.
	^ {{GtLClaudeCodeAgentKind signInTypeNoun capitalized.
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
GtLClaudeSetup >> shellPrefixWith: theEntries [
	"What runs Claude Code outside a wrapper (a resume line, a login): env removes my names and sets my literals and theEntries. Empty when there is nothing to change."

	| theRemoved theLiterals |
	theRemoved := self removedVariableNames.
	theLiterals := self literalEntries , theEntries asArray.
	(theRemoved isEmpty and: [ theLiterals isEmpty ]) ifTrue: [ ^ '' ].
	^ String
		streamContents: [ :aStream | 
			aStream nextPutAll: 'env'.
			theRemoved
				do: [ :each | 
					aStream
						nextPutAll: ' -u ';
						nextPutAll: each ].
			theLiterals
				do: [ :each | 
					aStream
						space;
						nextPutAll: each key;
						nextPut: $=;
						nextPutAll: (GtLCommand shellQuoted: each value) ].
			aStream space ]
]

{ #category : 'accessing' }
GtLClaudeSetup >> shortLabel [
	^ self subclassResponsibility
]

{ #category : 'printing' }
GtLClaudeSetup >> summaryText [
	^ self label
		, (configDirectory
				ifNil: [ ', Claude''s default folder' ]
				ifNotNil: [ ', folder ' , configDirectory ])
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
	aDictionary at: 'configDirectory' put: configDirectory
]

{ #category : 'testing' }
GtLClaudeSetup >> writesBedrockSettings [
	^ false
]
