"
I generate predictable ids for examples: conversation ids, launch ids and short suffixes from one counter. An example can then name the folders and conversations it expects.
"
Class {
	#name : 'GtLSequentialIdGenerator',
	#superclass : 'GtLIdGenerator',
	#instVars : [
		'counter'
	],
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'initialization' }
GtLSequentialIdGenerator >> initialize [
	super initialize.
	counter := 0
]

{ #category : 'generating' }
GtLSequentialIdGenerator >> newConversationId [
	^ '00000000-0000-4000-8000-' , (self next printPaddedWith: $0 to: 12)
]

{ #category : 'generating' }
GtLSequentialIdGenerator >> newLaunchId [
	^ 'run' , (self next printPaddedWith: $0 to: 3)
]

{ #category : 'accessing' }
GtLSequentialIdGenerator >> newSessionSuffixAt: aDateAndTime [
	"Examples pin session names: mine stay session-0001, without the minute."

	^ self newShortId
]

{ #category : 'generating' }
GtLSequentialIdGenerator >> newShortId [
	^ self next printPaddedWith: $0 to: 4
]

{ #category : 'generating' }
GtLSequentialIdGenerator >> next [
	^ counter := counter + 1
]
