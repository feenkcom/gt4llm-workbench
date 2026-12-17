"
I am a client-shaped manager hook for the examples of the strategy format: I name a client snapshot of the image and add one step before every stop of the image, which only names it, so the examples see where the manager hooks act in a stop. My type alias and migration show how a client strategy renames its type and versions its record: my type was example.oldSnapshot, and my record's key snapshot is named snapshotName since my type version 2.
"
Class {
	#name : 'GtLExampleSnapshotHook',
	#superclass : 'GtLManagerHook',
	#instVars : [
		'snapshotName'
	],
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'persistence' }
GtLExampleSnapshotHook class >> jsonType [
	^ 'example.snapshot'
]

{ #category : 'persistence' }
GtLExampleSnapshotHook class >> jsonTypeAliases [
	^ #('example.oldSnapshot')
]

{ #category : 'persistence' }
GtLExampleSnapshotHook class >> jsonTypeMigrations [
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
GtLExampleSnapshotHook class >> jsonTypeVersion [
	^ 2
]

{ #category : 'steps' }
GtLExampleSnapshotHook >> addBeforeStopStepsTo: anOperation for: aWorkSession [
	(anOperation
		addStep: 'Take the snapshot ' , self snapshotName
		do: [ :aStep | 
			aStep
				message: 'snapshot ' , self snapshotName , ' named; an example hook takes none' ])
		intent: 'a client hook acts before the image stops, such as taking a snapshot of it; this example hook only names its snapshot'
]

{ #category : 'accessing' }
GtLExampleSnapshotHook >> label [
	^ 'client snapshot (example)'
]

{ #category : 'converting' }
GtLExampleSnapshotHook >> readSpecParameters: aDictionary [
	snapshotName := aDictionary at: 'snapshotName' ifAbsent: [ nil ]
]

{ #category : 'accessing' }
GtLExampleSnapshotHook >> snapshotName [
	^ snapshotName ifNil: [ 'before-stop' ]
]

{ #category : 'accessing' }
GtLExampleSnapshotHook >> snapshotName: aString [
	snapshotName := aString
]

{ #category : 'converting' }
GtLExampleSnapshotHook >> writeSpecParametersTo: aDictionary [
	aDictionary at: 'snapshotName' put: self snapshotName
]
