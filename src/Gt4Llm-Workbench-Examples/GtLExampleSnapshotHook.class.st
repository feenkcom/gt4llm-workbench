"
I am a client-shaped lifecycle hook for examples: before every stop of the image my action names a client's snapshot of it.

Before a stop I answer a {{gtClass:GtLExampleTakeSnapshotAction}}, so an example sees where the lifecycle hooks act in a stop. I also show how a client strategy renames its type and versions its record: my old type name `example.oldSnapshot` is an alias ({{gtMethod:GtLExampleSnapshotHook class>>#jsonTypeAliases}}), and the key `snapshot` of my record is named `snapshotName` from my type version 2 on ({{gtMethod:GtLExampleSnapshotHook class>>#jsonTypeMigrations}}). Used by {{gtClass:GtLLifecycleHookExamples}}, {{gtClass:GtLWorkbenchJsonFormatExamples}} and {{gtMethod:GtLWorkbenchLifecycleExamples>>#everyStopRunsTheLifecycleHooksBeforeItQuitsTheImage}}.
"
Class {
	#name : 'GtLExampleSnapshotHook',
	#superclass : 'GtLLifecycleHook',
	#instVars : [
		'snapshotName'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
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

{ #category : 'actions' }
GtLExampleSnapshotHook >> actionsAt: aPoint for: aWorkSession [
	aPoint = #beforeStop ifFalse: [ ^ #() ].
	^ {GtLExampleTakeSnapshotAction snapshotName: self snapshotName}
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
