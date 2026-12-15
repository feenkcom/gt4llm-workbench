"
I am a client-shaped code transfer for examples: I take a snapshot of the image before Stop, restore it after every start and carry it on Update, and my steps only note what they would do. A client replaces the Epicea exchange the same way, with a subclass of GtLCodeTransfer that declares a jsonType and overrides the steps it needs (addStepsBeforeStopTo:for:, addStepsAfterEveryStartTo:for:, addStepsForUpdateTo:for:, addGatherStepsTo:for:, addSyncStepsTo:for:after:). My type alias and migration show how such a transfer renames its type and versions its record.
"
Class {
	#name : 'GtLExampleSnapshotTransfer',
	#superclass : 'GtLCodeTransfer',
	#instVars : [
		'snapshotName'
	],
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'persistence' }
GtLExampleSnapshotTransfer class >> jsonType [
	^ 'example.snapshot'
]

{ #category : 'persistence' }
GtLExampleSnapshotTransfer class >> jsonTypeAliases [
	^ #('example.oldSnapshot')
]

{ #category : 'persistence' }
GtLExampleSnapshotTransfer class >> jsonTypeMigrations [
	^ {GtLBlockFormatMigration
			from: 1
			description: 'the snapshot key is named snapshotName'
			do: [ :aDictionary :aContext | 
				(aDictionary includesKey: 'snapshot')
					ifTrue: [ aDictionary
							at: 'snapshotName' put: (aDictionary at: 'snapshot');
							removeKey: 'snapshot' ].
				aDictionary ]}
]

{ #category : 'persistence' }
GtLExampleSnapshotTransfer class >> jsonTypeVersion [
	^ 2
]

{ #category : 'steps' }
GtLExampleSnapshotTransfer >> addGatherStepsTo: anOperation for: aWorkSession [
	(anOperation
		addStep: 'Read the changes from the snapshot'
		do: [ :aStep | aStep message: 'snapshot changes of ' , aWorkSession name ])
		intent: 'reads the session image''s changes from the client snapshot'
]

{ #category : 'steps' }
GtLExampleSnapshotTransfer >> addStepsAfterEveryStartTo: anOperation for: aWorkSession [
	(anOperation
		addStep: 'Restore the snapshot'
		do: [ :aStep | aStep message: 'restored into ' , aWorkSession name ])
		intent: 'loads the client snapshot into the started image'
]

{ #category : 'steps' }
GtLExampleSnapshotTransfer >> addStepsBeforeStopTo: anOperation for: aWorkSession [
	(anOperation
		addStep: 'Take a snapshot of the image'
		do: [ :aStep | aStep message: 'snapshot of ' , aWorkSession name ])
		intent: 'writes the client snapshot before the image stops'
]

{ #category : 'steps' }
GtLExampleSnapshotTransfer >> addStepsForUpdateTo: anOperation for: aWorkSession [
	(anOperation
		addStep: 'Keep the snapshot for the new image'
		do: [ :aStep | aStep message: 'kept' ])
		intent: 'keeps the client snapshot; the new image restores it after its start'
]

{ #category : 'steps' }
GtLExampleSnapshotTransfer >> addSyncStepsTo: anOperation for: aWorkSession after: aCheckpointOrNil [
	(anOperation
		addStep: 'Send the manager''s changes as a snapshot'
		do: [ :aStep | aStep message: 'snapshot sent to ' , aWorkSession name ])
		intent: 'sends the manager''s changes to the session image as a client snapshot'
]

{ #category : 'accessing' }
GtLExampleSnapshotTransfer >> label [
	^ 'client snapshot (example)'
]

{ #category : 'converting' }
GtLExampleSnapshotTransfer >> readSpecParameters: aDictionary [
	snapshotName := aDictionary at: 'snapshotName' ifAbsent: [ nil ]
]

{ #category : 'accessing' }
GtLExampleSnapshotTransfer >> snapshotName [
	^ snapshotName ifNil: [ 'before-stop' ]
]

{ #category : 'accessing' }
GtLExampleSnapshotTransfer >> snapshotName: aString [
	snapshotName := aString
]

{ #category : 'converting' }
GtLExampleSnapshotTransfer >> writeSpecParametersTo: aDictionary [
	aDictionary at: 'snapshotName' put: self snapshotName
]
