"
I am a lock file for examples whose rival workbench image acts once, right after this one read the lock during a takeover or a renewal.

I am a {{gtClass:GtLLockFile}}: while my {{gtMethod:GtLRacingLockFile>>#replace:with:}} or {{gtMethod:GtLRacingLockFile>>#renew:with:}} runs, the first read of my contents runs the block given with {{gtMethod:GtLRacingLockFile>>#rival:}}, which plays the other workbench image taking or changing the lock between the check and the write. So an example shows that a takeover holds only if no other image came between them, and that two takeovers at once leave one holder. Used by {{gtClass:GtLWorkbenchOneWriterExamples}}.
"
Class {
	#name : 'GtLRacingLockFile',
	#superclass : 'GtLLockFile',
	#instVars : [
		'rival',
		'inTakeover'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'accessing' }
GtLRacingLockFile >> contents [
	^ self letTheRivalComeAfter: super contents
]

{ #category : 'private' }
GtLRacingLockFile >> contentsOf: aFile [
	^ self letTheRivalComeAfter: (super contentsOf: aFile)
]

{ #category : 'private' }
GtLRacingLockFile >> letTheRivalComeAfter: theContents [
	| aRival |
	(inTakeover = true and: [ rival notNil ]) ifFalse: [ ^ theContents ].
	aRival := rival.
	rival := nil.
	aRival value.
	^ theContents
]

{ #category : 'locking' }
GtLRacingLockFile >> renew: theExpectedContents with: aDictionary [
	inTakeover := true.
	^ [ super renew: theExpectedContents with: aDictionary ]
		ensure: [ inTakeover := false ]
]

{ #category : 'locking' }
GtLRacingLockFile >> replace: theExpectedContents with: aDictionary [
	inTakeover := true.
	^ [ super replace: theExpectedContents with: aDictionary ]
		ensure: [ inTakeover := false ]
]

{ #category : 'accessing' }
GtLRacingLockFile >> rival: aBlock [
	rival := aBlock
]
