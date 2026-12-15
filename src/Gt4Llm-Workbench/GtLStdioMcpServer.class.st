"
I am an MCP server the agent starts as a command and talks to through stdin and stdout; it runs with the agent's home and folder, and its environment values may be ${NAME} references to the agent environment.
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
