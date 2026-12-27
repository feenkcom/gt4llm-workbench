"
I am the undo of a JSON write over earlier contents: I write the earlier contents back, but only while the file still holds what the undone write wrote.

My check compares the file with the digest of that write: when a later operation wrote the file since, I am satisfied and touch nothing, since that write is not mine to undo; when it holds the earlier contents already, I am satisfied too. So an undo never reverts the work of another operation. {{gtClass:GtLExampleWriteJsonAction}} decides me before it writes; {{gtMethod:GtLOperationUndoExamples>>#theUndoOfAWriteKeepsALaterWrite}} shows me.
"
Class {
	#name : 'GtLExampleRestoreJsonAction',
	#superclass : 'GtLAction',
	#category : 'Gt4Llm-Operations-Examples-Support',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Support'
}

{ #category : 'instance creation' }
GtLExampleRestoreJsonAction class >> file: aLocation contents: aDictionary unlessChangedFrom: aDigest [
	^ self with: {#file -> aLocation. #contents -> aDictionary. #written -> aDigest} asDictionary
]

{ #category : 'declaring' }
GtLExampleRestoreJsonAction class >> jsonType [
	^ 'file.restoreJson'
]

{ #category : 'declaring' }
GtLExampleRestoreJsonAction class >> parameters [
	^ {GtLParameter named: #file kind: #location.
		GtLParameter named: #contents kind: #json.
		GtLParameter named: #written kind: #string}
]

{ #category : 'running' }
GtLExampleRestoreJsonAction >> checkIn: aStep [
	| aCurrent |
	aCurrent := aStep host readJson: (aStep fileAt: (self at: #file)).
	(aCurrent notNil
		and: [ (GtLJson write: aCurrent) = (GtLJson write: (self at: #contents)) ])
		ifTrue: [ ^ GtLCheck satisfied: 'it holds the earlier contents' ].
	(aCurrent notNil and: [ (GtLJson digestOf: aCurrent) = (self at: #written) ])
		ifFalse: [ ^ GtLCheck
				satisfied: (self at: #file) printString , ' was changed since by another operation: kept' ].
	^ GtLCheck needed: 'it holds what the undone write wrote'
]

{ #category : 'accessing' }
GtLExampleRestoreJsonAction >> label [
	^ 'Restore ' , (self at: #file) printString
]

{ #category : 'running' }
GtLExampleRestoreJsonAction >> performIn: aStep [
	aStep host writeJson: (self at: #contents) to: (aStep fileAt: (self at: #file))
]
