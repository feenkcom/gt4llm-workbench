"
I am the choice of a Sync from the UI: which of the manager's changes go to a running work session image, all of them or those after a checkpoint of the workbench. The Sync toolbar action opens me next to the work session tool; each choice starts the Sync operation.
"
Class {
	#name : 'GtLSyncChangesPage',
	#superclass : 'Object',
	#instVars : [
		'workSession'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLSyncChangesPage class >> workSession: aWorkSession [
	^ self new setWorkSession: aWorkSession
]

{ #category : 'accessing' }
GtLSyncChangesPage >> checkpoints [
	^ workSession workbench checkpoints available
]

{ #category : 'accessing' }
GtLSyncChangesPage >> choices [
	"Label -> checkpoint; nil syncs all the manager's changes."

	^ {'All my changes' -> nil}
		, (self checkpoints collect: [ :each | ('After ' , each name) -> each ]) asArray
]

{ #category : 'views' }
GtLSyncChangesPage >> gtChoicesFor: aView [
	<gtView>
	^ aView explicit
		title: 'Sync';
		priority: 1;
		question: 'Which of my changes go to this running image: all of them, or those after a checkpoint?';
		stencil: [ | aPane |
			aPane := BrVerticalPane new
					hMatchParent;
					vFitContent;
					cellSpacing: 6;
					padding: (BlInsets all: 10).
			self choices
				do: [ :aChoice | 
					aPane
						addChild: (BrButton new
								aptitude: BrGlamorousButtonWithLabelAptitude;
								label: aChoice key;
								action: [ self syncAfter: aChoice value ]) ].
			aPane ]
]

{ #category : 'printing' }
GtLSyncChangesPage >> printOn: aStream [
	aStream
		nextPutAll: 'Sync changes to ';
		nextPutAll: workSession name asString
]

{ #category : 'initialization' }
GtLSyncChangesPage >> setWorkSession: aWorkSession [
	workSession := aWorkSession
]

{ #category : 'actions' }
GtLSyncChangesPage >> syncAfter: aCheckpointOrNil [
	^ workSession syncChangesAfter: aCheckpointOrNil
]

{ #category : 'accessing' }
GtLSyncChangesPage >> workSession [
	^ workSession
]
