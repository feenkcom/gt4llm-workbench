"
I am the MCP servers an agent would load from its own configuration, as one read found them.

For Codex the plan reads me before every launch ({{gtClass:GtLReadOwnMcpServersAction}}) and the run records me ({{gtMethod:GtLRunMcpServers>>#ownServers}}); for Claude Code and Codex the MCP servers view of the work session reads me again when asked ({{gtMethod:GtLWorkSessionAgent>>#readOwnMcpServersAgain}}). {{gtMethod:GtLAgentOwnMcpServers>>#readBy}} says how I was read: the command that listed the servers, or the configuration files read instead, with a note why.

I give:
- what turns my enabled servers, except the run's own, off for one Codex run: a -c mcp_servers={...} table in a terminal ({{gtMethod:GtLAgentOwnMcpServers>>#codexTurnOffTableExcept:}}), CODEX_CONFIG merged over an inherited one through ACP ({{gtMethod:GtLAgentOwnMcpServers>>#codexConfigJsonOver:except:}});
- my servers named like one of the run's, which cannot be turned off without it, so the launch is refused ({{gtMethod:GtLAgentOwnMcpServers>>#collisionsWith:}});
- what each server is for the run, as the MCP servers view says it.
"
Class {
	#name : 'GtLAgentOwnMcpServers',
	#superclass : 'Object',
	#instVars : [
		'servers',
		'readBy',
		'note'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLAgentOwnMcpServers class >> fromDictionary: aDictionaryOrNil [
	aDictionaryOrNil ifNil: [ ^ nil ].
	^ self
		servers: ((aDictionaryOrNil at: 'servers' ifAbsent: [ #() ])
				collect: [ :each | GtLAgentOwnMcpServer fromDictionary: each ])
		readBy: (aDictionaryOrNil at: 'readBy' ifAbsent: [ '' ])
		note: (aDictionaryOrNil at: 'note' ifAbsent: [ nil ])
]

{ #category : 'instance creation' }
GtLAgentOwnMcpServers class >> none [
	^ self servers: #() readBy: '' note: nil
]

{ #category : 'instance creation' }
GtLAgentOwnMcpServers class >> servers: theServers readBy: aText note: aNoteOrNil [
	^ self new setServers: theServers readBy: aText note: aNoteOrNil
]

{ #category : 'converting' }
GtLAgentOwnMcpServers >> asDictionary [
	| aDictionary |
	aDictionary := OrderedDictionary new
			at: 'servers' put: (servers collect: [ :each | each asDictionary ]) asArray;
			at: 'readBy' put: readBy;
			yourself.
	note ifNotNil: [ aDictionary at: 'note' put: note ].
	^ aDictionary
]

{ #category : 'turning off' }
GtLAgentOwnMcpServers >> codexConfigJsonOver: aJsonStringOrNil except: theGivenNames [
	"CODEX_CONFIG for an ACP run: the JSON the adapter would get otherwise, with my enabled servers that are not the run's turned off in its mcp_servers (which it merges over its own table, if any)."

	| aConfig theTable |
	aConfig := aJsonStringOrNil isEmptyOrNil
			ifTrue: [ OrderedDictionary new ]
			ifFalse: [ [ (GtLCanonicalJson read: aJsonStringOrNil) ifNil: [ OrderedDictionary new ] ]
					on: Error
					do: [ :anError | anError return: OrderedDictionary new ] ].
	aConfig isDictionary ifFalse: [ aConfig := OrderedDictionary new ].
	theTable := (aConfig at: 'mcp_servers' ifAbsent: [ nil ])
			ifNil: [ OrderedDictionary new ].
	theTable isDictionary ifFalse: [ theTable := OrderedDictionary new ].
	(self codexTurnOffTableExcept: theGivenNames)
		keysAndValuesDo: [ :aName :anEntry | theTable at: aName put: anEntry ].
	aConfig at: 'mcp_servers' put: theTable.
	^ GtLCanonicalJson lineOf: aConfig
]

{ #category : 'turning off' }
GtLAgentOwnMcpServers >> codexTurnOffTableExcept: theGivenNames [
	"mcp_servers entries that turn off, for one run, each of my enabled servers that is not one of the run's (theGivenNames)."

	| aTable |
	aTable := OrderedDictionary new.
	(self serversToTurnOffExcept: theGivenNames)
		do: [ :each | aTable at: each name put: each codexTurnOffEntry ].
	^ aTable
]

{ #category : 'collisions' }
GtLAgentOwnMcpServers >> collisionsWith: theGivenNames [
	"My servers that have the name of one of the run's servers: they cannot be turned off without turning off the run's own (through ACP the adapter drops the requested server for them, in a terminal the tables merge)."

	^ servers select: [ :each | theGivenNames includes: each name ]
]

{ #category : 'views' }
GtLAgentOwnMcpServers >> gtServersFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Servers';
		priority: 5;
		question: 'Which MCP servers would the agent load from its own configuration, how does each run, and where was it read from?';
		items: [ servers asArray ];
		column: 'Server' text: [ :each | each name ];
		column: 'Transport'
			text: [ :each | each transport ]
			width: 80;
		column: 'Where' text: [ :each | each where ];
		column: 'Enabled'
			text: [ :each | each isEnabled ifTrue: [ 'yes' ] ifFalse: [ 'no' ] ]
			width: 60;
		column: 'From' text: [ :each | each source ]
]

{ #category : 'testing' }
GtLAgentOwnMcpServers >> isEmpty [
	^ servers isEmpty
]

{ #category : 'accessing' }
GtLAgentOwnMcpServers >> note [
	^ note
]

{ #category : 'printing' }
GtLAgentOwnMcpServers >> printOn: aStream [
	aStream
		nextPutAll: (servers isEmpty
				ifTrue: [ 'no MCP servers of its own' ]
				ifFalse: [ ', ' join: (servers collect: [ :each | each printString ]) ]).
	readBy ifNotEmpty: [ aStream nextPutAll: ' (read by ' , readBy , ')' ].
	note ifNotNil: [ aStream nextPutAll: '; ' , note ]
]

{ #category : 'accessing' }
GtLAgentOwnMcpServers >> readBy [
	"How the list was read: the command line that listed it, or the configuration files read instead."

	^ readBy
]

{ #category : 'accessing' }
GtLAgentOwnMcpServers >> servers [
	^ servers
]

{ #category : 'turning off' }
GtLAgentOwnMcpServers >> serversToTurnOffExcept: theGivenNames [
	^ servers select: [ :each | each isEnabled and: [ (theGivenNames includes: each name) not ] ]
]

{ #category : 'initialization' }
GtLAgentOwnMcpServers >> setServers: theServers readBy: aText note: aNoteOrNil [
	servers := theServers asArray.
	readBy := aText ifNil: [ '' ].
	note := aNoteOrNil
]

{ #category : 'accessing' }
GtLAgentOwnMcpServers >> statusOf: aServer given: theGivenNames turningOff: aBoolean strict: isStrict [
	"What a server of the agent's own configuration is for the run, as the MCP servers view says it."

	(theGivenNames includes: aServer name) ifTrue: [ ^ 'replaces this work session''s server' ].
	aServer isEnabled ifFalse: [ ^ 'off in its configuration' ].
	aBoolean ifTrue: [ ^ 'turned off for the run' ].
	^ isStrict ifTrue: [ 'blocked by strict' ] ifFalse: [ 'given too' ]
]
