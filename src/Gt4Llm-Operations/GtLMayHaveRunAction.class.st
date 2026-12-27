"
I stand for an undo that may have run and cannot tell whether it did.

An undo whose start is journaled and whose end is not, and whose action is not repeatable ({{gtMethod:GtLAction>>#isRepeatable}}), may have changed the world already. The Undo ({{gtClass:GtLUndoPlanner}}) plans me in its place: my check is impossible, so it is not run a second time, and what it left is for Accept as is. My record is the undo's own, so a reader of the journal reads the undo.
"
Class {
	#name : 'GtLMayHaveRunAction',
	#superclass : 'GtLUnresolvedAction',
	#instVars : [
		'action'
	],
	#category : 'Gt4Llm-Operations-Records',
	#package : 'Gt4Llm-Operations',
	#tag : 'Records'
}

{ #category : 'instance creation' }
GtLMayHaveRunAction class >> of: anAction [
	^ (self record: anAction asRecord) setAction: anAction
]

{ #category : 'accessing' }
GtLMayHaveRunAction >> action [
	^ action
]

{ #category : 'running' }
GtLMayHaveRunAction >> checkIn: aStep [
	^ GtLCheck impossible: 'it may have run: its start is journaled, its end is not, and it cannot check whether it ran; Accept as is'
]

{ #category : 'accessing' }
GtLMayHaveRunAction >> label [
	^ action label
]

{ #category : 'initialization' }
GtLMayHaveRunAction >> setAction: anAction [
	action := anAction
]
