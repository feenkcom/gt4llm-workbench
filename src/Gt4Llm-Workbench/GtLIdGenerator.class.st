"
I generate the ids of a real workbench: conversation UUIDs, launch ids and short base-36 suffixes for folder names. Examples use my predictable subclass.
"
Class {
	#name : 'GtLIdGenerator',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'generating' }
GtLIdGenerator >> newConversationId [
	^ UUID new asString
]

{ #category : 'generating' }
GtLIdGenerator >> newLaunchId [
	^ self newShortId , self newShortId
]

{ #category : 'accessing' }
GtLIdGenerator >> newSessionSuffixAt: aDateAndTime [
	^ (self stampOf: aDateAndTime) , '-' , self newShortId
]

{ #category : 'generating' }
GtLIdGenerator >> newShortId [
	| aRandom |
	aRandom := SharedRandom globalGenerator.
	^ String
		new: 4
		streamContents: [ :aStream | 
			4
				timesRepeat: [ aStream
						nextPut: ('0123456789abcdefghijklmnopqrstuvwxyz' at: (aRandom nextInteger: 36)) ] ]
]

{ #category : 'accessing' }
GtLIdGenerator >> stampOf: aDateAndTime [
	^ String
		streamContents: [ :aStream | 
			aStream
				nextPutAll: (aDateAndTime year printPaddedWith: $0 to: 4);
				nextPutAll: (aDateAndTime month printPaddedWith: $0 to: 2);
				nextPutAll: (aDateAndTime dayOfMonth printPaddedWith: $0 to: 2);
				nextPut: $-;
				nextPutAll: (aDateAndTime hour printPaddedWith: $0 to: 2);
				nextPutAll: (aDateAndTime minute printPaddedWith: $0 to: 2) ]
]
