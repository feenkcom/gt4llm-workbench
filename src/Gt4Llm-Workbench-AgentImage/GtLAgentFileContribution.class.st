"
I am a whole file that a writer of the agent configuration wants in the agent folder: its path relative to the folder, its contents and the writer it comes from.

The keys of the folder's Claude settings files are contributions too ({{gtClass:GtLClaudeSettingsEntry}}, {{gtClass:GtLClaudeSettingsListEntry}}). A writer answers both kinds ({{gtMethod:GtLImageAgentConfigurationWriter>>#contributionsIn:}}), and a {{gtClass:GtLAgentConfigurationPlan}} decides what happens to each. I travel in agent-configuration.json as a record of kind file ({{gtMethod:GtLAgentFileContribution>>#asDictionary}}).
"
Class {
	#name : 'GtLAgentFileContribution',
	#superclass : 'Object',
	#instVars : [
		'path',
		'contents',
		'origin'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Agent',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLAgentFileContribution class >> fromDictionary: aDictionary [
	"A record of agent-configuration.json (GtLRenderedAgentConfiguration)."

	^ self
		path: (aDictionary at: 'path')
		contents: (aDictionary at: 'contents')
		from: (aDictionary at: 'origin' ifAbsent: [ nil ])
]

{ #category : 'instance creation' }
GtLAgentFileContribution class >> path: aRelativePath contents: aString from: anOrigin [
	^ self new
		setPath: aRelativePath
		contents: aString
		origin: anOrigin
]

{ #category : 'converting' }
GtLAgentFileContribution >> asDictionary [
	"My record in agent-configuration.json."

	^ OrderedDictionary new
		at: 'kind' put: 'file';
		at: 'path' put: path;
		at: 'contents' put: contents;
		at: 'origin' put: origin asString;
		yourself
]

{ #category : 'accessing' }
GtLAgentFileContribution >> contents [
	^ contents
]

{ #category : 'testing' }
GtLAgentFileContribution >> isFileContribution [
	^ true
]

{ #category : 'accessing' }
GtLAgentFileContribution >> origin [
	^ origin
]

{ #category : 'accessing' }
GtLAgentFileContribution >> path [
	^ path
]

{ #category : 'printing' }
GtLAgentFileContribution >> printOn: aStream [
	aStream
		nextPutAll: path;
		nextPutAll: ' from ';
		nextPutAll: origin asString
]

{ #category : 'initialization' }
GtLAgentFileContribution >> setPath: aRelativePath contents: aString origin: anOrigin [
	path := aRelativePath.
	contents := aString.
	origin := anOrigin
]
