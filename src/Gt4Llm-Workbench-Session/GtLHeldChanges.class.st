"
I am the sent changes files this image already holds: the name and digest of each file it applied. The image is saved with me, so a start after a saved stop skips the files the saved image holds. An image that was killed or never saved holds none and applies every file again; a file whose content changed is applied again.
"
Class {
	#name : 'GtLHeldChanges',
	#superclass : 'Object',
	#instVars : [
		'digests'
	],
	#classVars : [
		'Current'
	],
	#category : 'Gt4Llm-Workbench-Session-Transfer',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Transfer'
}

{ #category : 'accessing' }
GtLHeldChanges class >> current [
	^ Current ifNil: [ Current := self new ]
]

{ #category : 'accessing' }
GtLHeldChanges >> digests [
	^ digests ifNil: [ digests := Dictionary new ]
]

{ #category : 'views' }
GtLHeldChanges >> gtHeldFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Held files';
		priority: 10;
		question: 'Which sent changes files does this image already hold, so that its next start does not apply them again?';
		items: [ self digests associations asSortedCollection: [ :a :b | a key < b key ] ];
		column: 'File' text: [ :each | each key ];
		column: 'Digest'
			text: [ :each | each value first: (12 min: each value size) ]
]

{ #category : 'adding' }
GtLHeldChanges >> hold: aChangesFile [
	self digests at: aChangesFile file basename put: aChangesFile digest
]

{ #category : 'testing' }
GtLHeldChanges >> holds: aChangesFile [
	^ (self digests at: aChangesFile file basename ifAbsent: [ nil ])
		= aChangesFile digest
]

{ #category : 'printing' }
GtLHeldChanges >> printOn: aStream [
	aStream
		print: self digests size;
		nextPutAll: ' held sent files'
]
