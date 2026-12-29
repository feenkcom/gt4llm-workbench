"
I am the undo of {{gtClass:GtLExampleChangeAction}}: I change nothing, and my check is impossible while the blocker file of my change exists, otherwise needed.

An example creates or deletes the blocker to make an Undo fail and then succeed, or to leave an undo pending.
"
Class {
	#name : 'GtLExampleUndoChangeAction',
	#superclass : 'GtLAction',
	#category : 'Gt4Llm-Operations-Examples-Support',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Support'
}

{ #category : 'declaring' }
GtLExampleUndoChangeAction class >> jsonType [
	^ 'example.undoChange'
]

{ #category : 'declaring' }
GtLExampleUndoChangeAction class >> parameters [
	^ {GtLActionParameter named: #name kind: #string.
		GtLActionParameter named: #blocker kind: #location}
]

{ #category : 'running' }
GtLExampleUndoChangeAction >> checkIn: aContext [
	^ (aContext host exists: (self at: #blocker))
		ifTrue: [ GtLCheckResult impossible: (self at: #name) , ' is locked' ]
		ifFalse: [ GtLCheckResult needed: 'it was changed' ]
]

{ #category : 'accessing' }
GtLExampleUndoChangeAction >> label [
	^ 'Restore ' , (self at: #name)
]

{ #category : 'running' }
GtLExampleUndoChangeAction >> performIn: aContext [
	
]
