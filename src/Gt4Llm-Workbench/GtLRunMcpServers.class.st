"
I am the MCP servers of one agent run: what the run gave the agent and what of its own the agent also had.

I hold the names of the workbench MCP services of the run, the name of the configuration file written for its launch, the server names as written for the agent (with their port), the servers of the agent's own configuration read before the run ({{gtClass:GtLAgentOwnMcpServers}}), and whether a strict run could not be strict (an agent image that cannot pass the Claude Code options through ACP). {{gtClass:GtLPrepareLaunchAction}} fills me; a tool call of a server I did not give is flagged ({{gtMethod:GtLAgentToolCall>>#isOfAnOutsideServer}}). The run persists me under its key mcpServers ({{gtMethod:GtLRunMcpServers>>#asDictionary}}), with the keys a newer workbench wrote that I do not know ({{gtClass:TGtLKeepsUnknownKeys}}). My MCP servers view says what the agent got.
"
Class {
	#name : 'GtLRunMcpServers',
	#superclass : 'Object',
	#traits : 'TGtLKeepsUnknownKeys',
	#classTraits : 'TGtLKeepsUnknownKeys classTrait',
	#instVars : [
		'serviceNames',
		'configurationFileName',
		'givenNames',
		'ownServers',
		'notStrict'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLRunMcpServers class >> fromDictionary: aDictionaryOrNil [
	^ self new readFrom: (aDictionaryOrNil ifNil: [ Dictionary new ])
]

{ #category : 'persistence' }
GtLRunMcpServers >> asDictionary [
	^ self withUnknownKeys: self writtenDictionary
]

{ #category : 'accessing' }
GtLRunMcpServers >> beNotStrict [
	notStrict := true
]

{ #category : 'accessing' }
GtLRunMcpServers >> configurationFileName [
	"The name of the MCP configuration file written for the run's launch (mcp-<launchId>.json in the session folder)."

	^ configurationFileName
]

{ #category : 'accessing' }
GtLRunMcpServers >> configurationFileName: aString [
	configurationFileName := aString
]

{ #category : 'accessing' }
GtLRunMcpServers >> givenNames [
	"The names of the servers the run gave the agent, as written for its launch (the port resolved)."

	^ givenNames ifNil: [ #() ]
]

{ #category : 'accessing' }
GtLRunMcpServers >> givenNames: aCollection [
	givenNames := aCollection
]

{ #category : 'views' }
GtLRunMcpServers >> gtServersFor: aView [
	<gtView>
	^ aView columnedList
		title: 'MCP servers';
		priority: 5;
		question: 'Which MCP servers did this run give the agent, through which file, and which servers of the agent''s own configuration did it know of?';
		items: [ {'Workbench services' -> self text.
				'Configuration file' -> configurationFileName.
				'Given (as written)' -> (', ' join: self givenNames).
				'Not strict' -> self isNotStrict.
				'Agent''s own' -> ownServers} ];
		column: 'What'
			text: [ :each | each key ]
			width: 140;
		column: 'Value' text: [ :each | each value ifNil: [ '' ] ];
		send: [ :each | each value ]
]

{ #category : 'testing' }
GtLRunMcpServers >> isNotStrict [
	"Whether the run was to be strict but its agent image could not pass the Claude Code options through ACP (GtLAcpRunMode>>#start:in:), so the agent's own servers reached it too."

	^ notStrict = true
]

{ #category : 'accessing' }
GtLRunMcpServers >> ownServers [
	"The servers of the agent's own configuration read before the run (GtLAgentOwnMcpServers), or nil when they were not read."

	^ ownServers
]

{ #category : 'accessing' }
GtLRunMcpServers >> ownServers: anOwnMcpServers [
	ownServers := anOwnMcpServers
]

{ #category : 'printing' }
GtLRunMcpServers >> printOn: aStream [
	aStream nextPutAll: 'MCP servers: '.
	self serviceNames
		ifEmpty: [ aStream nextPutAll: 'none' ]
		ifNotEmpty: [ aStream nextPutAll: self text ]
]

{ #category : 'persistence' }
GtLRunMcpServers >> readFrom: aDictionary [
	serviceNames := aDictionary at: 'services' ifAbsent: [ #() ].
	configurationFileName := aDictionary at: 'configuration' ifAbsent: [ nil ].
	givenNames := aDictionary at: 'given' ifAbsent: [ nil ].
	notStrict := aDictionary at: 'notStrict' ifAbsent: [ nil ].
	ownServers := GtLAgentOwnMcpServers
			fromDictionary: (aDictionary at: 'own' ifAbsent: [ nil ]).
	self keepUnknownKeysOf: aDictionary
]

{ #category : 'accessing' }
GtLRunMcpServers >> serviceNames [
	"The names of the workbench MCP services the run gave the agent."

	^ serviceNames ifNil: [ #() ]
]

{ #category : 'accessing' }
GtLRunMcpServers >> serviceNames: aCollection [
	serviceNames := aCollection
]

{ #category : 'printing' }
GtLRunMcpServers >> text [
	^ ', ' join: self serviceNames
]

{ #category : 'persistence' }
GtLRunMcpServers >> writtenDictionary [
	"A run persists its MCP servers under its key mcpServers; every key is written, nil or not."

	^ OrderedDictionary new
		at: 'services' put: self serviceNames asArray;
		at: 'configuration' put: configurationFileName;
		at: 'given' put: givenNames;
		at: 'notStrict' put: notStrict;
		at: 'own' put: (ownServers ifNotNil: [ ownServers asDictionary ]);
		yourself
]
