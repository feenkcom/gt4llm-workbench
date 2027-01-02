"
I am the properties of a work session's agent session as its header shows them: the model, effort, mode, language and setup the agent runs with, and how each can change.

The header edits my values with gt4llm's {{gtClass:GtLACPSessionConfigurationForm}}, so I give them shaped as the configuration options of an ACP session ({{gtMethod:GtLAgentSessionProperties>>#configOptions}}) and take a change back through {{gtMethod:GtLAgentSessionProperties>>#setConfigOption:value:}}; what cannot change are my read-only rows. Each agent kind's settings name their own fields.

{{gtMethod:GtLWorkSession>>#agentSessionProperties}} asks the run mode which of my subclasses applies ({{gtMethod:GtLAgentRunMode>>#sessionPropertiesOf:}}): {{gtClass:GtLAcpSessionProperties}} for the live ACP session of a run that has not ended, else {{gtClass:GtLNextRunProperties}}. My Properties view lists every row with how it changes.
"
Class {
	#name : 'GtLAgentSessionProperties',
	#superclass : 'Object',
	#instVars : [
		'workSession',
		'failureText'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLAgentSessionProperties class >> workSession: aWorkSession [
	^ self new setWorkSession: aWorkSession
]

{ #category : 'accessing' }
GtLAgentSessionProperties >> agentKind [
	^ workSession spec agentKind
]

{ #category : 'accessing' }
GtLAgentSessionProperties >> changesOf: aKey [
	"How the property aKey can change."

	^ self subclassResponsibility
]

{ #category : 'accessing' }
GtLAgentSessionProperties >> configOptions [
	^ self subclassResponsibility
]

{ #category : 'private' }
GtLAgentSessionProperties >> configOptionsFrom: aSettings [
	"aSettings shaped as ACP configuration options, so gt4llm's form edits them: each agent kind's settings name their own fields."

	^ aSettings sessionOptionsIn: self
]

{ #category : 'accessing' }
GtLAgentSessionProperties >> failureText [
	"Why the last change was not applied; nil when it was."

	^ failureText
]

{ #category : 'private' }
GtLAgentSessionProperties >> fromAgentFolderTextOf: anId [
	"A setting the workbench leaves to the agent folder, with what the folder's settings files give now."

	^ 'from the agent folder ('
		, ((workSession agentFolder
				ifNil: [ 'no agent folder' ]
				ifNotNil: [ :aFolder | aFolder effectiveSettingTextAt: (GtLClaudeCodeSettings agentFolderKeys at: anId) ])
				, ')')
]

{ #category : 'views' }
GtLAgentSessionProperties >> gtPropertiesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Properties';
		priority: 10;
		question: 'Which settings does the agent of this work session run with now, and which of them can change, live or at the next run?';
		items: [ self viewRows ];
		column: 'Property'
			text: [ :each | each label ]
			width: 110;
		column: 'Value' text: [ :each | each valueText ];
		column: 'Changes'
			text: [ :each | each changes ]
			width: 220;
		send: [ :each | each object ]
]

{ #category : 'accessing' }
GtLAgentSessionProperties >> identityKey [
	"The header keeps one properties object while this key stays: its run mode's kind and the current run."

	^ self class name , ':'
		, (workSession agent currentRun ifNil: [ '' ] ifNotNil: [ :aRun | aRun launchId ])
]

{ #category : 'private' }
GtLAgentSessionProperties >> inspectableSetup [
	"What the Setup property opens: the agent's setup as the work session runs it."

	^ self agentKind
		inspectableSetupFor: workSession spec
		in: workSession workbench
]

{ #category : 'accessing' }
GtLAgentSessionProperties >> isLive [
	^ self subclassResponsibility
]

{ #category : 'accessing' }
GtLAgentSessionProperties >> isSubagent [
	"gt4llm's configuration form makes the fields of a subagent's session read-only."

	^ false
]

{ #category : 'testing' }
GtLAgentSessionProperties >> isThroughAcp [
	"Whether the work session's runs go through an ACP adapter, whose modes the header shows; also before and after a live run."

	^ workSession spec runModeOrNoAgent drivesTheAgentThroughAcp
]

{ #category : 'private' }
GtLAgentSessionProperties >> mcpServersProperty [
	| theNames |
	theNames := (workSession agent currentRun
			ifNil: [ workSession agent latestRun ])
			ifNil: [ #() ]
			ifNotNil: [ :aRun | 
				aRun mcpServers serviceNames asArray
					collect: [ :aName | 
						(workSession mcpServerNamed: aName)
							ifNil: [ aName ]
							ifNotNil: [ :aServer | aServer name ] ] ].
	^ (GtLAgentSessionProperty
		key: #mcpServers
		label: 'MCP servers'
		value: (theNames ifEmpty: [ 'none' ] ifNotEmpty: [ ', ' join: theNames ])
		nextValue: nil)
		changes: (self changesOf: #mcpServers);
		object: workSession mcpServers;
		yourself
]

{ #category : 'testing' }
GtLAgentSessionProperties >> needsReading [
	"Whether the header should ask the agent image for my values; mine are known at once."

	^ false
]

{ #category : 'accessing' }
GtLAgentSessionProperties >> note [
	^ self subclassResponsibility
]

{ #category : 'private' }
GtLAgentSessionProperties >> pairOf: aKey label: aLabel from: aSettings next: aNextSettingsOrNil value: aBlock [
	^ (GtLAgentSessionProperty
		key: aKey
		label: aLabel
		value: (aBlock value: aSettings)
		nextValue: (aNextSettingsOrNil ifNotNil: [ :aNext | aBlock value: aNext ]))
		changes: (self changesOf: aKey);
		object: aSettings;
		yourself
]

{ #category : 'printing' }
GtLAgentSessionProperties >> printOn: aStream [
	aStream
		nextPutAll: 'Agent session properties (';
		nextPutAll: self tagText;
		nextPutAll: ')'
]

{ #category : 'accessing' }
GtLAgentSessionProperties >> readOnlyRows [
	^ self subclassResponsibility
]

{ #category : 'refreshing' }
GtLAgentSessionProperties >> refreshThen: aBlock [
	"Answers the properties to show to aBlock once they are read; mine are known at once."

	aBlock value: self
]

{ #category : 'accessing' }
GtLAgentSessionProperties >> runSettings [
	"The settings the current run started with; nil without a run that recorded them."

	^ workSession agent runAgentSettings
]

{ #category : 'private' }
GtLAgentSessionProperties >> runsInRowChanging: aText [
	^ (GtLAgentSessionProperty
		key: #runsIn
		label: 'Runs in'
		value: workSession runMode class formLabel
		nextValue: nil)
		changes: aText;
		object: workSession runMode;
		yourself
]

{ #category : 'private' }
GtLAgentSessionProperties >> select: anId name: aName value: aValue choices: theValueNameAssociations [
	"An option shaped as the ACP adapter advertises one; the current value is offered even when it is not one of the choices."

	| theChoices |
	theChoices := theValueNameAssociations asOrderedCollection.
	(theChoices anySatisfy: [ :each | each key = aValue ])
		ifFalse: [ theChoices addFirst: aValue -> aValue ].
	^ Dictionary new
		at: 'id' put: anId;
		at: 'name' put: aName;
		at: 'type' put: 'select';
		at: 'currentValue' put: aValue;
		at: 'options'
			put: (theChoices
					collect: [ :each | 
						Dictionary new
							at: 'value' put: each key;
							at: 'name' put: each value;
							yourself ]) asArray;
		yourself
]

{ #category : 'changing' }
GtLAgentSessionProperties >> setConfigOption: anId value: aValue [
	self subclassResponsibility
]

{ #category : 'initialization' }
GtLAgentSessionProperties >> setWorkSession: aWorkSession [
	workSession := aWorkSession
]

{ #category : 'private' }
GtLAgentSessionProperties >> setup [
	^ self agentKind setup
]

{ #category : 'private' }
GtLAgentSessionProperties >> setupProperty [
	^ (GtLAgentSessionProperty
		key: #setup
		label: self agentKind class setupRowLabel
		value: (self agentKind
				setupShortTextFor: workSession spec
				in: workSession workbench)
		nextValue: nil)
		changes: (self changesOf: #setup);
		object: self inspectableSetup;
		yourself
]

{ #category : 'private' }
GtLAgentSessionProperties >> setupRow [
	^ (GtLAgentSessionProperty
		key: #setupLabel
		label: self agentKind class setupRowLabel
		value: (self agentKind
				setupLongTextFor: workSession spec
				in: workSession workbench)
		nextValue: nil)
		changes: (self changesOf: #setup);
		object: self inspectableSetup;
		yourself
]

{ #category : 'accessing' }
GtLAgentSessionProperties >> specSettings [
	"The settings the next run starts with."

	^ self agentKind settings
]

{ #category : 'accessing' }
GtLAgentSessionProperties >> summaryPairs [
	^ self subclassResponsibility
]

{ #category : 'private' }
GtLAgentSessionProperties >> summaryPairsFrom: aSettings next: aNextSettingsOrNil [
	"The fields of aSettings, with the next run's value where aNextSettingsOrNil differs, then the setup: each agent kind's settings name their own fields."

	^ aSettings sessionPairsIn: self next: aNextSettingsOrNil
]

{ #category : 'accessing' }
GtLAgentSessionProperties >> tagText [
	^ self isLive ifTrue: [ 'live' ] ifFalse: [ 'next run' ]
]

{ #category : 'views' }
GtLAgentSessionProperties >> viewRows [
	"The pairs of the collapsed header, the setup with its full label, then the rows that are not pairs."

	| thePairs theKeys |
	thePairs := self summaryPairs reject: [ :each | each key = #setup ].
	theKeys := thePairs collect: [ :each | each key ].
	^ thePairs , (self readOnlyRows reject: [ :each | theKeys includes: each key ])
]

{ #category : 'accessing' }
GtLAgentSessionProperties >> workSession [
	^ workSession
]
