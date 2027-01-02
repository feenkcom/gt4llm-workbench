"
I am an MCP server that the agent reaches over HTTP at a URL.

My headers are name=value pairs, and a secret is written as ${NAME}, a variable of the agent environment, never as its value. A headers helper is a command Claude Code runs to get the headers, such as a token script, and never a secret: only Claude Code reads it, from its MCP configuration file or the folder's .mcp.json. An ACP request and Codex's -c mcp_servers table cannot carry it, so a server with one is refused there with the remedy ({{gtMethod:GtLHttpMcpServer>>#acpRefusalReasonFor:}}, {{gtMethod:GtLHttpMcpServer>>#codexRefusalReason}}).

Codex in a terminal reads me from the -c mcp_servers table of its command line, which expands no ${NAME}: a header reaches it from the agent environment only as one ${NAME}, or as Bearer ${NAME} for Authorization ({{gtMethod:GtLHttpMcpServer>>#codexEntryIn:}}), and a URL that refers to the environment is refused. Through ACP the request carries my headers ({{gtMethod:GtLCodexMcpDelivery>>#problemsOfMcpServers:in:}}).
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
GtLHttpMcpServer class >> bearerVariableNameOf: aHeaderName value: aValue [
	"NAME when the header is Authorization: Bearer ${NAME}, else nil."

	(aHeaderName asLowercase = 'authorization'
		and: [ aValue beginsWith: 'Bearer ' ]) ifFalse: [ ^ nil ].
	^ GtLMcpServerConfiguration variableNameOf: (aValue allButFirst: 7) trimBoth
]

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
GtLHttpMcpServer >> acpRefusalReasonFor: aMcpDelivery [
	^ self headersHelper
		ifNotNil: [ 'the headers helper of ' , self problemSubject , ' needs '
				, aMcpDelivery headersHelperRemedy , ': the ACP request cannot carry it' ]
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

{ #category : 'entries' }
GtLHttpMcpServer >> codexEntryIn: aWorkSession [
	"url, then the headers: an Authorization header Bearer ${NAME} goes as bearer_token_env_var, a header that is one ${NAME} by name (env_http_headers), a literal one as it is (http_headers). codexRefusalReason refuses the other references."

	| anEntry theLiterals theByName |
	anEntry := OrderedDictionary new
			at: 'url' put: self url;
			yourself.
	theLiterals := OrderedDictionary new.
	theByName := OrderedDictionary new.
	self headers
		keysAndValuesDo: [ :aName :aValue | 
			(self class bearerVariableNameOf: aName value: aValue)
				ifNotNil: [ :aVariable | anEntry at: 'bearer_token_env_var' put: aVariable ]
				ifNil: [ (self class variableNameOf: aValue)
						ifNil: [ theLiterals at: aName put: aValue ]
						ifNotNil: [ :aVariable | theByName at: aName put: aVariable ] ] ].
	theLiterals ifNotEmpty: [ anEntry at: 'http_headers' put: theLiterals ].
	theByName ifNotEmpty: [ anEntry at: 'env_http_headers' put: theByName ].
	^ anEntry
]

{ #category : 'validating' }
GtLHttpMcpServer >> codexRefusalReason [
	"Codex expands no ${NAME}: a header goes by name only when it is one ${NAME}, or Bearer ${NAME} for Authorization."

	self headersHelper
		ifNotNil: [ ^ 'the headers helper of ' , self problemSubject
				, ' needs Claude Code in Terminal: Codex''s mcp_servers override (-c) cannot carry it' ].
	(self class variableNamesIn: self url)
		ifNotEmpty: [ ^ 'the URL of ' , self problemSubject
				, ' refers to the agent environment (${NAME}): Codex''s mcp_servers override (-c) cannot expand it' ].
	self headers
		keysAndValuesDo: [ :aName :aValue | 
			((self class variableNamesIn: aValue) notEmpty
				and: [ (self class variableNameOf: aValue) isNil
						and: [ (self class bearerVariableNameOf: aName value: aValue) isNil ] ])
				ifTrue: [ ^ 'the header ' , aName , ' of ' , self problemSubject , ' is ' , aValue
						, ': Codex takes a header from the agent environment only as one ${NAME}, or Bearer ${NAME} for Authorization' ] ].
	^ nil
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
