"
I am one MCP server that the agent of a work session gets: a name, and the entry each agent needs for it.

I give three entries, which my Configuration view shows:
- Claude Code's entry for its MCP configuration, the run's --mcp-config file or the folder's .mcp.json ({{gtMethod:GtLMcpServerConfiguration>>#claudeEntryIn:}});
- the ACP adapter's entry of the session/new request ({{gtMethod:GtLMcpServerConfiguration>>#acpEntryIn:}});
- Codex's table of .codex/config.toml ({{gtMethod:GtLMcpServerConfiguration>>#codexEntryIn:}}).

I also say why ACP or Codex cannot carry me ({{gtMethod:GtLMcpServerConfiguration>>#acpRefusalReasonFor:}}, {{gtMethod:GtLMcpServerConfiguration>>#codexRefusalReason}}); the MCP delivery asks it for each server ({{gtMethod:GtLMcpDelivery>>#problemsOfMcpServers:in:}}). The agent names my tools `mcp__<name>__<tool>`.

Values of secrets are never stored: a value refers to a variable of the agent environment as ${NAME}, a literal value under a name that looks like a secret's is a problem, and the variables I refer to are passed on to the agent ({{gtMethod:GtLWorkbench>>#agentEnvironmentEntriesFor:}}).

My subclasses are the kinds of server: {{gtClass:GtLAgentImageMcpServer}} (the agent image's own), {{gtClass:GtLHttpMcpServer}} and {{gtClass:GtLStdioMcpServer}}. A client adds a kind that the New session form offers with a class-side formLabel marked `<gtLWorkbenchFormChoice: n>`, or a known server with a fixed configuration, which the form lists with a checkbox, with a class-side default marked `<gtLWorkbenchKnownMcpServer: n>` ({{gtMethod:GtLWorkbench>>#knownMcpServers}}).
"
Class {
	#name : 'GtLMcpServerConfiguration',
	#superclass : 'GtLTypedRecord',
	#instVars : [
		'name'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'servers' }
GtLMcpServerConfiguration class >> allAvailableFor: aSpec in: aWorkbench [
	"Also the known servers of the workbench that the spec does not have."

	| theServers |
	theServers := self allOf: aSpec.
	^ theServers
		, (aWorkbench knownMcpServers
				reject: [ :aKnown | theServers anySatisfy: [ :each | each key = aKnown key ] ])
]

{ #category : 'servers' }
GtLMcpServerConfiguration class >> allOf: aSpec [
	"Also the image servers the agents do not get."

	^ (self imageServersOf: aSpec)
		, (aSpec mcpServers select: [ :each | each isResolved ]) asArray
]

{ #category : 'servers' }
GtLMcpServerConfiguration class >> enabledFor: aSpec [
	"The servers the agents of a work session get: the image's enabled MCP services, in service order, then the spec's other servers."

	^ ((self imageServersOf: aSpec)
		reject: [ :each | aSpec disabledMcpServices includes: each key ])
		, (aSpec mcpServers select: [ :each | each isResolved ]) asArray
]

{ #category : 'servers' }
GtLMcpServerConfiguration class >> imageServersOf: aSpec [
	^ (aSpec services select: [ :each | each isMcp ])
		collect: [ :each | GtLAgentImageMcpServer service: each ]
		as: Array
]

{ #category : 'testing' }
GtLMcpServerConfiguration class >> isAbstract [
	^ self == GtLMcpServerConfiguration
]

{ #category : 'testing' }
GtLMcpServerConfiguration class >> isSecretName: aString [
	^ #('TOKEN' 'KEY' 'SECRET' 'PASSWORD' 'AUTHORIZATION')
		anySatisfy: [ :each | aString asUppercase includesSubstring: each ]
]

{ #category : 'persistence' }
GtLMcpServerConfiguration class >> jsonRole [
	^ #mcpServer
]

{ #category : 'servers' }
GtLMcpServerConfiguration class >> knownOrderOf: aClass [
	^ ((aClass class compiledMethodAt: #default)
		pragmaAt: #gtLWorkbenchKnownMcpServer:) arguments first
]

{ #category : 'servers' }
GtLMcpServerConfiguration class >> knownServerClasses [
	"Each subclass whose class-side default carries <gtLWorkbenchKnownMcpServer: n>, in the order of n."

	^ ((self allSubclasses
		select: [ :each | 
			(each class compiledMethodAt: #default ifAbsent: [ nil ])
				ifNil: [ false ]
				ifNotNil: [ :aMethod | aMethod hasPragmaNamed: #gtLWorkbenchKnownMcpServer: ] ])
		asSortedCollection: [ :a :b | (self knownOrderOf: a) <= (self knownOrderOf: b) ])
		asArray
]

{ #category : 'editing' }
GtLMcpServerConfiguration class >> pairsFromLines: aString [
	"name=value per line; blank lines are skipped and a line without = is a name with an empty value."

	| thePairs |
	thePairs := OrderedDictionary new.
	(aString ifNil: [ '' ]) lines
		do: [ :aLine | 
			| anIndex |
			aLine trimBoth
				ifNotEmpty: [ :aTrimmed | 
					anIndex := aTrimmed indexOf: $=.
					anIndex = 0
						ifTrue: [ thePairs at: aTrimmed put: '' ]
						ifFalse: [ thePairs
								at: (aTrimmed copyFrom: 1 to: anIndex - 1) trimBoth
								put: (aTrimmed copyFrom: anIndex + 1 to: aTrimmed size) trimBoth ] ] ].
	^ thePairs
]

{ #category : 'validating' }
GtLMcpServerConfiguration class >> problemsOfAll: theServers [
	| theProblems |
	theProblems := OrderedCollection new.
	(theServers collect: [ :each | each name ]) asBag
		doWithOccurrences: [ :aName :aCount | aCount > 1 ifTrue: [ theProblems add: 'two MCP servers are named ' , aName ] ].
	^ theProblems asArray
]

{ #category : 'accessing' }
GtLMcpServerConfiguration class >> toolPrefixFor: aString [
	"Claude Code and the ACP adapter name a tool mcp__<server>__<tool>, with every character of the server name outside [A-Za-z0-9_-] replaced by _."

	^ 'mcp__'
		, (aString
				collect: [ :each | 
					(each isAlphaNumeric or: [ '_-' includes: each ])
						ifTrue: [ each ]
						ifFalse: [ $_ ] ])
]

{ #category : 'accessing' }
GtLMcpServerConfiguration class >> variableNameOf: aValue [
	"NAME when aValue is exactly ${NAME}, else nil."

	^ ((aValue beginsWith: '${')
		and: [ (aValue endsWith: '}') and: [ (aValue allButFirst: 2) allButLast notEmpty ] ])
		ifTrue: [ | aName |
			aName := (aValue allButFirst: 2) allButLast.
			(aName allSatisfy: [ :each | each isAlphaNumeric or: [ each = $_ ] ])
				ifTrue: [ aName ] ]
]

{ #category : 'accessing' }
GtLMcpServerConfiguration class >> variableNamesIn: aString [
	| theNames aStart anEnd |
	theNames := OrderedCollection new.
	aString ifNil: [ ^ theNames asArray ].
	aStart := aString indexOfSubCollection: '${'.
	[ aStart > 0 ]
		whileTrue: [ anEnd := aString indexOf: $} startingAt: aStart.
			anEnd = 0 ifTrue: [ ^ theNames asArray ].
			theNames add: (aString copyFrom: aStart + 2 to: anEnd - 1).
			aStart := aString indexOfSubCollection: '${' startingAt: anEnd ].
	^ theNames asArray
]

{ #category : 'entries' }
GtLMcpServerConfiguration >> acpEntryIn: aWorkSession [
	"My entry in the mcpServers of the ACP session/new request: headers and env as {name, value} pairs."

	^ self subclassResponsibility
]

{ #category : 'validating' }
GtLMcpServerConfiguration >> acpRefusalReasonFor: aMcpDelivery [
	"Why the ACP request (session/new) cannot carry me when aMcpDelivery puts the run's servers there, or nil."

	^ nil
]

{ #category : 'entries' }
GtLMcpServerConfiguration >> claudeEntryIn: aWorkSession [
	"The value of my key in the mcpServers of the --mcp-config file."

	^ self subclassResponsibility
]

{ #category : 'entries' }
GtLMcpServerConfiguration >> codexEntryIn: aWorkSession [
	"My table mcp_servers.<name> in the agent folder's .codex/config.toml. No value of the agent environment is written into the file: a ${NAME} goes by name only."

	^ self subclassResponsibility
]

{ #category : 'validating' }
GtLMcpServerConfiguration >> codexRefusalReason [
	"Why Codex's .codex/config.toml cannot carry me, or nil."

	^ nil
]

{ #category : 'views' }
GtLMcpServerConfiguration >> configurationText [
	"As the runs of Claude Code get me by default."

	^ self configurationTextFor: GtLClaudeCodeAgentKind new mcpDelivery
]

{ #category : 'views' }
GtLMcpServerConfiguration >> configurationTextFor: aMcpDelivery [
	"What each agent gets for me, the ACP part as aMcpDelivery puts me in the ACP request."

	^ String
		streamContents: [ :aStream | 
			aStream
				nextPutAll: 'Claude Code (--mcp-config), mcpServers.';
				nextPutAll: self name;
				nextPutAll: ':';
				cr;
				nextPutAll: (GtLCanonicalJson textOf: (self claudeEntryIn: nil));
				cr;
				cr;
				nextPutAll: 'ACP adapter (session/new), one of mcpServers:';
				cr;
				nextPutAll: ((self acpRefusalReasonFor: aMcpDelivery)
						ifNil: [ GtLCanonicalJson textOf: (self acpEntryIn: nil) ]);
				cr;
				cr;
				nextPutAll: 'Codex in Terminal (.codex/config.toml):';
				cr;
				nextPutAll: (self codexRefusalReason
						ifNil: [ (GtLTomlWriter
								toml: (OrderedDictionary new
										at: 'mcp_servers'
											put: (OrderedDictionary new
													at: self name put: (self codexEntryIn: nil);
													yourself);
										yourself)) withInternalLineEndings trimRight ]);
				cr;
				cr;
				nextPutAll: 'Tools: ';
				nextPutAll: self toolPrefix;
				nextPutAll: '__<tool>'.
			self referencedVariableNames
				ifNotEmpty: [ :theNames | 
					aStream
						cr;
						nextPutAll: 'Variables of the agent environment it refers to: ';
						nextPutAll: (', ' join: theNames) ] ]
]

{ #category : 'views' }
GtLMcpServerConfiguration >> gtConfigurationFor: aView [
	<gtView>
	^ aView textEditor
		title: 'Configuration';
		priority: 5;
		question: 'What exactly does each agent get for this MCP server: Claude Code, the ACP adapter and Codex?';
		text: [ self configurationText ]
]

{ #category : 'accessing' }
GtLMcpServerConfiguration >> hasNamePerPort [
	"Whether the name the agent sees has the port in it, so two work sessions never see the same name."

	^ false
]

{ #category : 'testing' }
GtLMcpServerConfiguration >> isEnabledIn: aSpec [
	^ aSpec mcpServers
		anySatisfy: [ :each | each isResolved and: [ each key = self key ] ]
]

{ #category : 'testing' }
GtLMcpServerConfiguration >> isServedByTheAgentImage [
	^ false
]

{ #category : 'accessing' }
GtLMcpServerConfiguration >> key [
	"What the spec, the run and the form name me by."

	^ self name
]

{ #category : 'accessing' }
GtLMcpServerConfiguration >> kindLabel [
	^ self subclassResponsibility
]

{ #category : 'accessing' }
GtLMcpServerConfiguration >> label [
	^ 'MCP server ' , self name
]

{ #category : 'accessing' }
GtLMcpServerConfiguration >> name [
	^ name ifNil: [ '' ]
]

{ #category : 'accessing' }
GtLMcpServerConfiguration >> name: aString [
	name := aString
]

{ #category : 'accessing' }
GtLMcpServerConfiguration >> namedValues [
	"The headers or environment entries, as name -> value associations."

	^ #()
]

{ #category : 'entries' }
GtLMcpServerConfiguration >> pairsOf: anAssociations [
	^ (anAssociations
		collect: [ :each | 
			OrderedDictionary new
				at: 'name' put: each key;
				at: 'value' put: each value;
				yourself ]) asArray
]

{ #category : 'printing' }
GtLMcpServerConfiguration >> printOn: aStream [
	aStream
		nextPutAll: self class name;
		nextPutAll: ' (';
		nextPutAll: self name;
		nextPut: $)
]

{ #category : 'accessing' }
GtLMcpServerConfiguration >> problemSubject [
	^ self name trimBoth
		ifEmpty: [ 'the MCP server' ]
		ifNotEmpty: [ :aName | 'the MCP server ' , aName ]
]

{ #category : 'validating' }
GtLMcpServerConfiguration >> problemsFor: aContext [
	| theProblems |
	theProblems := OrderedCollection new.
	self name trimBoth ifEmpty: [ theProblems add: 'an MCP server needs a name' ].
	self namedValues
		do: [ :each | 
			((self class isSecretName: each key)
				and: [ (self class variableNamesIn: each value) isEmpty ])
				ifTrue: [ theProblems
						add: each key , ' of ' , self problemSubject
								, ' is a literal secret: use ${NAME} and add the variable to the agent environment' ] ].
	^ theProblems asArray
]

{ #category : 'converting' }
GtLMcpServerConfiguration >> readSpecParameters: aDictionary [
	name := aDictionary at: 'name' ifAbsent: [ nil ]
]

{ #category : 'accessing' }
GtLMcpServerConfiguration >> referencedVariableNames [
	^ (self referencingValues
		flatCollect: [ :each | self class variableNamesIn: each ]) asOrderedCollection
		removeDuplicates;
		asArray
]

{ #category : 'accessing' }
GtLMcpServerConfiguration >> referencingValues [
	"The values that may refer to variables of the agent environment as ${NAME}."

	^ self namedValues collect: [ :each | each value ]
]

{ #category : 'accessing' }
GtLMcpServerConfiguration >> serverNameIn: aWorkSession [
	^ self name
]

{ #category : 'accessing' }
GtLMcpServerConfiguration >> summaryText [
	^ self name , ' (' , self kindLabel , ')'
]

{ #category : 'accessing' }
GtLMcpServerConfiguration >> toolNamesText [
	"How the Chat and the header name my tools, and the name the agent gives them (as in permission rules)."

	| aRawName |
	aRawName := self toolPrefix , '__<tool>'.
	^ (GtLSessionChatToolCall displayNameOf: aRawName) asRopedText
		, (('  ' , aRawName) asRopedText
				foreground: GtLTextStyles hintColor;
				yourself)
]

{ #category : 'accessing' }
GtLMcpServerConfiguration >> toolPrefix [
	^ self class toolPrefixFor: self name
]

{ #category : 'accessing' }
GtLMcpServerConfiguration >> whereText [
	^ self subclassResponsibility
]

{ #category : 'converting' }
GtLMcpServerConfiguration >> writeSpecParametersTo: aDictionary [
	aDictionary at: 'name' put: name
]
