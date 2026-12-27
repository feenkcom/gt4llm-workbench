"
I am the access to this image's Epicea log, through which an agent image replays the changes files of its own work.

I answer the log's head ({{gtMethod:GtLEpiceaLogAccess>>#headReference}}) and the baseline a start records ({{gtMethod:GtLEpiceaLogAccess>>#baselineReference}}; a log without entries yet has its baseline before its first entry), and I apply one change ({{gtMethod:GtLEpiceaLogAccess>>#apply:}}, Epicea's own application, which handles removals and renames). Before applying, {{gtMethod:GtLEpiceaLogAccess>>#missingBehaviorOf:}} names the class or trait a change needs that this image lacks, because Epicea would do nothing for such a change without saying so.

My class side writes and reads a log reference as text ({{gtMethod:GtLEpiceaLogAccess class>>#stringFromReference:}}, {{gtMethod:GtLEpiceaLogAccess class>>#referenceFromString:}}), the form in which baselines and apply reports keep heads. The startup gets me from its image environment ({{gtMethod:GtLAgentImageEnvironment>>#epiceaLogAccess}}), so that an example can give a log in memory instead.
"
Class {
	#name : 'GtLEpiceaLogAccess',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-AgentImage-OwnWork',
	#package : 'Gt4Llm-Workbench-AgentImage',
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
