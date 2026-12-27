"
I am a Codex config.toml, of the Codex home or of the agent folder, read as text for its MCP servers.

For a Codex launch the plan reads the agent's own MCP servers with codex mcp list --json ({{gtMethod:GtLCodexAgentKind>>#ownMcpServersFor:in:}}). I tell which file a listed server comes from ({{gtMethod:GtLCodexConfigurationFile>>#serverNames}} and my source text), and when the listing cannot run or does not end in time, the {{gtMethod:GtLCodexConfigurationFile>>#servers}} of the Codex home's file are taken instead. I scan only the `[mcp_servers.<name>]` tables, for their url, command and enabled keys, without a TOML parser, and keep no other value, so no secret; a missing or unreadable file has no servers.
"
Class {
	#name : 'GtLCodexConfigurationFile',
	#superclass : 'Object',
	#instVars : [
		'file',
		'source'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLCodexConfigurationFile class >> file: aFile source: aSourceText [
	^ self new setFile: aFile source: aSourceText
]

{ #category : 'accessing' }
GtLCodexConfigurationFile >> file [
	^ file
]

{ #category : 'accessing' }
GtLCodexConfigurationFile >> serverNames [
	^ self servers collect: [ :each | each name ]
]

{ #category : 'reading' }
GtLCodexConfigurationFile >> servers [
	"The MCP servers of my file by a text scan of its [mcp_servers.<name>] tables (a bare or quoted name; url, command and enabled keys), without a TOML parser and without keeping any other value: what Codex reads when its listing is not available, and the source of each listed server. A file that is missing or cannot be read has none."

	| theServers aName aUrl aCommand isEnabled flush |
	(file notNil and: [ file exists ]) ifFalse: [ ^ #() ].
	theServers := OrderedCollection new.
	aName := nil.
	flush := [ aName
			ifNotNil: [ theServers
					add: (GtLAgentOwnMcpServer
							name: aName
							transport: (aCommand ifNil: [ 'http' ] ifNotNil: [ 'stdio' ])
							where: (aCommand
									ifNil: [ GtLAgentOwnMcpServer hostAndPortOf: (aUrl ifNil: [ '' ]) ]
									ifNotNil: [ GtLAgentOwnMcpServer basenameOfCommand: aCommand ])
							enabled: isEnabled
							source: source) ].
		aName := nil ].
	([ file contents lines ] on: Error do: [ :anError | anError return: #() ])
		do: [ :aLine | 
			| aTrimmed |
			aTrimmed := aLine trimBoth.
			(aTrimmed beginsWith: '[')
				ifTrue: [ flush value.
					(self tableNameIn: aTrimmed)
						ifNotNil: [ :aTableName | 
							aName := aTableName.
							aUrl := nil.
							aCommand := nil.
							isEnabled := true ] ]
				ifFalse: [ aName
						ifNotNil: [ (self valueOf: 'url' in: aTrimmed) ifNotNil: [ :aValue | aUrl := aValue ].
							(self valueOf: 'command' in: aTrimmed)
								ifNotNil: [ :aValue | aCommand := aValue ].
							(self valueOf: 'enabled' in: aTrimmed)
								ifNotNil: [ :aValue | isEnabled := aValue ~= 'false' ] ] ] ].
	flush value.
	^ theServers asArray
]

{ #category : 'initialization' }
GtLCodexConfigurationFile >> setFile: aFile source: aSourceText [
	file := aFile.
	source := aSourceText
]

{ #category : 'accessing' }
GtLCodexConfigurationFile >> source [
	^ source
]

{ #category : 'private' }
GtLCodexConfigurationFile >> tableNameIn: aHeaderLine [
	"The server name of a header [mcp_servers.<name>] or [mcp_servers."<name>"], nil for any other table (also a sub-table such as [mcp_servers.<name>.env])."

	| aRest |
	(aHeaderLine beginsWith: '[mcp_servers.') ifFalse: [ ^ nil ].
	aRest := (aHeaderLine allButFirst: '[mcp_servers.' size) trimRight.
	(aRest endsWith: ']') ifFalse: [ ^ nil ].
	aRest := aRest allButLast.
	(aRest beginsWith: '"')
		ifTrue: [ ^ (aRest size > 1 and: [ aRest last = $" ]) ifTrue: [ aRest copyFrom: 2 to: aRest size - 1 ] ifFalse: [ nil ] ].
	(aRest includes: $.) ifTrue: [ ^ nil ].
	^ aRest
]

{ #category : 'private' }
GtLCodexConfigurationFile >> valueOf: aKey in: aLine [
	"The value of a line aKey = value: a string without its quotes, else the bare word."

	| aValue |
	(aLine beginsWith: aKey) ifFalse: [ ^ nil ].
	aValue := (aLine allButFirst: aKey size) trimLeft.
	(aValue beginsWith: '=') ifFalse: [ ^ nil ].
	aValue := (aValue allButFirst) trimBoth.
	(aValue beginsWith: '"')
		ifTrue: [ ^ (aValue allButFirst copyUpTo: $") ].
	^ (aValue copyUpTo: $#) trimBoth
]
