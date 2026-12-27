"
I am one MCP server of an agent's own configuration, which the agent would load besides the servers of the work session.

I come from Codex's listing or its configuration files, or from Claude's .claude.json or the folder's .mcp.json. I keep only my name, my transport, where I run (host:port, or the command's basename), whether I am enabled and my source: never a header, a URL query, an argument or an environment value, so a record of me holds no secret. {{gtMethod:GtLAgentOwnMcpServer>>#codexTurnOffEntry}} gives the entry that turns me off for one Codex run. {{gtClass:GtLAgentOwnMcpServers}} holds the servers one read found.
"
Class {
	#name : 'GtLAgentOwnMcpServer',
	#superclass : 'Object',
	#instVars : [
		'name',
		'transport',
		'where',
		'enabled',
		'source'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'private' }
GtLAgentOwnMcpServer class >> basenameOfCommand: aString [
	^ ((aString ifNil: [ '' ]) asString substrings: '/') ifEmpty: [ '' ] ifNotEmpty: [ :theParts | theParts last ]
]

{ #category : 'instance creation' }
GtLAgentOwnMcpServer class >> fromClaudeEntry: aDictionary named: aName source: aSourceText [
	"One server of a Claude configuration (mcpServers of .claude.json or .mcp.json), of which only the name, the transport, where it runs and the source are kept: header, env and argument values are never kept."

	| anEntry aType |
	anEntry := aDictionary isDictionary ifTrue: [ aDictionary ] ifFalse: [ Dictionary new ].
	aType := anEntry
			at: 'type'
			ifAbsent: [ (anEntry includesKey: 'url') ifTrue: [ 'http' ] ifFalse: [ 'stdio' ] ].
	^ self
		name: aName asString
		transport: (aType = 'stdio' ifTrue: [ 'stdio' ] ifFalse: [ 'http' ])
		where: (aType = 'stdio'
				ifTrue: [ self basenameOfCommand: (anEntry at: 'command' ifAbsent: [ '' ]) ]
				ifFalse: [ self hostAndPortOf: (anEntry at: 'url' ifAbsent: [ '' ]) ])
		enabled: true
		source: aSourceText
]

{ #category : 'instance creation' }
GtLAgentOwnMcpServer class >> fromCodexListEntry: aDictionary source: aSourceText [
	"One entry of codex mcp list --json, of which only the name, the transport, where it runs (host:port, or the command's basename), whether it is enabled and its source are kept: header, URL query, argument and env values are never kept."

	| aTransport aType |
	aTransport := (aDictionary at: 'transport' ifAbsent: [ nil ]) ifNil: [ Dictionary new ].
	aType := aTransport at: 'type' ifAbsent: [ '' ].
	^ self
		name: (aDictionary at: 'name') asString
		transport: (aType = 'stdio' ifTrue: [ 'stdio' ] ifFalse: [ 'http' ])
		where: (aType = 'stdio'
				ifTrue: [ self basenameOfCommand: (aTransport at: 'command' ifAbsent: [ '' ]) ]
				ifFalse: [ self hostAndPortOf: (aTransport at: 'url' ifAbsent: [ '' ]) ])
		enabled: (aDictionary at: 'enabled' ifAbsent: [ true ]) ~= false
		source: aSourceText
]

{ #category : 'instance creation' }
GtLAgentOwnMcpServer class >> fromDictionary: aDictionary [
	^ self
		name: (aDictionary at: 'name')
		transport: (aDictionary at: 'transport' ifAbsent: [ 'http' ])
		where: (aDictionary at: 'where' ifAbsent: [ '' ])
		enabled: (aDictionary at: 'enabled' ifAbsent: [ true ]) ~= false
		source: (aDictionary at: 'source' ifAbsent: [ '' ])
]

{ #category : 'private' }
GtLAgentOwnMcpServer class >> hostAndPortOf: aUrlString [
	"Only the authority of the URL: no path, query or user info."

	| aUrl |
	aUrl := [ aUrlString asZnUrl ] on: Error do: [ :anError | anError return: nil ].
	aUrl ifNil: [ ^ '' ].
	aUrl host ifNil: [ ^ '' ].
	^ aUrl host , (aUrl port ifNil: [ '' ] ifNotNil: [ :aPort | ':' , aPort printString ])
]

{ #category : 'instance creation' }
GtLAgentOwnMcpServer class >> name: aName transport: aTransport where: aPlace enabled: aBoolean source: aSourceText [
	^ self new
		setName: aName
		transport: aTransport
		where: aPlace
		enabled: aBoolean
		source: aSourceText
]

{ #category : 'comparing' }
GtLAgentOwnMcpServer class >> normalizedName: aString [
	"How a server name is compared with the server name in a tool's name: every character outside [A-Za-z0-9] becomes _, so gt-mcp matches mcp__gt_mcp__."

	^ aString asString
		collect: [ :each | (each isAlphaNumeric and: [ each asInteger < 128 ]) ifTrue: [ each ] ifFalse: [ $_ ] ]
]

{ #category : 'converting' }
GtLAgentOwnMcpServer >> asDictionary [
	^ OrderedDictionary new
		at: 'name' put: name;
		at: 'transport' put: transport;
		at: 'where' put: where;
		at: 'enabled' put: enabled;
		at: 'source' put: source;
		yourself
]

{ #category : 'turning off' }
GtLAgentOwnMcpServer >> codexTurnOffEntry [
	"An entry that turns me off for one run and is valid even when no layer of Codex defines my name any more: a placeholder transport of my own kind (Codex refuses an override without one)."

	^ self isStdio
		ifTrue: [ OrderedDictionary new
				at: 'enabled' put: false;
				at: 'command' put: 'false';
				yourself ]
		ifFalse: [ OrderedDictionary new
				at: 'enabled' put: false;
				at: 'url' put: 'http://127.0.0.1:9/';
				yourself ]
]

{ #category : 'accessing' }
GtLAgentOwnMcpServer >> isEnabled [
	^ enabled
]

{ #category : 'testing' }
GtLAgentOwnMcpServer >> isStdio [
	^ transport = 'stdio'
]

{ #category : 'accessing' }
GtLAgentOwnMcpServer >> name [
	^ name
]

{ #category : 'accessing' }
GtLAgentOwnMcpServer >> normalizedName [
	^ self class normalizedName: name
]

{ #category : 'printing' }
GtLAgentOwnMcpServer >> printOn: aStream [
	aStream
		nextPutAll: name;
		nextPutAll: ' (';
		nextPutAll: transport;
		nextPutAll: (where ifEmpty: [ '' ] ifNotEmpty: [ ' ' , where ]);
		nextPutAll: (enabled ifTrue: [ '' ] ifFalse: [ ', off' ]);
		nextPutAll: ', ';
		nextPutAll: source;
		nextPutAll: ')'
]

{ #category : 'initialization' }
GtLAgentOwnMcpServer >> setName: aName transport: aTransport where: aPlace enabled: aBoolean source: aSourceText [
	name := aName.
	transport := aTransport.
	where := aPlace ifNil: [ '' ].
	enabled := aBoolean.
	source := aSourceText ifNil: [ '' ]
]

{ #category : 'accessing' }
GtLAgentOwnMcpServer >> source [
	^ source
]

{ #category : 'accessing' }
GtLAgentOwnMcpServer >> transport [
	^ transport
]

{ #category : 'accessing' }
GtLAgentOwnMcpServer >> where [
	^ where
]
