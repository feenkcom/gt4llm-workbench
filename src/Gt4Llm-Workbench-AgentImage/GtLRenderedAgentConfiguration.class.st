"
I am agent-configuration.json: the agent configuration of one work session as the workbench image rendered it, for the agent image to write.

The workbench image knows the configuration (hooks, settings keys, the parts read from their pages) but not the ports the agent image binds; the agent image knows the ports and runs no workbench code. So the workbench image writes me into the session folder, next to session.json, at every start and at Refresh configuration ({{gtMethod:GtLRenderedAgentConfiguration>>#writeIn:}}), and the agent image's built-in writer ({{gtClass:GtLWorkbenchConfigurationWriter}}) reads me ({{gtMethod:GtLRenderedAgentConfiguration class>>#readFromDirectory:}}) and writes the agent folder from me.

My records are the contributions as data: file, key and list records, and imageMcpServer records, the shape of an MCP server of the agent image with {name}, {url} and {port} where {{gtMethod:GtLRenderedAgentConfiguration>>#contributionsIn:}} puts the server's name, URL and bound port. I also say the work session, the agent kind, when and by which code I was rendered, and a digest of the records, the same for the same configuration rendered again. A file of a newer format is refused with the reason; my format is a part of the image contract ({{gtClass:GtLImageContract}}).
"
Class {
	#name : 'GtLRenderedAgentConfiguration',
	#superclass : 'Object',
	#instVars : [
		'workSessionName',
		'agentKind',
		'renderedAt',
		'renderedBy',
		'digest',
		'records'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Agent',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Agent'
}

{ #category : 'accessing' }
GtLRenderedAgentConfiguration class >> fileName [
	^ 'agent-configuration.json'
]

{ #category : 'instance creation' }
GtLRenderedAgentConfiguration class >> fromDictionary: aDictionary [
	^ self new
		setWorkSessionName: (aDictionary at: 'workSession' ifAbsent: [ nil ])
		agentKind: (aDictionary at: 'agentKind' ifAbsent: [ nil ])
		records: (aDictionary at: 'contributions' ifAbsent: [ #() ]) asArray
		renderedAt: ((aDictionary at: 'renderedAt' ifAbsent: [ nil ])
				ifNotNil: [ :aString | DateAndTime fromString: aString ])
		renderedBy: (aDictionary at: 'renderedBy' ifAbsent: [ nil ])
]

{ #category : 'records' }
GtLRenderedAgentConfiguration class >> imageMcpServerRecordOf: aServiceName entry: anEntryDictionary enabling: anEnablingDictionary from: anOrigin [
	"The record of an MCP server of the agent image: the whole entry shape and the enabling list element, with {name}, {url} and {port} where the agent image puts the server's name, URL and bound port (contributionsIn:)."

	^ OrderedDictionary new
		at: 'kind' put: 'imageMcpServer';
		at: 'service' put: aServiceName;
		at: 'origin' put: anOrigin;
		at: 'entry' put: anEntryDictionary;
		at: 'enabling' put: anEnablingDictionary;
		yourself
]

{ #category : 'accessing' }
GtLRenderedAgentConfiguration class >> jsonFormat [
	<gtLJsonFormat: #record>
	^ GtLFileFormat
		named: self fileName
		version: 1
		migrations: #()
]

{ #category : 'instance creation' }
GtLRenderedAgentConfiguration class >> readFromDirectory: aSessionDirectory [
	"The configuration the workbench image rendered for the work session of aSessionDirectory, nil when it rendered none; a file of a newer format is an error that says so."

	| aFile aReading |
	aFile := aSessionDirectory / self fileName.
	aFile exists ifFalse: [ ^ nil ].
	aReading := self jsonFormat readFile: aFile.
	aReading isNewer
		ifTrue: [ ^ self error: self fileName , ': ' , (' ' join: aReading problems) ].
	^ self fromDictionary: aReading dictionary
]

{ #category : 'instance creation' }
GtLRenderedAgentConfiguration class >> workSessionName: aName agentKind: aType records: theRecords renderedBy: aDictionary [
	"theRecords: the dictionaries of the contributions (asDictionary) and of the imageMcpServer records (imageMcpServerRecordOf:entry:enabling:from:)."

	^ self new
		setWorkSessionName: aName
		agentKind: aType
		records: theRecords asArray
		renderedAt: DateAndTime now
		renderedBy: aDictionary
]

{ #category : 'accessing' }
GtLRenderedAgentConfiguration >> agentKind [
	^ agentKind
]

{ #category : 'converting' }
GtLRenderedAgentConfiguration >> asDictionary [
	^ OrderedDictionary new
		at: 'formatVersion' put: self class jsonFormat version;
		at: 'workSession' put: workSessionName;
		at: 'agentKind' put: agentKind;
		at: 'renderedAt' put: (renderedAt ifNotNil: [ :aTime | aTime printString ]);
		at: 'renderedBy' put: renderedBy;
		at: 'digest' put: digest;
		at: 'contributions' put: records;
		yourself
]

{ #category : 'contributions' }
GtLRenderedAgentConfiguration >> contributionsIn: aContext [
	"The contributions the agent image writes: the file, key and list records as they are, and the records of its MCP servers with their name, URL and bound port filled in."

	^ records
		flatCollect: [ :each | 
			| aKind |
			aKind := each at: 'kind' ifAbsent: [ nil ].
			aKind = 'file'
				ifTrue: [ {GtLAgentFileContribution fromDictionary: each} ]
				ifFalse: [ (#('key' 'list') includes: aKind)
						ifTrue: [ {GtLClaudeSettingsEntry fromDictionary: each} ]
						ifFalse: [ aKind = 'imageMcpServer'
								ifTrue: [ self imageMcpServerContributionsOf: each in: aContext ]
								ifFalse: [ self
										error: self class fileName , ' has a contribution of an unknown kind: '
												, aKind printString ] ] ] ]
]

{ #category : 'accessing' }
GtLRenderedAgentConfiguration >> digest [
	"Of the records only: the same configuration rendered again has the same digest."

	^ digest
]

{ #category : 'views' }
GtLRenderedAgentConfiguration >> gtRecordsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Records';
		priority: 10;
		question: 'Which files, settings keys and MCP servers did the workbench image render for the agent image to write into the agent folder, and where does each come from?';
		items: [ records ];
		column: 'Kind'
			text: [ :each | each at: 'kind' ifAbsent: [ '' ] ]
			width: 110;
		column: 'Where'
			text: [ :each | 
				(each at: 'kind' ifAbsent: [ nil ]) = 'file'
					ifTrue: [ each at: 'path' ]
					ifFalse: [ (each at: 'kind' ifAbsent: [ nil ]) = 'imageMcpServer'
							ifTrue: [ 'service ' , (each at: 'service') asString ]
							ifFalse: [ (each at: 'file') , ' ' , ('.' join: (each at: 'keys')) ] ] ];
		column: 'Origin' text: [ :each | each at: 'origin' ifAbsent: [ '' ] ]
]

{ #category : 'contributions' }
GtLRenderedAgentConfiguration >> imageMcpServerContributionsOf: aRecord in: aContext [
	"The entry and its enabling element, with the name, URL and port the service has in this image."

	| aService theValues anEntry anEnabling aServerEntry |
	aService := aRecord at: 'service'.
	theValues := OrderedDictionary new
			at: '{name}' put: (aContext mcpServerNameOf: aService);
			at: '{url}' put: (aContext mcpUrlOf: aService);
			at: '{port}' put: (aContext boundPortOf: aService) printString;
			yourself.
	anEntry := self resolved: (aRecord at: 'entry') with: theValues.
	anEnabling := self resolved: (aRecord at: 'enabling') with: theValues.
	aServerEntry := GtLClaudeSettingsEntry
			inFile: (anEntry at: 'file')
			keys: (anEntry at: 'keys')
			value: (anEntry at: 'value')
			from: (aRecord at: 'origin' ifAbsent: [ nil ]).
	aServerEntry
		setRewrittenEachRun: (anEntry at: 'rewrittenEachRun' ifAbsent: [ false ]).
	^ {aServerEntry.
		GtLClaudeSettingsListEntry
			inFile: (anEnabling at: 'file')
			keys: (anEnabling at: 'keys')
			value: {anEnabling at: 'element'}
			from: (aRecord at: 'origin' ifAbsent: [ nil ])}
]

{ #category : 'printing' }
GtLRenderedAgentConfiguration >> printOn: aStream [
	aStream
		nextPutAll: 'Agent configuration of ';
		nextPutAll: workSessionName asString;
		nextPutAll: ' (';
		print: records size;
		nextPutAll: ' records)'
]

{ #category : 'accessing' }
GtLRenderedAgentConfiguration >> records [
	^ records
]

{ #category : 'accessing' }
GtLRenderedAgentConfiguration >> renderedAt [
	^ renderedAt
]

{ #category : 'accessing' }
GtLRenderedAgentConfiguration >> renderedBy [
	^ renderedBy
]

{ #category : 'contributions' }
GtLRenderedAgentConfiguration >> resolved: aValue with: thePlaceholders [
	"aValue with every placeholder of thePlaceholders replaced by its value, in a text and in every text of a JSON value."

	aValue isString
		ifTrue: [ ^ thePlaceholders associations
				inject: aValue
				into: [ :aText :each | aText copyReplaceAll: each key with: each value ] ].
	aValue isDictionary
		ifTrue: [ ^ aValue collect: [ :each | self resolved: each with: thePlaceholders ] ].
	aValue isArray
		ifTrue: [ ^ aValue collect: [ :each | self resolved: each with: thePlaceholders ] ].
	^ aValue
]

{ #category : 'initialization' }
GtLRenderedAgentConfiguration >> setWorkSessionName: aName agentKind: aType records: theRecords renderedAt: aDateAndTime renderedBy: aDictionary [
	workSessionName := aName.
	agentKind := aType.
	records := theRecords.
	renderedAt := aDateAndTime.
	renderedBy := aDictionary.
	digest := GtLAtomicFile digestOf: (GtLAtomicFile jsonStringOf: theRecords)
]

{ #category : 'accessing' }
GtLRenderedAgentConfiguration >> workSessionName [
	^ workSessionName
]

{ #category : 'writing' }
GtLRenderedAgentConfiguration >> writeIn: aSessionDirectory [
	"Whole and atomically, next to session.json."

	(GtLAtomicFile on: aSessionDirectory / self class fileName)
		writeJson: self asDictionary
]
