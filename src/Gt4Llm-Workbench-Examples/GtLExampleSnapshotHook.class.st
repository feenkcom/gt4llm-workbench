"
I am a client-shaped lifecycle hook for examples: before every stop of the image my action names a client's snapshot of it.

Before a stop I answer a {{gtClass:GtLExampleTakeSnapshotAction}}, so an example sees where the lifecycle hooks act in a stop. My type, example.snapshot, has a vendor.name namespace as a client's type must. Used by {{gtClass:GtLLifecycleHookExamples}}, {{gtClass:GtLWorkbenchJsonFormatExamples}} and {{gtMethod:GtLWorkbenchLifecycleExamples>>#everyStopRunsTheLifecycleHooksBeforeItQuitsTheImage}}.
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
