"
I am the seam to this image's Epicea log: its head reference and baseline, and the application of one change (EpApplyVisitor, which handles removals and renames), with the name of a class or trait a change needs that this image lacks. A session image uses me to replay the files of its own work that the manager recorded.
"
Class {
	#name : 'GtLEpiceaLogAccess',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Session-OwnWork',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'OwnWork'
}

{ #category : 'converting' }
GtLEpiceaLogAccess class >> referenceFromString: aString [
	"Reads a head as stringFromReference: writes it: <globalName>:<localName printString>."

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
GtLEpiceaLogAccess >> headReference [
	^ self log headReference
]

{ #category : 'applying' }
GtLEpiceaLogAccess >> includesBehaviorNamed: aString [
	^ Smalltalk globals includesKey: aString asSymbol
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
