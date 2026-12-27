"
I am what this image already holds of the changes files it replayed: the name and digest of each file it applied.

The image keeps me in a class variable ({{gtMethod:GtLHeldChanges class>>#current}}), so I am saved with the image. A start after a stop that saved the image finds the files it applied in me ({{gtMethod:GtLHeldChanges>>#holds:}}) and does not apply them again. An image that was killed or quit without saving does not have me as it was after the apply, so it applies its files again; a file whose content changed has another digest and is applied again too.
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
	#category : 'Gt4Llm-Workbench-AgentImage-OwnWork',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'OwnWork'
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
