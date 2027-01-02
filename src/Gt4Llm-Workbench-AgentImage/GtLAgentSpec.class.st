"
I am the agent half of a work session spec ({{gtClass:GtLWorkSessionSpec}}): what the workbench image starts, the `agent` key of its record.

I hold the agent kind, the run mode, the terminal, the configuration parts, the environment, the agent folder and its policy, the MCP servers the agent image does not serve and the image's MCP services the agents do not get. {{gtMethod:GtLAgentSpec>>#folderConfigurationDigest}} is the digest of what configures an agent folder, the agent kind's folder record and the configuration parts, without the run choices (model, effort, memory, run mode), so an agent folder knows which folder configuration it holds and the work sessions that share it agree on it.

My run mode is the one the work session was last started in or set to; the records of the other run modes it used stay in {{gtMethod:GtLAgentSpec>>#keptRunModes}}, each with its parameters, such as the ACP adapter pin, and {{gtMethod:GtLAgentSpec>>#useRunMode:}} swaps them. A change of run mode changes nothing else of me.
"
Class {
	#name : 'GtLAgentSpec',
	#superclass : 'Object',
	#traits : 'TGtLKeepsUnknownKeys',
	#classTraits : 'TGtLKeepsUnknownKeys classTrait',
	#instVars : [
		'kind',
		'runMode',
		'keptRunModes',
		'terminalApplication',
		'configurationParts',
		'environment',
		'folderPolicy',
		'folder',
		'mcpServers',
		'disabledMcpServices'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Model',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLAgentSpec class >> readFrom: aDictionary types: theTypes [
	^ self new readFrom: aDictionary types: theTypes
]

{ #category : 'converting' }
GtLAgentSpec >> asDictionary [
	^ self withUnknownKeys: self writtenDictionary
]

{ #category : 'accessing' }
GtLAgentSpec >> configurationParts [
	^ configurationParts ifNil: [ configurationParts := OrderedCollection new ]
]

{ #category : 'accessing' }
GtLAgentSpec >> configurationParts: aCollection [
	configurationParts := aCollection
]

{ #category : 'accessing' }
GtLAgentSpec >> disabledMcpServices [
	"The names of the image's MCP services the agents do not get."

	^ disabledMcpServices ifNil: [ #() ]
]

{ #category : 'accessing' }
GtLAgentSpec >> disabledMcpServices: aCollection [
	disabledMcpServices := aCollection asArray
]

{ #category : 'accessing' }
GtLAgentSpec >> environment [
	^ environment
]

{ #category : 'accessing' }
GtLAgentSpec >> environment: anAgentEnvironment [
	environment := anAgentEnvironment
]

{ #category : 'accessing' }
GtLAgentSpec >> folder [
	"The agent folder as a path, or nil for the folder policy's."

	^ folder
]

{ #category : 'accessing' }
GtLAgentSpec >> folder: aPathString [
	folder := aPathString
]

{ #category : 'accessing' }
GtLAgentSpec >> folderPolicy [
	^ folderPolicy
]

{ #category : 'accessing' }
GtLAgentSpec >> folderPolicy: anAgentFolderPolicy [
	folderPolicy := anAgentFolderPolicy
]

{ #category : 'gt-extensions' }
GtLAgentSpec >> gtJsonFor: aView [
	<gtView>
	^ aView textEditor
		title: 'JSON';
		priority: 20;
		question: 'What is persisted of the agent under agent in session.json?';
		aptitude: BrGlamorousCodeEditorAptitude;
		text: [ GtLCanonicalJson textOf: self asDictionary ]
]

{ #category : 'accessing' }
GtLAgentSpec >> keptRunModes [
	"The records of the other run modes this work session ran in or was set to, each with its parameters, such as the ACP adapter it was pinned to: a change back to one of them takes its record again (useRunMode:)."

	^ keptRunModes ifNil: [ #() ]
]

{ #category : 'accessing' }
GtLAgentSpec >> kind [
	"The agent (GtLAgentKind), or nil for a work session without one."

	^ kind
]

{ #category : 'accessing' }
GtLAgentSpec >> kind: anAgentKind [
	kind := anAgentKind
]

{ #category : 'accessing' }
GtLAgentSpec >> mcpServers [
	"The MCP servers that the agent image does not serve, as strategies: in the agent image they stay unresolved, since nothing there uses them."

	^ mcpServers ifNil: [ #() ]
]

{ #category : 'accessing' }
GtLAgentSpec >> mcpServers: aCollection [
	mcpServers := aCollection asArray
]

{ #category : 'printing' }
GtLAgentSpec >> printOn: aStream [
	aStream nextPutAll: 'Agent spec'.
	kind
		ifNotNil: [ aStream
				nextPutAll: ' of ';
				nextPutAll: kind label ]
]

{ #category : 'converting' }
GtLAgentSpec >> readFrom: aDictionary types: theTypes [
	kind := theTypes
			recordFrom: (aDictionary at: 'kind' ifAbsent: [ nil ])
			role: #agentKind.
	runMode := theTypes
			recordFrom: (aDictionary at: 'runMode' ifAbsent: [ nil ])
			role: #runMode.
	keptRunModes := (theTypes
			recordsFrom: (aDictionary at: 'keptRunModes' ifAbsent: [ nil ])
			role: #runMode) asArray.
	terminalApplication := theTypes
			recordFrom: (aDictionary at: 'terminalApplication' ifAbsent: [ nil ])
			role: #terminalApplication.
	configurationParts := theTypes
			recordsFrom: (aDictionary at: 'configurationParts' ifAbsent: [ nil ])
			role: #configurationPart.
	environment := theTypes
			recordFrom: (aDictionary at: 'environment' ifAbsent: [ nil ])
			role: #agentEnvironment.
	folderPolicy := theTypes
			recordFrom: (aDictionary at: 'folderPolicy' ifAbsent: [ nil ])
			role: #agentFolderPolicy.
	folder := aDictionary at: 'folder' ifAbsent: [ nil ].
	mcpServers := (theTypes
			recordsFrom: (aDictionary at: 'mcpServers' ifAbsent: [ nil ])
			role: #mcpServer) asArray.
	disabledMcpServices := (aDictionary at: 'disabledMcpServices' ifAbsent: [ #() ])
			asArray.
	self keepUnknownKeysOf: aDictionary
]

{ #category : 'accessing' }
GtLAgentSpec >> runMode [
	^ runMode
]

{ #category : 'accessing' }
GtLAgentSpec >> runMode: aRunMode [
	runMode := aRunMode
]

{ #category : 'accessing' }
GtLAgentSpec >> runModeOfType: aJsonType [
	"The record of the run mode of that type this work session runs in or kept, or nil when it never used one."

	runMode ifNotNil: [ runMode jsonType = aJsonType ifTrue: [ ^ runMode ] ].
	^ self keptRunModes
		detect: [ :each | each jsonType = aJsonType ]
		ifNone: [ nil ]
]

{ #category : 'accessing' }
GtLAgentSpec >> strategies [
	^ (OrderedCollection new
		addAll: {kind.
				runMode};
		addAll: self keptRunModes;
		addAll: {terminalApplication};
		addAll: self configurationParts;
		addAll: {environment.
				folderPolicy};
		addAll: self mcpServers;
		yourself) reject: [ :each | each isNil ]
]

{ #category : 'accessing' }
GtLAgentSpec >> terminalApplication [
	^ terminalApplication
]

{ #category : 'accessing' }
GtLAgentSpec >> terminalApplication: aTerminalApplication [
	terminalApplication := aTerminalApplication
]

{ #category : 'accessing' }
GtLAgentSpec >> useRunMode: aRunMode [
	"aRunMode is the run mode of the next launch; the one it replaces is kept with its parameters, so a change back finds them again (runModeOfType:)."

	| theKept |
	theKept := self keptRunModes
			reject: [ :each | each jsonType = aRunMode jsonType ].
	(runMode notNil and: [ runMode jsonType ~= aRunMode jsonType ])
		ifTrue: [ theKept := theKept copyWith: runMode ].
	keptRunModes := theKept asArray.
	runMode := aRunMode
]

{ #category : 'converting' }
GtLAgentSpec >> writtenDictionary [
	"The kept run modes and the MCP keys are written only when they are not empty."

	| aDictionary |
	aDictionary := OrderedDictionary new
			at: 'kind' put: (kind ifNotNil: [ :aKind | aKind asSpecDictionary ]);
			at: 'runMode' put: (runMode ifNotNil: [ :aMode | aMode asSpecDictionary ]);
			yourself.
	self keptRunModes
		ifNotEmpty: [ :theModes | 
			aDictionary
				at: 'keptRunModes'
				put: (theModes collect: [ :each | each asSpecDictionary ]) asArray ].
	aDictionary
		at: 'terminalApplication'
			put: (terminalApplication
					ifNotNil: [ :anApplication | anApplication asSpecDictionary ]);
		at: 'configurationParts'
			put: (self configurationParts collect: [ :each | each asSpecDictionary ]) asArray;
		at: 'environment'
			put: (environment ifNotNil: [ :anEnvironment | anEnvironment asSpecDictionary ]);
		at: 'folderPolicy'
			put: (folderPolicy ifNotNil: [ :aPolicy | aPolicy asSpecDictionary ]);
		at: 'folder' put: folder.
	self mcpServers
		ifNotEmpty: [ :theServers | 
			aDictionary
				at: 'mcpServers'
				put: (theServers collect: [ :each | each asSpecDictionary ]) asArray ].
	self disabledMcpServices
		ifNotEmpty: [ :theNames | aDictionary at: 'disabledMcpServices' put: theNames asArray ].
	^ aDictionary
]
