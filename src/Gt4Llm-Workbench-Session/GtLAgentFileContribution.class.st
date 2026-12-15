"
I am a whole file that a writer of the session image wants in the agent folder: its path relative to the folder, its contents and the writer I come from. Keys of the folder's Claude settings files are contributions too, as GtLClaudeSettingsEntry and GtLClaudeSettingsListEntry; a GtLAgentConfigurationPlan decides what happens to each.
"
Class {
	#name : 'GtLAgentFileContribution',
	#superclass : 'Object',
	#instVars : [
		'path',
		'contents',
		'origin'
	],
	#category : 'Gt4Llm-Workbench-Session-Agent',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLAgentFileContribution class >> path: aRelativePath contents: aString from: anOrigin [
	^ self new
		setPath: aRelativePath
		contents: aString
		origin: anOrigin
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
