"
I am the arguments of a Sync changes operation: which of the manager's changes go to the running image, all of them or those after a checkpoint.
"
Class {
	#name : 'GtLSyncRequest',
	#superclass : 'Object',
	#instVars : [
		'checkpoint'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLSyncRequest class >> after: aCheckpointOrNil [
	^ self new setCheckpoint: aCheckpointOrNil
]

{ #category : 'instance creation' }
GtLSyncRequest class >> allChanges [
	^ self after: nil
]

{ #category : 'accessing' }
GtLSyncRequest >> checkpoint [
	^ checkpoint
]

{ #category : 'printing' }
GtLSyncRequest >> printOn: aStream [
	checkpoint
		ifNil: [ aStream nextPutAll: 'all my changes' ]
		ifNotNil: [ aStream
				nextPutAll: 'my changes after ';
				nextPutAll: checkpoint name ]
]

{ #category : 'initialization' }
GtLSyncRequest >> setCheckpoint: aCheckpointOrNil [
	checkpoint := aCheckpointOrNil
]
