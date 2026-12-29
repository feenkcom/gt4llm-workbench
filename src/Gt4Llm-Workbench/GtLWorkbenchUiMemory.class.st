"
I am what the tools of a workbench remember in this image only, between their openings: the draft of the New session form, the size the form was given, and the folds of the Sessions list's categories while this workbench image may not write `categories.json`.

I live as long as the workbench object and am never written to a file: a new image starts with an empty form, and a workbench image that may write takes its folds from `categories.json` ({{gtClass:GtLWorkSessionCategories}}). {{gtClass:GtLWorkbench}} answers the messages the UI sends for these by one-line delegations.
"
Class {
	#name : 'GtLWorkbenchUiMemory',
	#superclass : 'Object',
	#instVars : [
		'newSessionDraft',
		'newSessionFormExtent',
		'folds'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'categories' }
GtLWorkbenchUiMemory >> folds [
	"The categories folded in the Sessions list while this workbench image may not write categories.json, or nil."

	^ folds
]

{ #category : 'categories' }
GtLWorkbenchUiMemory >> folds: aSetOrNil [
	folds := aSetOrNil
]

{ #category : 'new session form' }
GtLWorkbenchUiMemory >> forgetNewSessionDraft: aRequest [
	newSessionDraft == aRequest ifTrue: [ newSessionDraft := nil ]
]

{ #category : 'gt-extensions' }
GtLWorkbenchUiMemory >> gtMemoryFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Memory';
		priority: 10;
		question: 'What do the workbench''s tools remember in this image only (never written to a file)?';
		items: [ {'New session draft' -> newSessionDraft.
				'New session form size' -> self newSessionFormExtent.
				'Folds in memory' -> folds} ];
		column: 'What'
			text: [ :each | each key ]
			width: 160;
		column: 'Value'
			text: [ :each | each value ifNil: [ 'none' ] ifNotNil: [ :aValue | aValue printString ] ];
		send: [ :each | each value ]
]

{ #category : 'new session form' }
GtLWorkbenchUiMemory >> newSessionDraftIfNone: aBlock [
	"The request of the New session form, kept until it is created: closing the form, to edit its instructions page for instance, loses nothing."

	^ newSessionDraft ifNil: [ newSessionDraft := aBlock value ]
]

{ #category : 'new session form' }
GtLWorkbenchUiMemory >> newSessionFormExtent [
	^ newSessionFormExtent ifNil: [ 920 @ 720 ]
]

{ #category : 'new session form' }
GtLWorkbenchUiMemory >> newSessionFormExtent: aPoint [
	newSessionFormExtent := aPoint
]

{ #category : 'printing' }
GtLWorkbenchUiMemory >> printOn: aStream [
	aStream nextPutAll: 'UI memory'.
	newSessionDraft ifNotNil: [ aStream nextPutAll: ', a New session draft' ].
	folds
		ifNotNil: [ aStream
				nextPutAll: ', ';
				print: folds size;
				nextPutAll: ' folds in memory' ]
]
