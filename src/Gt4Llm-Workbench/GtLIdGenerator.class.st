"
I am the source of the random ids of a workbench: conversation ids, launch ids and the short suffixes of session folder names.

The workbench environment holds me ({{gtMethod:GtLWorkbenchEnvironment>>#idGenerator}}), so that the examples can put a predictable generator in my place. A short id is four base-36 characters; a folder suffix is the minute of the creation ({{gtMethod:GtLIdGenerator class>>#stampOf:}}, yyyymmdd-hhmm) and a short id, as {{gtClass:GtLWorkSessionNamingPolicy}} uses it.
"
Class {
	#name : 'GtLIdGenerator',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLIdGenerator class >> stampOf: aDateAndTime [
	"The minute of aDateAndTime in names: yyyymmdd-hhmm."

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
	^ self class stampOf: aDateAndTime
]
