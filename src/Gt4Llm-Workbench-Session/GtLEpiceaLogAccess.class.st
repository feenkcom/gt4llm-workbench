"
I am the seam to this image's Epicea log: its head reference, the code changes after a reference (a checkpoint, or all), and the application of one change (EpApplyVisitor, which handles removals and renames). The manager uses me to send and gather changes, a session image to apply sent changes and to write its own.
"
Class {
	#name : 'GtLEpiceaLogAccess',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Session-Transfer',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Transfer'
}

{ #category : 'converting' }
GtLEpiceaLogAccess class >> referenceFromString: aString [
	"Reads a head as GtLStartupRun>>currentEpiceaHead writes it: <globalName>:<localName printString>."

	| anIndex |
	anIndex := aString lastIndexOf: $:.
	^ OmReference
		globalName: (aString first: anIndex - 1)
		localName: ((aString allButFirst: anIndex) copyWithout: $')
]

{ #category : 'converting' }
GtLEpiceaLogAccess class >> stringFromReference: aReference [
	^ aReference globalName , ':' , aReference localName printString
]

{ #category : 'applying' }
GtLEpiceaLogAccess >> apply: anEntry [
	anEntry content applyCodeChange
]

{ #category : 'accessing' }
GtLEpiceaLogAccess >> baselineReference [
	"A store without entries yet, as in a saved image that just started, has a null head: its baseline is before its first entry."

	| aHead |
	aHead := self headReference.
	aHead isNull ifFalse: [ ^ aHead ].
	^ OmReference globalName: self log store globalName localName: '0'
]

{ #category : 'accessing' }
GtLEpiceaLogAccess >> entriesAfter: aReferenceOrNil [
	"The code changes after aReferenceOrNil (all of them when nil), oldest first. priorEntriesFrom:upTo: answers newest first and includes the reference it stops at."

	| theEntries |
	theEntries := self log
			priorEntriesFrom: self headReference
			upTo: aReferenceOrNil.
	aReferenceOrNil
		ifNotNil: [ (theEntries notEmpty
				and: [ (self log referenceTo: theEntries last) = aReferenceOrNil ])
				ifFalse: [ self
						error: aReferenceOrNil printString , ' is not in the Epicea log of this image' ].
			theEntries removeLast ].
	^ (theEntries select: [ :each | each content isCodeChange ]) reversed
]

{ #category : 'accessing' }
GtLEpiceaLogAccess >> headReference [
	^ self log headReference
]

{ #category : 'applying' }
GtLEpiceaLogAccess >> includesBehaviorNamed: aString [
	^ Smalltalk globals includesKey: aString asSymbol
]

{ #category : 'accessing' }
GtLEpiceaLogAccess >> includesReference: aReference [
	"Is aReference in this image's Epicea log, up to its head? Only the current store counts: a reference into an earlier store (an image saved and started again since) answers false."

	| aHead |
	aHead := [ self headReference ] on: Error do: [ :anError | ^ false ].
	(aHead isNil or: [ aReference isNil ]) ifTrue: [ ^ false ].
	^ aReference globalName = aHead globalName
		and: [ [ aReference localName asNumber <= aHead localName asNumber ]
				on: Error
				do: [ :anError | false ] ]
]

{ #category : 'accessing' }
GtLEpiceaLogAccess >> log [
	^ EpMonitor current log
]

{ #category : 'applying' }
GtLEpiceaLogAccess >> missingBehaviorOf: anEntry [
	"EpApplyVisitor silently does nothing for a change of a class or trait this image lacks (a method of a class that was never sent). Answers that name, or nil."

	^ anEntry content gtlBehaviorNameThatMustExist
		ifNotNil: [ :aName | 
			| aClassName |
			aClassName := (aName asString substrings: ' ') first.
			(self includesBehaviorNamed: aClassName)
				ifTrue: [ nil ]
				ifFalse: [ aClassName ] ]
]
