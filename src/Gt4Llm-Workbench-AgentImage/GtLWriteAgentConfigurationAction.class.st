"
I am the startup step with which an agent image writes the agent's configuration into the agent folder, at every start once its services are bound.

The agent image writes it, not the workbench image, because only the image knows the ports it bound. I ask my writer ({{gtClass:GtLImageAgentConfigurationWriter}}) for its contributions, plan them with the record of this work session and writer type ({{gtClass:GtLAgentConfigurationPlan}}), apply the plan and log its rows. A file the user edited since it was written is kept, or, with editedFiles #replace, backed up and written again.

With the built-in writer ({{gtClass:GtLWorkbenchConfigurationWriter}}, which writes what the workbench image rendered) my failure is not fatal: the image becomes ready and the workbench image shows the failed step as a problem of the work session. With a client's writer it is fatal, unless the record says otherwise ({{gtMethod:GtLWriteAgentConfigurationAction>>#isFatal}}).

Refresh configuration runs me again in a running image as a single-step run ({{gtMethod:GtLAgentImageStartup>>#rewriteAgentConfigurationDryRun:causedBy:}}); then I also write again the keys and list elements the user removed, and my output rows are the rows applied.
"
Class {
	#name : 'GtLWriteAgentConfigurationAction',
	#superclass : 'GtLStartupAction',
	#instVars : [
		'writer',
		'editedFiles',
		'fatal'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Image',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Image'
}

{ #category : 'accessing' }
GtLWriteAgentConfigurationAction class >> builtInLabel [
	"The label of the built-in writer's step, as the agent image's status names it: the workbench reads its failure as the work session's problem 'Agent configuration'."

	^ (self writer: GtLWorkbenchConfigurationWriter new) label
]

{ #category : 'persistence' }
GtLWriteAgentConfigurationAction class >> jsonType [
	^ 'writeAgentConfiguration'
]

{ #category : 'instance creation' }
GtLWriteAgentConfigurationAction class >> writer: anImageAgentConfigurationWriter [
	^ self new writer: anImageAgentConfigurationWriter
]

{ #category : 'running' }
GtLWriteAgentConfigurationAction >> apply: aPlan vmSession: anId [
	^ aPlan applyAs: writer label vmSession: anId
]

{ #category : 'accessing' }
GtLWriteAgentConfigurationAction >> editedFiles [
	"#keep: a file the user edited since the agent image wrote it stays; #replace: it is backed up and written again."

	^ editedFiles ifNil: [ #keep ]
]

{ #category : 'accessing' }
GtLWriteAgentConfigurationAction >> editedFiles: aSymbol [
	editedFiles := aSymbol
]

{ #category : 'accessing' }
GtLWriteAgentConfigurationAction >> fatal: aBooleanOrNil [
	fatal := aBooleanOrNil
]

{ #category : 'views' }
GtLWriteAgentConfigurationAction >> gtStepFor: aView [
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
GtLWriteAgentConfigurationAction >> isAgentConfigurationStep [
	^ true
]

{ #category : 'accessing' }
GtLWriteAgentConfigurationAction >> isFatal [
	"Whether my failure stops the image; unless the step says (fatal:), a failure of the built-in writer is not fatal: the image becomes ready, and its failed step is the work session's problem 'Agent configuration' (GtLWorkSession>>#agentConfigurationProblem); a client's writer is fatal."

	^ fatal ifNil: [ self writesBuiltInConfiguration not ]
]

{ #category : 'running' }
GtLWriteAgentConfigurationAction >> isRefreshIn: aContext [
	"A single-step run of this step is Refresh configuration of the workbench image."

	^ aContext operation plan request includesKey: 'single'
]

{ #category : 'accessing' }
GtLWriteAgentConfigurationAction >> label [
	^ writer
		ifNil: [ 'Write the agent configuration' ]
		ifNotNil: [ 'Write the agent configuration (' , writer label , ')' ]
]

{ #category : 'running' }
GtLWriteAgentConfigurationAction >> performIn: aContext [
	"At a start the plan's rows go into my trace; in a single-step run, which is Refresh configuration, I also write again what the user removed, and my row says so. My output rows are the rows applied, as the workbench image reads them."

	| aRun aPlan theRows |
	aRun := aContext target agentImageStartup.
	aPlan := self planIn: aRun.
	(self isRefreshIn: aContext) ifTrue: [ aPlan beRestoringRemoved ].
	aRun keep: aPlan as: self label.
	(self isRefreshIn: aContext)
		ifTrue: [ aRun log: 'Refresh configuration: ' , self label ].
	theRows := self apply: aPlan vmSession: aRun vmSessionId.
	theRows do: [ :each | aRun log: each text ].
	aContext
		output: 'rows'
		put: (theRows collect: [ :each | each asDictionary ]) asArray.
	(self isRefreshIn: aContext)
		ifTrue: [ aContext message: 'written again by Refresh configuration' ]
]

{ #category : 'running' }
GtLWriteAgentConfigurationAction >> planIn: anAgentImageStartup [
	^ self planWith: (GtLAgentConfigurationContext run: anAgentImageStartup)
]

{ #category : 'running' }
GtLWriteAgentConfigurationAction >> planWith: aContext [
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
GtLWriteAgentConfigurationAction >> problemsFor: aContext [
	^ writer
		ifNil: [ {'the step names no writer: give it the writer of the agent configuration (its writer key)'} ]
		ifNotNil: [ #() ]
]

{ #category : 'converting' }
GtLWriteAgentConfigurationAction >> readSpecParameters: aDictionary [
	"A step without editedFiles keeps the files the user edited; one without fatal is fatal with a client's writer only."

	writer := GtLImageAgentConfigurationWriter
			fromSpecDictionary: (aDictionary at: 'writer' ifAbsent: [ nil ]).
	editedFiles := (aDictionary at: 'editedFiles' ifAbsent: [ nil ])
			ifNotNil: [ :aString | aString asSymbol ].
	fatal := self boolean: 'fatal' in: aDictionary
]

{ #category : 'running' }
GtLWriteAgentConfigurationAction >> recordIn: aContext [
	^ aContext agentFolder
		imageRecordFor: aContext workSessionName
		writer: writer class jsonType
]

{ #category : 'running' }
GtLWriteAgentConfigurationAction >> runIn: anAgentImageStartup [
	"The plan's rows go into my trace; the last plan stays inspectable in the run, also when applying it fails."

	| aPlan |
	aPlan := self planIn: anAgentImageStartup.
	anAgentImageStartup keep: aPlan as: self label.
	(self apply: aPlan vmSession: anAgentImageStartup vmSessionId)
		do: [ :each | anAgentImageStartup log: each text ]
]

{ #category : 'accessing' }
GtLWriteAgentConfigurationAction >> subRecords [
	^ writer ifNil: [ #() ] ifNotNil: [ {writer} ]
]

{ #category : 'converting' }
GtLWriteAgentConfigurationAction >> writeSpecParametersTo: aDictionary [
	writer ifNotNil: [ aDictionary at: 'writer' put: writer asSpecDictionary ].
	self editedFiles = #keep
		ifFalse: [ aDictionary at: 'editedFiles' put: self editedFiles ].
	fatal ifNotNil: [ aDictionary at: 'fatal' put: fatal ]
]

{ #category : 'running' }
GtLWriteAgentConfigurationAction >> writeWith: aContext [
	"Plans and applies at once, as a start does; answers the plan."

	| aPlan |
	aPlan := self planWith: aContext.
	self apply: aPlan vmSession: aContext vmSessionId.
	^ aPlan
]

{ #category : 'accessing' }
GtLWriteAgentConfigurationAction >> writer [
	^ writer
]

{ #category : 'accessing' }
GtLWriteAgentConfigurationAction >> writer: anImageAgentConfigurationWriter [
	writer := anImageAgentConfigurationWriter
]

{ #category : 'testing' }
GtLWriteAgentConfigurationAction >> writesBuiltInConfiguration [
	^ writer notNil and: [ writer writesBuiltInConfiguration ]
]
