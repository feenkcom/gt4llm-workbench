"
I am a lock for examples whose rival manager takes it over once, right after this one read it during its own takeover. I show that a takeover holds only if no other manager came between its check and its write.
"
Class {
	#name : 'GtLRacingOwnedLock',
	#superclass : 'GtLOwnedLock',
	#instVars : [
		'rival',
		'inTakeover'
	],
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'accessing' }
GtLRacingOwnedLock >> contents [
	^ self letTheRivalComeAfter: super contents
]

{ #category : 'private' }
GtLRacingOwnedLock >> contentsOf: aFile [
	^ self letTheRivalComeAfter: (super contentsOf: aFile)
]

{ #category : 'private' }
GtLRacingOwnedLock >> letTheRivalComeAfter: theContents [
	| aRival |
	(inTakeover = true and: [ rival notNil ]) ifFalse: [ ^ theContents ].
	aRival := rival.
	rival := nil.
	aRival value.
	^ theContents
]

{ #category : 'locking' }
GtLRacingOwnedLock >> renew: theExpectedContents with: aDictionary [
	inTakeover := true.
	^ [ super renew: theExpectedContents with: aDictionary ]
		ensure: [ inTakeover := false ]
]

{ #category : 'locking' }
GtLRacingOwnedLock >> replace: theExpectedContents with: aDictionary [
	inTakeover := true.
	^ [ super replace: theExpectedContents with: aDictionary ]
		ensure: [ inTakeover := false ]
]

{ #category : 'accessing' }
GtLRacingOwnedLock >> rival: aBlock [
	rival := aBlock
]
