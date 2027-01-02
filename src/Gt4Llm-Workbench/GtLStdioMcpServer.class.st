"
I am an MCP server that the agent starts as a command and talks to through its standard input and output.

I hold the command, its arguments and its environment; a secret value is written as ${NAME}, a variable of the agent environment. The command runs with the agent's home and folder. Codex expands no ${NAME}: it forwards a variable only under its own name (NAME=${NAME}), and a server that needs more is refused for Codex in a terminal ({{gtMethod:GtLStdioMcpServer>>#codexRefusalReason}}).
"
Class {
	#name : 'GtLStdioMcpServer',
	#superclass : 'GtLMcpServerConfiguration',
	#instVars : [
		'command',
		'arguments',
		'environment'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'accessing' }
GtLStdioMcpServer class >> formLabel [
	<gtLWorkbenchFormChoice: 30>
	^ 'Command (stdio) MCP server…'
]

{ #category : 'persistence' }
GtLStdioMcpServer class >> jsonType [
	^ 'stdio'
]

{ #category : 'entries' }
GtLStdioMcpServer >> acpEntryIn: aWorkSession [
	"The ACP adapter takes a stdio server as an entry without a type."

	^ OrderedDictionary new
		at: 'name' put: self name;
		at: 'command' put: self command;
		at: 'args' put: self arguments;
		at: 'env' put: (self pairsOf: self environment associations);
		yourself
]

{ #category : 'accessing' }
GtLStdioMcpServer >> arguments [
	^ arguments ifNil: [ #() ]
]

{ #category : 'accessing' }
GtLStdioMcpServer >> arguments: aCollection [
	arguments := aCollection asArray
]

{ #category : 'editing' }
GtLStdioMcpServer >> argumentsText [
	^ String cr join: self arguments
]

{ #category : 'editing' }
GtLStdioMcpServer >> argumentsText: aString [
	arguments := ((aString ifNil: [ '' ]) lines collect: [ :each | each trimBoth ])
			reject: [ :each | each isEmpty ]
]

{ #category : 'entries' }
GtLStdioMcpServer >> claudeEntryIn: aWorkSession [
	| anEntry |
	anEntry := OrderedDictionary new
			at: 'type' put: 'stdio';
			at: 'command' put: self command;
			at: 'args' put: self arguments;
			yourself.
	self environment
		ifNotEmpty: [ :theEntries | anEntry at: 'env' put: theEntries copy ].
	^ anEntry
]

{ #category : 'entries' }
GtLStdioMcpServer >> codexEntryIn: aWorkSession [
	"command and args; a variable referred to under its own name is forwarded by name (env_vars), a literal value is set as it is (env), as in Claude's .mcp.json; problemsFor: refuses a literal whose name looks like a secret's (isSecretName:: TOKEN, KEY, SECRET, PASSWORD, AUTHORIZATION), not every secret. codexRefusalReason refuses the other references."

	| anEntry theLiterals theForwarded |
	anEntry := OrderedDictionary new
			at: 'command' put: self command;
			at: 'args' put: self arguments asArray;
			yourself.
	theLiterals := OrderedDictionary new.
	theForwarded := OrderedCollection new.
	self environment
		keysAndValuesDo: [ :aName :aValue | 
			(self class variableNamesIn: aValue)
				ifEmpty: [ theLiterals at: aName put: aValue ]
				ifNotEmpty: [ theForwarded add: aName ] ].
	theLiterals ifNotEmpty: [ anEntry at: 'env' put: theLiterals ].
	theForwarded ifNotEmpty: [ anEntry at: 'env_vars' put: theForwarded asArray ].
	^ anEntry
]

{ #category : 'validating' }
GtLStdioMcpServer >> codexRefusalReason [
	"Codex expands no ${NAME}: it forwards a variable of the agent environment only under its own name (env_vars)."

	({self command} , self arguments
		anySatisfy: [ :each | (self class variableNamesIn: each) notEmpty ])
		ifTrue: [ ^ 'the command of ' , self problemSubject
				, ' refers to the agent environment (${NAME}): Codex''s mcp_servers override (-c) cannot expand it' ].
	self environment
		keysAndValuesDo: [ :aName :aValue | 
			((self class variableNamesIn: aValue) notEmpty
				and: [ (self class variableNameOf: aValue) ~= aName ])
				ifTrue: [ ^ aName , ' of ' , self problemSubject , ' is ' , aValue
						, ': Codex forwards a variable only under its own name (' , aName , '=${'
						, aName , '})' ] ].
	^ nil
]

{ #category : 'accessing' }
GtLStdioMcpServer >> command [
	^ command ifNil: [ '' ]
]

{ #category : 'accessing' }
GtLStdioMcpServer >> command: aString [
	command := aString
]

{ #category : 'accessing' }
GtLStdioMcpServer >> environment [
	^ environment ifNil: [ environment := OrderedDictionary new ]
]

{ #category : 'accessing' }
GtLStdioMcpServer >> environmentAt: aName put: aString [
	self environment at: aName put: aString
]

{ #category : 'editing' }
GtLStdioMcpServer >> environmentText [
	^ String cr
		join: (self environment associations collect: [ :each | each key , '=' , each value ])
]

{ #category : 'editing' }
GtLStdioMcpServer >> environmentText: aString [
	environment := self class pairsFromLines: aString
]

{ #category : 'accessing' }
GtLStdioMcpServer >> formChoice [
	^ #stdio
]

{ #category : 'editing' }
GtLStdioMcpServer >> formFields [
	^ {#name -> 'Name (the agent sees mcp__<name>__<tool>)'.
		#command -> 'Command'.
		#argumentsText -> 'Arguments, one per line'.
		#environmentText
			-> 'Environment, one name=value per line (secrets as ${NAME})'}
]

{ #category : 'accessing' }
GtLStdioMcpServer >> kindLabel [
	^ 'stdio'
]

{ #category : 'accessing' }
GtLStdioMcpServer >> namedValues [
	^ self environment associations
]

{ #category : 'validating' }
GtLStdioMcpServer >> problemsFor: aContext [
	^ (super problemsFor: aContext)
		, (self command trimBoth
				ifEmpty: [ {self problemSubject , ' needs a command'} ]
				ifNotEmpty: [ #() ])
]

{ #category : 'converting' }
GtLStdioMcpServer >> readSpecParameters: aDictionary [
	super readSpecParameters: aDictionary.
	command := aDictionary at: 'command' ifAbsent: [ nil ].
	arguments := (aDictionary at: 'arguments' ifAbsent: [ #() ]) asArray.
	environment := OrderedDictionary new.
	(aDictionary at: 'environment' ifAbsent: [ Dictionary new ])
		keysAndValuesDo: [ :aKey :aValue | environment at: aKey put: aValue ]
]

{ #category : 'accessing' }
GtLStdioMcpServer >> referencingValues [
	^ {self command} , self arguments , super referencingValues
]

{ #category : 'accessing' }
GtLStdioMcpServer >> whereText [
	^ ' ' join: {self command} , self arguments
]

{ #category : 'converting' }
GtLStdioMcpServer >> writeSpecParametersTo: aDictionary [
	super writeSpecParametersTo: aDictionary.
	aDictionary
		at: 'command' put: command;
		at: 'arguments' put: self arguments;
		at: 'environment' put: self environment copy
]
