"
I am the resolution of the environment one agent launch gets: from the work session's spec, the workbench image's inherited variables and the agent home, the entries ({{gtClass:GtLResolvedEnvironmentVariable}}) with their source and origin, and the variables passed.

My rules decide what reaches the agent, so they are kept together, one method each, and run in this order ({{gtMethod:GtLAgentEnvironmentResolution>>#entries}}):
- the work session's names ({{gtMethod:GtLAgentEnvironmentResolution>>#addTheWorkSessionsNames}});
- the names the agent kind's setup asks for, then those of the MCP servers;
- each name resolved: a literal, inherited from the workbench image, or nothing ({{gtMethod:GtLAgentEnvironmentResolution>>#resolveTheNames}});
- the agent kind's settings entries;
- the names the setup removes, also when the work session inherits them;
- the env keys of the agent folder's Claude settings, which Claude Code reads and which are not passed;
- HOME: the agent home, unless the work session sets it literally ({{gtMethod:GtLAgentEnvironmentResolution>>#setHome}}).

My Rules view lists them and my Entries view shows the result. {{gtMethod:GtLWorkbench>>#agentEnvironmentOf:}} makes me; {{gtMethod:GtLWorkbench>>#resolvedAgentEnvironmentFor:}} answers the variables passed, which every agent the workbench starts gets, and {{gtMethod:GtLWorkbench>>#agentEnvironmentEntriesFor:}} my entries.
"
Class {
	#name : 'GtLAgentEnvironmentResolution',
	#superclass : 'Object',
	#instVars : [
		'spec',
		'inherited',
		'agentHome',
		'variables',
		'origins',
		'entries'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLAgentEnvironmentResolution class >> spec: aSpec inherited: aDictionary agentHome: aDirectory [
	^ self new
		setSpec: aSpec
		inherited: aDictionary
		agentHome: aDirectory
]

{ #category : 'rules' }
GtLAgentEnvironmentResolution >> addTheAgentKindsNames [
	"Rule 2: the agent kind adds the names of its setup (a Claude folder, Bedrock); a name it sets anew is its own."

	| aKind theBefore |
	aKind := spec agentKind ifNil: [ ^ self ].
	theBefore := variables variables copy.
	aKind addVariablesTo: variables.
	variables variables
		keysAndValuesDo: [ :aName :aSource | 
			(theBefore at: aName ifAbsent: [ nil ]) == aSource
				ifFalse: [ origins at: aName put: aKind variablesOriginLabel ] ]
]

{ #category : 'rules' }
GtLAgentEnvironmentResolution >> addTheAgentKindsSettingsEntries [
	"Rule 5: the agent kind's settings give literals that win over the names before."

	| aKind |
	aKind := spec agentKind ifNil: [ ^ self ].
	aKind environmentEntries
		do: [ :each | 
			entries
				at: each key
				put: (GtLResolvedEnvironmentVariable
						name: each key
						literal: each value
						from: aKind entriesOriginLabel) ]
]

{ #category : 'rules' }
GtLAgentEnvironmentResolution >> addTheEnvKeysOfTheAgentFolderSettings [
	"Rule 7: an env key of the agent folder's Claude settings that no rule before gave is listed as Claude Code reads it there; it is not passed."

	| aKind |
	aKind := spec agentKind ifNil: [ ^ self ].
	(aKind settingsFileEntriesFor: spec)
		do: [ :each | 
			(each keys size = 2
				and: [ each keys first = 'env' and: [ (entries includesKey: each keys last) not ] ])
				ifTrue: [ entries
						at: each keys last
						put: (GtLResolvedEnvironmentVariable name: each keys last inSettings: each) ] ]
]

{ #category : 'rules' }
GtLAgentEnvironmentResolution >> addTheNamesOfTheMcpServers [
	"Rule 3: a name an MCP server's entry refers to as ${NAME} is inherited, unless the work session or the agent kind has it."

	(GtLMcpServerConfiguration enabledFor: spec)
		do: [ :aServer | 
			aServer referencedVariableNames
				do: [ :aName | 
					(variables variables includesKey: aName)
						ifFalse: [ variables inherit: aName.
							origins at: aName put: 'MCP server ' , aServer name ] ] ]
]

{ #category : 'rules' }
GtLAgentEnvironmentResolution >> addTheWorkSessionsNames [
	"Rule 1: the names the work session's spec sets or inherits come first."

	variables variables keysDo: [ :each | origins at: each put: 'work session' ]
]

{ #category : 'accessing' }
GtLAgentEnvironmentResolution >> entries [
	"Every variable the agent gets or is denied, by my rules in their order; none for a spec without an agent environment."

	spec agentEnvironment ifNil: [ ^ #() ].
	variables := spec agentEnvironment specCopy.
	origins := Dictionary new.
	entries := OrderedDictionary new.
	self
		addTheWorkSessionsNames;
		addTheAgentKindsNames;
		addTheNamesOfTheMcpServers;
		resolveTheNames;
		addTheAgentKindsSettingsEntries;
		removeTheNamesTheAgentKindRemoves;
		addTheEnvKeysOfTheAgentFolderSettings;
		setHome.
	^ entries values
]

{ #category : 'gt-extensions' }
GtLAgentEnvironmentResolution >> gtEntriesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Entries';
		priority: 10;
		question: 'Which variables does the agent get or is it denied, how, and who asks for each?';
		items: [ self entries ];
		column: 'Name'
			text: [ :each | each name ]
			width: 200;
		column: 'Source'
			text: [ :each | each source ]
			width: 90;
		column: 'Origin'
			text: [ :each | each origin ]
			width: 160;
		column: 'Value' text: [ :each | each valueText ]
]

{ #category : 'gt-extensions' }
GtLAgentEnvironmentResolution >> gtRulesFor: aView [
	<gtView>
	^ aView list
		title: 'Rules';
		priority: 20;
		question: 'In which order are the variables of an agent resolved?';
		items: [ self ruleTexts asArray ]
]

{ #category : 'accessing' }
GtLAgentEnvironmentResolution >> passedVariables [
	"The values of the entries that are passed: every agent the workbench starts gets its environment from here."

	| aDictionary |
	aDictionary := OrderedDictionary new.
	self entries
		do: [ :each | each isPassed ifTrue: [ aDictionary at: each name put: each value ] ].
	^ aDictionary
]

{ #category : 'printing' }
GtLAgentEnvironmentResolution >> printOn: aStream [
	aStream nextPutAll: 'Agent environment of '.
	spec printOn: aStream
]

{ #category : 'rules' }
GtLAgentEnvironmentResolution >> removeTheNamesTheAgentKindRemoves [
	"Rule 6, after every name is known: the names the agent kind's setup removes are dropped, also the ones the work session inherits (a Bedrock name of the workbench image's environment never reaches a setup without Bedrock)."

	| aKind |
	aKind := spec agentKind ifNil: [ ^ self ].
	aKind removedVariableNames
		do: [ :each | 
			entries
				at: each
				put: (GtLResolvedEnvironmentVariable removed: each from: aKind variablesOriginLabel) ]
]

{ #category : 'rules' }
GtLAgentEnvironmentResolution >> resolveTheNames [
	"Rule 4: a literal keeps its value; an inherited name takes the workbench image's value, or none; a name asked for only when it is set (GtLAgentEnvironmentVariables>>#inheritWhenSet:) is left out when the workbench image has no value, or an empty one."

	variables variables
		keysAndValuesDo: [ :aName :aSource | 
			((aSource at: 'whenSet' ifAbsent: [ false ])
				and: [ (inherited at: aName ifAbsent: [ '' ]) isEmpty ])
				ifFalse: [ entries
						at: aName
						put: ((aSource at: 'source') = 'literal'
								ifTrue: [ GtLResolvedEnvironmentVariable
										name: aName
										literal: (aSource at: 'value')
										from: (origins at: aName) ]
								ifFalse: [ GtLResolvedEnvironmentVariable
										name: aName
										inherited: (inherited at: aName ifAbsent: [ nil ])
										from: (origins at: aName) ]) ] ]
]

{ #category : 'accessing' }
GtLAgentEnvironmentResolution >> ruleTexts [
	"My rules in their order, each as its method's comment says it."

	^ ((self class organization protocolNamed: 'rules') methodSelectors
		collect: [ :each | (self class >> each) comment ])
		asSortedCollection: [ :a :b | a <= b ]
]

{ #category : 'rules' }
GtLAgentEnvironmentResolution >> setHome [
	"Rule 8: HOME is never the workbench image's: unless the work session sets it literally, it is the agent home."

	variables setsHomeLiterally
		ifFalse: [ entries
				at: 'HOME'
				put: (GtLResolvedEnvironmentVariable
						name: 'HOME'
						literal: agentHome fullName
						from: 'agent home') ]
]

{ #category : 'initialization' }
GtLAgentEnvironmentResolution >> setSpec: aSpec inherited: aDictionary agentHome: aDirectory [
	spec := aSpec.
	inherited := aDictionary.
	agentHome := aDirectory
]
