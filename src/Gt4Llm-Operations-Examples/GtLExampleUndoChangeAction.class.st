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
	^ {GtLParameter named: #name kind: #string.
		GtLParameter named: #blocker kind: #location}
]

{ #category : 'running' }
GtLExampleUndoChangeAction >> checkIn: aStep [
	^ (aStep host exists: (self at: #blocker))
		ifTrue: [ GtLCheck impossible: (self at: #name) , ' is locked' ]
		ifFalse: [ GtLCheck needed: 'it was changed' ]
]

{ #category : 'accessing' }
GtLExampleUndoChangeAction >> label [
	^ 'Restore ' , (self at: #name)
]

{ #category : 'running' }
GtLExampleUndoChangeAction >> performIn: aStep [
]
