"
I am the choices Claude Code starts with in a work session (model, effort, permission mode, language): the work session's own, passed at each launch, not a settings file of the agent folder.

They are the model, the context size (the model's default, 1M or 200K), the effort, ultracode, the permission mode ({{gtClass:GtLClaudePermissionMode}}, auto by default) and the language it answers in (English by default).

I turn them into what each launch path needs: flags and a --settings JSON for a Terminal launch ({{gtMethod:GtLClaudeCodeSettings>>#commandLineArgumentsFor:}}), request entries for ACP ({{gtMethod:GtLClaudeCodeSettings>>#acpRequestEntriesFor:}}), and environment entries (200K needs two variables). A setting at its default is not passed, except the permission mode and the language, which always are. My Settings view shows each setting, how it reaches Claude Code in each launch path, and whether it changes live through ACP.

The permission mode and the language can also be left to the agent folder's Claude settings (permissions.defaultMode, language), with the choice From the agent folder: nothing is passed for them then, and my record leaves out their keys ({{gtMethod:GtLClaudeCodeSettings>>#leaveToAgentFolder:}}). The header changes me as ACP configuration options ({{gtMethod:GtLClaudeCodeSettings>>#copyWithOption:value:}}).
"
Class {
	#name : 'GtLClaudeCodeSettings',
	#superclass : 'GtLAgentSettings',
	#instVars : [
		'contextSize',
		'effort',
		'ultracode',
		'permissionMode',
		'language',
		'fromAgentFolder'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'choices' }
GtLClaudeCodeSettings class >> agentFolderKeys [
	"The settings that can be left to the agent folder, with the key Claude Code reads for each in the folder's settings files."

	^ OrderedDictionary new
		at: 'permissionMode' put: #('permissions' 'defaultMode');
		at: 'language' put: #('language');
		yourself
]

{ #category : 'choices' }
GtLClaudeCodeSettings class >> contextSizeChoices [
	^ {#modelDefault -> 'Model default'.
		#extended -> '1M'.
		#standard -> '200K'}
]

{ #category : 'choices' }
GtLClaudeCodeSettings class >> effortChoices [
	^ #('low' 'medium' 'high' 'xhigh' 'max')
]

{ #category : 'choices' }
GtLClaudeCodeSettings class >> fromAgentFolder [
	"The choice, in the forms and in the header's options, that leaves a setting to the agent folder's Claude settings."

	^ 'fromAgentFolder'
]

{ #category : 'persistence' }
GtLClaudeCodeSettings class >> jsonRole [
	^ #claudeSettings
]

{ #category : 'choices' }
GtLClaudeCodeSettings class >> languageChoices [
	"The form's choices and the header's select; any other language can be typed."

	^ #('English' 'German' 'French' 'Spanish' 'Italian' 'Romanian' 'Japanese')
]

{ #category : 'acp' }
GtLClaudeCodeSettings >> acpModeId [
	^ self acpPermissionModeId
]

{ #category : 'converting' }
GtLClaudeCodeSettings >> acpPermissionModeId [
	^ self passed: 'permissionMode' value: [ self permissionMode acpId ]
]

{ #category : 'properties' }
GtLClaudeCodeSettings >> acpReadOnlyRowsIn: anAcpSessionProperties [
	^ anAcpSessionProperties claudeReadOnlyRowsFrom: self
]

{ #category : 'converting' }
GtLClaudeCodeSettings >> acpRequestEntriesFor: aSetup [
	"A setting left to the agent folder is nil: the agent image applies nothing for it, and the adapter reads the folder's settings."

	^ OrderedDictionary new
		at: 'model' put: (self modelArgumentFor: aSetup);
		at: 'effort' put: effort;
		at: 'ultracode' put: (self ultracode ifTrue: [ 'on' ] ifFalse: [ 'off' ]);
		at: 'permissionMode' put: self acpPermissionModeId;
		at: 'language' put: (self passed: 'language' value: [ self language ]);
		yourself
]

{ #category : 'testing' }
GtLClaudeCodeSettings >> actsWithoutAsking [
	^ self permissionMode neverAsks
]

{ #category : 'agent folder' }
GtLClaudeCodeSettings >> choiceOf: anId value: aBlock [
	"The setting's choice as the forms and the header's options show it."

	^ (self leavesToAgentFolder: anId)
		ifTrue: [ self class fromAgentFolder ]
		ifFalse: aBlock
]

{ #category : 'agent folder' }
GtLClaudeCodeSettings >> choose: anId value: aValue then: aBlock [
	"The from-the-agent-folder choice leaves the setting to the folder; another value is the workbench's, which aBlock sets."

	aValue = self class fromAgentFolder ifTrue: [ ^ self leaveToAgentFolder: anId ].
	aBlock value.
	self takeFromWorkbench: anId
]

{ #category : 'converting' }
GtLClaudeCodeSettings >> commandLineArgumentsFor: aSetup [
	"A setting left to the agent folder gets no flag, and --settings goes only when it has a key."

	| theArguments |
	theArguments := OrderedCollection new.
	(self modelArgumentFor: aSetup)
		ifNotNil: [ :aModel | 
			theArguments
				add: '--model';
				add: aModel ].
	effort
		ifNotNil: [ theArguments
				add: '--effort';
				add: effort ].
	(self passed: 'permissionMode' value: [ self permissionMode cliName ])
		ifNotNil: [ :aName | 
			theArguments
				add: '--permission-mode';
				add: aName ].
	self settingsDictionary
		ifNotEmpty: [ :aDictionary | 
			theArguments
				add: '--settings';
				add: (GtLCanonicalJson lineOf: aDictionary) ].
	^ theArguments asArray
]

{ #category : 'accessing' }
GtLClaudeCodeSettings >> contextSize [
	^ contextSize ifNil: [ #modelDefault ]
]

{ #category : 'accessing' }
GtLClaudeCodeSettings >> contextSize: aSymbol [
	contextSize := aSymbol ifNotNil: [ aSymbol asSymbol ]
]

{ #category : 'printing' }
GtLClaudeCodeSettings >> contextSizeLabel [
	^ (self class contextSizeChoices
		detect: [ :each | each key = self contextSize ]
		ifNone: [ self contextSize -> self contextSize asString ]) value
]

{ #category : 'accessing' }
GtLClaudeCodeSettings >> contextWindowFor: aModelChoiceOrNil [
	self contextSize = #extended ifTrue: [ ^ 1000000 ].
	self contextSize = #standard ifTrue: [ ^ 200000 ].
	^ aModelChoiceOrNil
		ifNil: [ 200000 ]
		ifNotNil: [ :aChoice | aChoice defaultContextWindow ]
]

{ #category : 'copying' }
GtLClaudeCodeSettings >> copyWithOption: anId value: aValue [
	"A change shaped like an ACP configuration option (the header's form): its id and value; the from-the-agent-folder choice of the mode or the language leaves it to the folder."

	| aCopy |
	aCopy := self copy.
	anId = 'model'
		ifTrue: [ ((aValue ifNil: [ '' ]) endsWith: '[1m]')
				ifTrue: [ aCopy
						model: (aValue allButLast: 4);
						contextSize: #extended ]
				ifFalse: [ aCopy model: aValue.
					aCopy contextSize = #extended ifTrue: [ aCopy contextSize: #modelDefault ] ] ].
	anId = 'effort'
		ifTrue: [ aCopy effort: (aValue = 'default' ifFalse: [ aValue ]) ].
	anId = 'ultracode'
		ifTrue: [ aCopy ultracode: (aValue = true or: [ aValue = 'on' ]) ].
	anId = 'mode'
		ifTrue: [ aCopy
				choose: 'permissionMode'
				value: aValue
				then: [ aCopy
						permissionMode: ((GtLClaudePermissionMode fromAcpId: aValue)
								ifNil: [ GtLClaudePermissionMode fromKey: aValue ]) ] ].
	anId = 'context' ifTrue: [ aCopy contextSize: aValue ].
	anId = 'language'
		ifTrue: [ aCopy
				choose: 'language'
				value: aValue
				then: [ aCopy language: aValue ] ].
	^ aCopy
]

{ #category : 'accessing' }
GtLClaudeCodeSettings >> effort [
	^ effort
]

{ #category : 'accessing' }
GtLClaudeCodeSettings >> effort: aStringOrNil [
	effort := (aStringOrNil isNil or: [ aStringOrNil isEmpty ])
			ifFalse: [ aStringOrNil ]
]

{ #category : 'converting' }
GtLClaudeCodeSettings >> environmentEntries [
	"200K needs both: Claude Code keeps a window over 200K on models that have it unless the auto-compact window is set too."

	self contextSize = #standard ifFalse: [ ^ #() ].
	^ {'CLAUDE_CODE_DISABLE_1M_CONTEXT' -> '1'.
		'CLAUDE_CODE_AUTO_COMPACT_WINDOW' -> '200000'}
]

{ #category : 'agent folder' }
GtLClaudeCodeSettings >> fromAgentFolder [
	"The ids of the settings the workbench leaves to the agent folder's Claude settings (agentFolderKeys): it passes nothing for them."

	^ fromAgentFolder ifNil: [ #() ]
]

{ #category : 'views' }
GtLClaudeCodeSettings >> gtSettingsFor: aView [
	<gtView>
	^ self settingsViewIn: aView rows: [ self settingRows ]
]

{ #category : 'accessing' }
GtLClaudeCodeSettings >> label [
	^ 'Claude Code settings: ' , self summaryText
]

{ #category : 'accessing' }
GtLClaudeCodeSettings >> language [
	^ language ifNil: [ 'English' ]
]

{ #category : 'accessing' }
GtLClaudeCodeSettings >> language: aString [
	language := aString ifNotNil: [ aString trimBoth ].
	self takeFromWorkbench: 'language'
]

{ #category : 'agent folder' }
GtLClaudeCodeSettings >> leaveToAgentFolder: anId [
	(self leavesToAgentFolder: anId)
		ifFalse: [ fromAgentFolder := self fromAgentFolder copyWith: anId ]
]

{ #category : 'agent folder' }
GtLClaudeCodeSettings >> leavesToAgentFolder: anId [
	^ self fromAgentFolder includes: anId
]

{ #category : 'properties' }
GtLClaudeCodeSettings >> liveOptionIds [
	^ #('model' 'effort' 'ultracode' 'mode')
]

{ #category : 'properties' }
GtLClaudeCodeSettings >> livePairsIn: anAcpSessionProperties [
	^ anAcpSessionProperties claudeLivePairsFrom: self
]

{ #category : 'converting' }
GtLClaudeCodeSettings >> modelArgumentFor: aSetup [
	"The 1M window is asked for with the [1m] suffix, on the setup's default model when none is chosen; 200K takes the suffix away, since the environment entries then enforce it."

	| aModel |
	aModel := model.
	self contextSize = #extended
		ifTrue: [ aModel := aModel ifNil: [ aSetup defaultModelAlias ].
			^ (aModel endsWith: '[1m]') ifTrue: [ aModel ] ifFalse: [ aModel , '[1m]' ] ].
	(self contextSize = #standard
		and: [ aModel notNil and: [ aModel endsWith: '[1m]' ] ])
		ifTrue: [ ^ aModel allButLast: 4 ].
	^ aModel
]

{ #category : 'validating' }
GtLClaudeCodeSettings >> notesFor: aSetup [
	^ self ultracodeNotesFor: aSetup
]

{ #category : 'agent folder' }
GtLClaudeCodeSettings >> passed: anId value: aBlock [
	"What a launch passes for the setting: nothing when it is left to the agent folder."

	^ (self leavesToAgentFolder: anId) ifTrue: [ nil ] ifFalse: aBlock
]

{ #category : 'accessing' }
GtLClaudeCodeSettings >> permissionMode [
	^ permissionMode ifNil: [ GtLClaudePermissionMode auto ]
]

{ #category : 'accessing' }
GtLClaudeCodeSettings >> permissionMode: aPermissionMode [
	permissionMode := aPermissionMode.
	self takeFromWorkbench: 'permissionMode'
]

{ #category : 'validating' }
GtLClaudeCodeSettings >> problemsFor: aContext [
	| theProblems |
	theProblems := OrderedCollection new.
	((self leavesToAgentFolder: 'language') not and: [ self language isEmpty ])
		ifTrue: [ theProblems
				add: 'the language Claude Code answers in is empty: choose one or type it' ].
	self permissionMode isKnown
		ifFalse: [ theProblems
				add: 'the permission mode ' , self permissionMode key printString
						, ' is unknown: choose one' ].
	(effort notNil and: [ (self class effortChoices includes: effort) not ])
		ifTrue: [ theProblems
				add: 'the effort ' , effort printString , ' is unknown: choose one of '
						, (', ' join: self class effortChoices) ].
	((self class contextSizeChoices collect: [ :each | each key ])
		includes: self contextSize)
		ifFalse: [ theProblems
				add: 'the context size ' , self contextSize printString , ' is unknown' ].
	^ theProblems asArray
]

{ #category : 'converting' }
GtLClaudeCodeSettings >> readSpecParameters: aDictionary [
	"Missing keys take the defaults: auto, English and the model's own window. The settings left to the agent folder are listed in fromAgentFolder, and their own keys are absent."

	model := aDictionary at: 'model' ifAbsent: [ nil ].
	contextSize := (aDictionary at: 'contextSize' ifAbsent: [ nil ])
			ifNotNil: [ :aString | aString asSymbol ].
	effort := aDictionary at: 'effort' ifAbsent: [ nil ].
	ultracode := aDictionary at: 'ultracode' ifAbsent: [ nil ].
	permissionMode := (aDictionary at: 'permissionMode' ifAbsent: [ nil ])
			ifNotNil: [ :aKey | GtLClaudePermissionMode fromKey: aKey ].
	language := aDictionary at: 'language' ifAbsent: [ nil ].
	fromAgentFolder := (aDictionary at: 'fromAgentFolder' ifAbsent: [ nil ])
			ifNotNil: [ :theIds | theIds asArray ]
]

{ #category : 'views' }
GtLClaudeCodeSettings >> row: aLabel of: anId value: aBlock when: aWhen [
	"A row of settingRows: the value, the Terminal and the ACP spelling from aBlock, or the folder's key when the setting is left to the agent folder."

	| theCells |
	theCells := self passed: anId value: aBlock.
	theCells
		ifNil: [ | aKeyText |
			aKeyText := '.' join: (self class agentFolderKeys at: anId).
			theCells := {'From the agent folder'.
					'nothing: the folder''s ' , aKeyText.
					'nothing: the folder''s ' , aKeyText} ].
	^ {aLabel} , theCells , {aWhen}
]

{ #category : 'properties' }
GtLClaudeCodeSettings >> sessionOptionsIn: anAgentSessionProperties [
	"Shaped as ACP configuration options, so gt4llm's form edits them; the values are those copyWithOption:value: takes, the mode and the language can be left to the agent folder."

	| aFolderChoice |
	aFolderChoice := self class fromAgentFolder -> 'From the agent folder'.
	^ {anAgentSessionProperties
			select: 'model'
			name: 'Model'
			value: (self model ifNil: [ '' ])
			choices: (anAgentSessionProperties setup modelChoices
					collect: [ :each | (each value ifNil: [ '' ]) -> each label ]).
		anAgentSessionProperties
			select: 'effort'
			name: 'Effort'
			value: (self effort ifNil: [ 'default' ])
			choices: {'default' -> 'Default'}
					, (self class effortChoices collect: [ :each | each -> each ]).
		anAgentSessionProperties
			select: 'context'
			name: 'Context'
			value: self contextSize asString
			choices: (self class contextSizeChoices
					collect: [ :each | each key asString -> each value ]).
		Dictionary new
			at: 'id' put: 'ultracode';
			at: 'name' put: 'Ultracode';
			at: 'type' put: 'boolean';
			at: 'currentValue' put: self ultracode;
			yourself.
		anAgentSessionProperties
			select: 'mode'
			name: 'Mode'
			value: (self choiceOf: 'permissionMode' value: [ self permissionMode acpId ])
			choices: (GtLClaudePermissionMode formChoices
					collect: [ :each | each acpId -> each label ]) , {aFolderChoice}.
		anAgentSessionProperties
			select: 'language'
			name: 'Language'
			value: (self choiceOf: 'language' value: [ self language ])
			choices: (self class languageChoices collect: [ :each | each -> each ])
					, {aFolderChoice}}
]

{ #category : 'properties' }
GtLClaudeCodeSettings >> sessionPairsIn: anAgentSessionProperties next: aNextSettingsOrNil [
	"Model, effort, mode and language, with the next run's value where aNextSettingsOrNil differs, then the setup."

	| aSetup aPair |
	aSetup := anAgentSessionProperties setup.
	aPair := [ :aKey :aLabel :aBlock | 
		anAgentSessionProperties
			pairOf: aKey
			label: aLabel
			from: self
			next: aNextSettingsOrNil
			value: aBlock ].
	^ {aPair
			value: #model
			value: 'Model'
			value: [ :each | (each modelArgumentFor: aSetup) ifNil: [ 'default' ] ].
		aPair
			value: #effort
			value: 'Effort'
			value: [ :each | each effort ifNil: [ 'default' ] ].
		aPair
			value: #mode
			value: 'Permission mode'
			value: [ :each | 
				(each passed: 'permissionMode' value: [ each permissionMode shortLabel ])
					ifNil: [ anAgentSessionProperties fromAgentFolderTextOf: 'permissionMode' ] ].
		aPair
			value: #language
			value: 'Language'
			value: [ :each | 
				(each passed: 'language' value: [ each language ])
					ifNil: [ anAgentSessionProperties fromAgentFolderTextOf: 'language' ] ].
		anAgentSessionProperties setupProperty}
]

{ #category : 'views' }
GtLClaudeCodeSettings >> settingRows [
	^ {{'Model'.
			model ifNil: [ 'the setup''s default' ].
			'--model'.
			'model, set when the session starts'.
			'ACP: live'}.
		{'Context size'.
			self contextSizeLabel.
			'1M: [1m] after the model; 200K: CLAUDE_CODE_DISABLE_1M_CONTEXT and CLAUDE_CODE_AUTO_COMPACT_WINDOW'.
			'1M: [1m] after the model'.
			'ACP: in the model'}.
		{'Effort'.
			effort ifNil: [ 'default' ].
			'--effort'.
			'effort option, set after the session exists'.
			'ACP: live'}.
		{'Ultracode'.
			self ultracode ifTrue: [ 'on' ] ifFalse: [ 'off' ].
			'--settings {"ultracode": true}'.
			'ultracode option (on/off), when the adapter offers it'.
			'ACP: live'}.
		self
			row: 'Permission mode'
			of: 'permissionMode'
			value: [ {self permissionMode label.
					'--permission-mode ' , self permissionMode cliName.
					'mode ' , self permissionMode acpId} ]
			when: 'ACP: live'.
		self
			row: 'Language'
			of: 'language'
			value: [ {self language.
					'--settings {"language": …}'.
					'system prompt: Always respond in ' , self language , '.'} ]
			when: 'next conversation'}
]

{ #category : 'converting' }
GtLClaudeCodeSettings >> settingsDictionary [
	| aDictionary |
	aDictionary := OrderedDictionary new.
	(self passed: 'language' value: [ self language ])
		ifNotNil: [ :aLanguage | aDictionary at: 'language' put: aLanguage ].
	self ultracode ifTrue: [ aDictionary at: 'ultracode' put: true ].
	^ aDictionary
]

{ #category : 'views' }
GtLClaudeCodeSettings >> settingsViewIn: aView rows: aBlock [
	^ aView columnedList
		title: 'Settings';
		priority: 5;
		question: 'Which settings does Claude Code start with, how does each reach it in Terminal and through ACP, and which can change while it runs (in Terminal every change waits for the next run)?';
		items: aBlock;
		column: 'Setting'
			text: [ :each | each first ]
			width: 100;
		column: 'Value'
			text: [ :each | each second ]
			width: 100;
		column: 'Changes live?'
			text: [ :each | each fifth ]
			width: 115;
		column: 'Terminal' text: [ :each | each third ];
		column: 'ACP' text: [ :each | each fourth ]
]

{ #category : 'printing' }
GtLClaudeCodeSettings >> summaryText [
	| theParts |
	theParts := OrderedCollection new.
	theParts add: (model ifNil: [ 'default model' ]).
	self contextSize = #modelDefault
		ifFalse: [ theParts add: self contextSizeLabel ].
	effort ifNotNil: [ theParts add: effort ].
	self ultracode ifTrue: [ theParts add: 'ultracode' ].
	theParts
		add: ((self leavesToAgentFolder: 'permissionMode')
				ifTrue: [ 'mode from the agent folder' ]
				ifFalse: [ self permissionMode shortLabel ]);
		add: ((self leavesToAgentFolder: 'language')
				ifTrue: [ 'language from the agent folder' ]
				ifFalse: [ self language ]).
	^ ' · ' join: theParts
]

{ #category : 'agent folder' }
GtLClaudeCodeSettings >> takeFromWorkbench: anId [
	fromAgentFolder := self fromAgentFolder copyWithout: anId
]

{ #category : 'accessing' }
GtLClaudeCodeSettings >> ultracode [
	^ ultracode ifNil: [ false ]
]

{ #category : 'accessing' }
GtLClaudeCodeSettings >> ultracode: aBoolean [
	ultracode := aBoolean
]

{ #category : 'validating' }
GtLClaudeCodeSettings >> ultracodeNotesFor: aSetup [
	"Ultracode runs at any effort; the adapter offers it only for some models, so an unknown one is worth a note, never a refusal."

	| aModel |
	self ultracode ifFalse: [ ^ #() ].
	aModel := model ifNil: [ aSetup defaultModelAlias ].
	((aSetup modelChoiceFor: aModel)
		ifNil: [ false ]
		ifNotNil: [ :aChoice | aChoice supportsUltracode ]) ifTrue: [ ^ #() ].
	^ {'ultracode may not be offered for the model ' , aModel printString}
]

{ #category : 'converting' }
GtLClaudeCodeSettings >> writeSpecParametersTo: aDictionary [
	aDictionary
		at: 'model' put: model;
		at: 'contextSize' put: self contextSize asString;
		at: 'effort' put: effort;
		at: 'ultracode' put: self ultracode.
	(self passed: 'permissionMode' value: [ self permissionMode key ])
		ifNotNil: [ :aKey | aDictionary at: 'permissionMode' put: aKey ].
	(self passed: 'language' value: [ self language ])
		ifNotNil: [ :aLanguage | aDictionary at: 'language' put: aLanguage ].
	self fromAgentFolder
		ifNotEmpty: [ :theIds | aDictionary at: 'fromAgentFolder' put: theIds asArray ]
]
