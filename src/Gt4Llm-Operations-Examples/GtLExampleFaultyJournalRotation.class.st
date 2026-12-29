"
I am the rotation of a faulty journal ({{gtClass:GtLExampleFaultyJournal}}): I stop where my journal tells me to and fail when it tells me to.

I hold at #rotate when a write may rotate, at #lock before I make my lock and #locked once I hold it, at #carried once I worked out the lines to carry and at #removal before I remove the set-aside file; after failCarrying the lines to carry cannot be worked out once. My journal makes me ({{gtMethod:GtLExampleFaultyJournal>>#setFile:}}), and the holds and failures stay its own.
"
Class {
	#name : 'GtLExampleFaultyJournalRotation',
	#superclass : 'GtLJournalRotation',
	#category : 'Gt4Llm-Operations-Examples-Support',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Support'
}

{ #category : 'holding' }
GtLExampleFaultyJournalRotation >> acquireRotationLock: aLock as: anOwner [
	"Holds at #lock before the rotation makes its lock, and at #locked once it holds it, before its first rename."

	| isAcquired |
	journal holdAt: #lock.
	isAcquired := super acquireRotationLock: aLock as: anOwner.
	isAcquired ifTrue: [ journal holdAt: #locked ].
	^ isAcquired
]

{ #category : 'rotating' }
GtLExampleFaultyJournalRotation >> linesToCarryFrom: aFile recent: theRecentBytes [
	| theLines |
	(journal failures includesKey: #carry)
		ifTrue: [ journal failures removeKey: #carry.
			self error: 'the lines to carry could not be worked out' ].
	theLines := super linesToCarryFrom: aFile recent: theRecentBytes.
	journal holdAt: #carried.
	^ theLines
]

{ #category : 'rotating' }
GtLExampleFaultyJournalRotation >> rotateIfNeeded [
	journal holdAt: #rotate.
	^ super rotateIfNeeded
]

{ #category : 'holding' }
GtLExampleFaultyJournalRotation >> rotationReplacedTheGeneration [
	journal holdAt: #removal
]
