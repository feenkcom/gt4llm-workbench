"
I am the startup step with which a session image writes an agent configuration itself, at every start once its services are bound, so that the configuration names the ports the image really bound. I ask my writer for its contributions, plan them with the record of this work session and writer type (GtLAgentConfigurationPlan), apply the plan and note its rows in my trace; a file the user edited is kept or, with editedFiles #replace, replaced with a backup. My failure is fatal with a client's writer, and only shown in the status with the built-in one. Refresh configuration runs me again in a running image, and then also restores the keys and list elements the user removed.
"
Class {
	#name : 'GtLWriteAgentConfigurationStep',
	#superclass : 'GtLStartupStep',
	#instVars : [
		'writer',
		'editedFiles',
		'fatal'
	],
	#category : 'Gt4Llm-Workbench-Session-Image',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Image'
}

{ #category : 'persistence' }
GtLWriteAgentConfigurationStep class >> jsonType [
	^ 'writeAgentConfiguration'
]

{ #category : 'instance creation' }
GtLWriteAgentConfigurationStep class >> writer: anImageAgentConfigurationWriter [
	^ self new writer: anImageAgentConfigurationWriter
]

{ #category : 'running' }
GtLWriteAgentConfigurationStep >> apply: aPlan vmSession: anId [
	^ aPlan applyAs: writer label vmSession: anId
]

{ #category : 'accessing' }
GtLWriteAgentConfigurationStep >> editedFiles [
	"#keep: a file the user edited since the session image wrote it stays; #replace: it is backed up and written again."

	^ editedFiles ifNil: [ #keep ]
]

{ #category : 'accessing' }
GtLWriteAgentConfigurationStep >> editedFiles: aSymbol [
	editedFiles := aSymbol
]

{ #category : 'accessing' }
GtLWriteAgentConfigurationStep >> fatal: aBooleanOrNil [
	fatal := aBooleanOrNil
]

{ #category : 'views' }
GtLWriteAgentConfigurationStep >> gtStepFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Step';
		priority: 10;
		question: 'Which writer does this step run at every start, what does it do with a file the user edited, does its failure stop the image, and under which record of the agent folder does it write?';
		items: [ {'Writer' -> (writer ifNil: [ 'none' ] ifNotNil: [ writer label ]).
				'Writer type' -> (writer ifNil: [ '' ] ifNotNil: [ writer class jsonType ]).
				'Edited files' -> self editedFiles.
				'Fatal' -> self isFatal printString.
				'Record'
					-> (writer ifNil: [ '' ] ifNotNil: [ '<work session>/' , writer class jsonType ])} ];
		column: 'Entry'
			text: [ :each | each key ]
			width: 120;
		column: 'Value' text: [ :each | each value ]
]

{ #category : 'testing' }
GtLWriteAgentConfigurationStep >> isAgentConfigurationStep [
	^ true
]

{ #category : 'accessing' }
GtLWriteAgentConfigurationStep >> isFatal [
	"Whether my failure stops the image; unless the step says (fatal:), a failure of the built-in writer shows in the status and the step's trace without stopping the image, as the manager's own writes at Create never block a start, and a client's writer is fatal."

	^ fatal ifNil: [ self writesBuiltInConfiguration not ]
]

{ #category : 'accessing' }
GtLWriteAgentConfigurationStep >> label [
	^ writer
		ifNil: [ 'Write the agent configuration' ]
		ifNotNil: [ 'Write the agent configuration (' , writer label , ')' ]
]

{ #category : 'running' }
GtLWriteAgentConfigurationStep >> planIn: aStartupRun [
	^ self planWith: (GtLAgentConfigurationContext run: aStartupRun)
]

{ #category : 'running' }
GtLWriteAgentConfigurationStep >> planWith: aContext [
	"From the agent folder's manifests as they are on disk now, with the record of this work session and writer type."

	writer
		ifNil: [ ^ self error: 'the step names no writer of the agent configuration' ].
	aContext agentFolder rereadManifest.
	^ GtLAgentConfigurationPlan
		of: (writer contributionsIn: aContext)
		for: (self recordIn: aContext)
		editedFiles: self editedFiles
]

{ #category : 'validating' }
GtLWriteAgentConfigurationStep >> problemsFor: aContext [
	^ writer
		ifNil: [ {'the step names no writer: give it the writer of the agent configuration (its writer key)'} ]
		ifNotNil: [ #() ]
]

{ #category : 'converting' }
GtLWriteAgentConfigurationStep >> readSpecParameters: aDictionary [
	"A step without editedFiles keeps the files the user edited; one without fatal is fatal with a client's writer only."

	writer := GtLImageAgentConfigurationWriter
			fromSpecDictionary: (aDictionary at: 'writer' ifAbsent: [ nil ]).
	editedFiles := (aDictionary at: 'editedFiles' ifAbsent: [ nil ])
			ifNotNil: [ :aString | aString asSymbol ].
	fatal := self boolean: 'fatal' in: aDictionary
]

{ #category : 'running' }
GtLWriteAgentConfigurationStep >> recordIn: aContext [
	^ aContext agentFolder
		imageRecordFor: aContext workSessionName
		writer: writer class jsonType
]

{ #category : 'running' }
GtLWriteAgentConfigurationStep >> runIn: aStartupRun [
	"The plan's rows go into my trace; the last plan stays inspectable in the run, also when applying it fails."

	| aPlan |
	aPlan := self planIn: aStartupRun.
	aStartupRun keep: aPlan as: self label.
	(self apply: aPlan vmSession: aStartupRun vmSessionId)
		do: [ :each | aStartupRun log: each text ]
]

{ #category : 'accessing' }
GtLWriteAgentConfigurationStep >> subStrategies [
	^ writer ifNil: [ #() ] ifNotNil: [ {writer} ]
]

{ #category : 'converting' }
GtLWriteAgentConfigurationStep >> writeSpecParametersTo: aDictionary [
	writer ifNotNil: [ aDictionary at: 'writer' put: writer asSpecDictionary ].
	self editedFiles = #keep
		ifFalse: [ aDictionary at: 'editedFiles' put: self editedFiles ].
	fatal ifNotNil: [ aDictionary at: 'fatal' put: fatal ]
]

{ #category : 'running' }
GtLWriteAgentConfigurationStep >> writeWith: aContext [
	"Plans and applies at once, as a start does; answers the plan."

	| aPlan |
	aPlan := self planWith: aContext.
	self apply: aPlan vmSession: aContext vmSessionId.
	^ aPlan
]

{ #category : 'accessing' }
GtLWriteAgentConfigurationStep >> writer [
	^ writer
]

{ #category : 'accessing' }
GtLWriteAgentConfigurationStep >> writer: anImageAgentConfigurationWriter [
	writer := anImageAgentConfigurationWriter
]

{ #category : 'testing' }
GtLWriteAgentConfigurationStep >> writesBuiltInConfiguration [
	^ writer notNil and: [ writer writesBuiltInConfiguration ]
]
