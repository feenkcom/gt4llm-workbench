"
I am the arguments of a Sync changes operation: which of the manager's changes go to the running image, all of them or those after a checkpoint.
"
Class {
	#name : 'GtLChangesSelection',
	#superclass : 'Object',
	#instVars : [
		'checkpoint'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLChangesSelection class >> after: aCheckpointOrNil [
	^ self new setCheckpoint: aCheckpointOrNil
]

{ #category : 'instance creation' }
GtLChangesSelection class >> allChanges [
	^ self after: nil
]

{ #category : 'accessing' }
GtLChangesSelection >> checkpoint [
	^ checkpoint
]

{ #category : 'printing' }
GtLChangesSelection >> printOn: aStream [
	checkpoint
		ifNil: [ aStream nextPutAll: 'all my changes' ]
		ifNotNil: [ aStream
				nextPutAll: 'my changes after ';
				nextPutAll: checkpoint name ]
]

{ #category : 'initialization' }
GtLChangesSelection >> setCheckpoint: aCheckpointOrNil [
	checkpoint := aCheckpointOrNil
]
