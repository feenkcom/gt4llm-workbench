"
I am the undo of {{gtClass:GtLSetAsideOtherTranscriptsAction}}: I rename back the copies of the continued conversation it set aside, those its origin recorded after the first `keeping` ones, and the origin forgets them. A copy whose former path is taken again stays set aside. So a start in another run mode that fails before its commit point leaves the other transcripts as they were.
"
Class {
	#name : 'GtLRestoreOtherTranscriptsAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'declaring' }
GtLRestoreOtherTranscriptsAction class >> jsonType [
	^ 'session.restoreSetAsideTranscripts'
]

{ #category : 'instance creation' }
GtLRestoreOtherTranscriptsAction class >> keeping: aNumber [
	^ self
		with: (Dictionary new
				at: 'keeping' put: aNumber;
				yourself)
]

{ #category : 'declaring' }
GtLRestoreOtherTranscriptsAction class >> parameters [
	^ {GtLActionParameter named: #keeping kind: #integer}
]

{ #category : 'running' }
GtLRestoreOtherTranscriptsAction >> checkIn: aContext [
	"Satisfied once no copy recorded after the first keeping ones is still set aside: an undo that was cut runs again only for what it left."

	| anOrigin |
	anOrigin := (self workSessionIn: aContext) agent currentConversation origin.
	^ ((anOrigin setAside allButFirst: (self at: #keeping))
		anySatisfy: [ :each | (anOrigin fileAt: each value) exists ])
		ifTrue: [ GtLCheckResult needed: 'copies of the conversation are set aside' ]
		ifFalse: [ GtLCheckResult satisfied: 'no copy is set aside' ]
]

{ #category : 'accessing' }
GtLRestoreOtherTranscriptsAction >> intent [
	^ 'renames back the copies of the continued conversation that Set aside the other transcripts renamed, so a start that did not happen leaves them as they were'
]

{ #category : 'accessing' }
GtLRestoreOtherTranscriptsAction >> label [
	^ 'Rename back the other transcripts'
]

{ #category : 'running' }
GtLRestoreOtherTranscriptsAction >> performIn: aContext [
	| aWorkSession anOrigin theRestored |
	aWorkSession := self workSessionIn: aContext.
	anOrigin := aWorkSession agent currentConversation origin.
	theRestored := (anOrigin setAside allButFirst: (self at: #keeping))
			select: [ :each | 
				| aFrom aTo |
				aFrom := anOrigin fileAt: each key.
				aTo := anOrigin fileAt: each value.
				(aTo exists and: [ aFrom exists not ])
					and: [ aWorkSession system host rename: aTo to: aFrom.
						true ] ].
	anOrigin keepSetAsideFirst: (self at: #keeping).
	aWorkSession writeDescriptor.
	aContext message: theRestored size printString , ' renamed back'
]
