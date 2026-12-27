"
I am a lock that lets an example judge me right after I was created, before my creator goes on.

This is the moment another flight of this image may judge a lock when the creator is preempted there. {{gtMethod:GtLInstallReleaseRepairExamples>>#aFlightsOwnNewLockIsNeverJudgedStaleInThisImage}} uses me to show that a flight's own new lock is never taken for stale ({{gtClass:GtLSingleFlight}}). Otherwise I am a {{gtClass:GtLOwnedLock}}.
"
Class {
	#name : 'GtLExampleJudgedLock',
	#superclass : 'GtLOwnedLock',
	#instVars : [
		'judge'
	],
	#category : 'Gt4Llm-Operations-Images-Examples-Support',
	#package : 'Gt4Llm-Operations-Images-Examples',
	#tag : 'Support'
}

{ #category : 'instance creation' }
GtLExampleJudgedLock class >> on: aFile judgedBy: aBlock [
	^ (self on: aFile) setJudge: aBlock
]

{ #category : 'locking' }
GtLExampleJudgedLock >> createWith: aDictionary [
	| isCreated |
	isCreated := super createWith: aDictionary.
	isCreated ifTrue: [ judge value: self contents ].
	^ isCreated
]

{ #category : 'initialization' }
GtLExampleJudgedLock >> setJudge: aBlock [
	judge := aBlock
]
