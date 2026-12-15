"
I am one variable of an agent's environment: its name, where it comes from (the work session, the agent's setup or settings, an MCP server, the agent home), whether it is inherited from the manager, a literal, removed, or read by Claude Code from the agent folder's Claude settings (then not passed), and its value at launch. Inherited values are never shown: they can be secrets.
"
Class {
	#name : 'GtLAgentEnvironmentEntry',
	#superclass : 'Object',
	#instVars : [
		'name',
		'source',
		'value',
		'origin'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLAgentEnvironmentEntry class >> name: aName inSettings: aSettingsEntry [
	"A variable Claude Code takes from the env of the agent folder's Claude settings: shown here, not passed through the environment."

	^ self new
		setName: aName
		source: #settingsFile
		value: aSettingsEntry value
		origin: aSettingsEntry origin , ', ' , aSettingsEntry fileName
]

{ #category : 'instance creation' }
GtLAgentEnvironmentEntry class >> name: aName inherited: aValueOrNil from: anOrigin [
	^ self new
		setName: aName
		source: #inherited
		value: aValueOrNil
		origin: anOrigin
]

{ #category : 'instance creation' }
GtLAgentEnvironmentEntry class >> name: aName literal: aValue from: anOrigin [
	^ self new
		setName: aName
		source: #literal
		value: aValue
		origin: anOrigin
]

{ #category : 'instance creation' }
GtLAgentEnvironmentEntry class >> removed: aName from: anOrigin [
	^ self new
		setName: aName
		source: #removed
		value: nil
		origin: anOrigin
]

{ #category : 'testing' }
GtLAgentEnvironmentEntry >> isPassed [
	^ (#(#removed #settingsFile) includes: source) not and: [ value notNil ]
]

{ #category : 'accessing' }
GtLAgentEnvironmentEntry >> name [
	^ name
]

{ #category : 'accessing' }
GtLAgentEnvironmentEntry >> origin [
	^ origin
]

{ #category : 'printing' }
GtLAgentEnvironmentEntry >> printOn: aStream [
	aStream
		nextPutAll: name;
		nextPutAll: ' (';
		nextPutAll: source;
		nextPutAll: ', ';
		nextPutAll: origin;
		nextPut: $)
]

{ #category : 'initialization' }
GtLAgentEnvironmentEntry >> setName: aName source: aSymbol value: aValueOrNil origin: anOrigin [
	name := aName.
	source := aSymbol.
	value := aValueOrNil.
	origin := anOrigin
]

{ #category : 'accessing' }
GtLAgentEnvironmentEntry >> source [
	^ source
]

{ #category : 'accessing' }
GtLAgentEnvironmentEntry >> value [
	^ value
]

{ #category : 'printing' }
GtLAgentEnvironmentEntry >> valueText [
	"An inherited value is not shown: it can be a secret. A key of the agent folder's settings is shown in the Claude settings view, with what the folder holds."

	source = #removed ifTrue: [ ^ 'removed: not passed' ].
	source = #literal ifTrue: [ ^ value ].
	source = #settingsFile
		ifTrue: [ ^ 'from the agent folder''s Claude settings, not passed (see Claude settings)' ].
	^ value
		ifNil: [ 'not in the manager''s environment: not passed' ]
		ifNotNil: [ 'inherited from the manager' ]
]
