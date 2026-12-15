"
I am an MCP server reached over HTTP at a URL, with optional headers whose secret values are ${NAME} references to the agent environment, and an optional headers helper, a command Claude Code runs for the headers (never a secret), which only Claude Code itself reads: an ACP request cannot carry it.
"
Class {
	#name : 'GtLHttpMcpServer',
	#superclass : 'GtLMcpServerConfiguration',
	#instVars : [
		'url',
		'headers',
		'headersHelper'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'accessing' }
GtLHttpMcpServer class >> formLabel [
	<gtLWorkbenchFormChoice: 20>
	^ 'HTTP MCP server…'
]

{ #category : 'persistence' }
GtLHttpMcpServer class >> jsonType [
	^ 'http'
]

{ #category : 'entries' }
GtLHttpMcpServer >> acpEntryIn: aWorkSession [
	^ OrderedDictionary new
		at: 'type' put: 'http';
		at: 'name' put: self name;
		at: 'url' put: self url;
		at: 'headers' put: (self pairsOf: self headers associations);
		yourself
]

{ #category : 'validating' }
GtLHttpMcpServer >> acpRefusalReason [
	^ self headersHelper
		ifNotNil: [ 'the headers helper of ' , self problemSubject
				, ' needs Claude in Terminal or the agent folder''s .mcp.json: the ACP request cannot carry it' ]
]

{ #category : 'entries' }
GtLHttpMcpServer >> claudeEntryIn: aWorkSession [
	| anEntry |
	anEntry := OrderedDictionary new
			at: 'type' put: 'http';
			at: 'url' put: self url;
			yourself.
	self headers
		ifNotEmpty: [ :theHeaders | anEntry at: 'headers' put: theHeaders copy ].
	self headersHelper
		ifNotNil: [ :aCommand | anEntry at: 'headersHelper' put: aCommand ].
	^ anEntry
]

{ #category : 'accessing' }
GtLHttpMcpServer >> formChoice [
	^ #http
]

{ #category : 'editing' }
GtLHttpMcpServer >> formFields [
	"What the New session form's inline editor edits: the field's selector and its caption."

	^ {#name -> 'Name (the agent sees mcp__<name>__<tool>)'.
		#url -> 'URL'.
		#headersText -> 'Headers, one name=value per line (secrets as ${NAME})'.
		#headersHelperText -> 'Headers helper: a command printing them as JSON'}
]

{ #category : 'accessing' }
GtLHttpMcpServer >> header: aName value: aString [
	self headers at: aName put: aString
]

{ #category : 'accessing' }
GtLHttpMcpServer >> headers [
	^ headers ifNil: [ headers := OrderedDictionary new ]
]

{ #category : 'accessing' }
GtLHttpMcpServer >> headersHelper [
	"A command Claude Code runs to get the headers (a JSON object on its standard output), such as a token helper script; a command, never a secret. Nil for none."

	^ headersHelper
]

{ #category : 'accessing' }
GtLHttpMcpServer >> headersHelper: aStringOrNil [
	headersHelper := (aStringOrNil isNil or: [ aStringOrNil trimBoth isEmpty ])
			ifFalse: [ aStringOrNil trimBoth ]
]

{ #category : 'editing' }
GtLHttpMcpServer >> headersHelperText [
	^ self headersHelper ifNil: [ '' ]
]

{ #category : 'editing' }
GtLHttpMcpServer >> headersHelperText: aString [
	self headersHelper: aString
]

{ #category : 'editing' }
GtLHttpMcpServer >> headersText [
	^ String cr
		join: (self headers associations collect: [ :each | each key , '=' , each value ])
]

{ #category : 'editing' }
GtLHttpMcpServer >> headersText: aString [
	headers := self class pairsFromLines: aString
]

{ #category : 'accessing' }
GtLHttpMcpServer >> kindLabel [
	^ 'HTTP'
]

{ #category : 'accessing' }
GtLHttpMcpServer >> namedValues [
	^ self headers associations
]

{ #category : 'validating' }
GtLHttpMcpServer >> problemsFor: aContext [
	^ (super problemsFor: aContext)
		, (self url trimBoth
				ifEmpty: [ {self problemSubject , ' needs a URL'} ]
				ifNotEmpty: [ #() ])
]

{ #category : 'converting' }
GtLHttpMcpServer >> readSpecParameters: aDictionary [
	super readSpecParameters: aDictionary.
	url := aDictionary at: 'url' ifAbsent: [ nil ].
	headers := OrderedDictionary new.
	(aDictionary at: 'headers' ifAbsent: [ Dictionary new ])
		keysAndValuesDo: [ :aKey :aValue | headers at: aKey put: aValue ].
	self headersHelper: (aDictionary at: 'headersHelper' ifAbsent: [ nil ])
]

{ #category : 'accessing' }
GtLHttpMcpServer >> referencingValues [
	^ {self url} , super referencingValues
]

{ #category : 'accessing' }
GtLHttpMcpServer >> url [
	^ url ifNil: [ '' ]
]

{ #category : 'accessing' }
GtLHttpMcpServer >> url: aString [
	url := aString
]

{ #category : 'accessing' }
GtLHttpMcpServer >> whereText [
	^ self url
]

{ #category : 'converting' }
GtLHttpMcpServer >> writeSpecParametersTo: aDictionary [
	"The headers helper only when there is one, so earlier records stay as they were."

	super writeSpecParametersTo: aDictionary.
	aDictionary
		at: 'url' put: url;
		at: 'headers' put: self headers copy.
	self headersHelper
		ifNotNil: [ :aCommand | aDictionary at: 'headersHelper' put: aCommand ]
]
