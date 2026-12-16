"
I am an MCP server reached over HTTP at a URL, with optional headers whose secret values are ${NAME} references to the agent environment, and an optional headers helper, a command Claude Code runs for the headers (never a secret), which only Claude Code itself reads: neither an ACP request nor Codex's .codex/config.toml can carry it.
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
				, ' needs Claude Code in Terminal: Codex''s .codex/config.toml cannot carry it' ].
	(self class variableNamesIn: self url)
		ifNotEmpty: [ ^ 'the URL of ' , self problemSubject
				, ' refers to the agent environment (${NAME}): Codex''s .codex/config.toml cannot expand it' ].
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
