"
I am what one turn of a Chat says about its answer.

A turn is working, waiting for your permission, answered, interrupted, ended without a text, not ended, or a prompt the transcript does not show.

A {{gtClass:GtLConversationChat}} decides me ({{gtMethod:GtLConversationChat>>#stateOf:}}).
- My text is the caption the Chat shows beside the turn's texts. It is empty once the turn is answered.
- {{gtMethod:GtLTurnState>>#isAnswer}} says whether those texts are the answer or interim; interim texts are shown gray.
- My reason says why the turn is in this state, for a developer who inspects the Chat: ""ended by the next turn"", ""pending: the run was asked after the last turn of the transcript"".

A working state lasts until the current time ({{gtMethod:GtLTurnState>>#durationTextOf:}}). Equality leaves that time out, so the Chat is not rebuilt each second.
"
Class {
	#name : 'GtLTurnState',
	#superclass : 'Object',
	#instVars : [
		'kind',
		'text',
		'reason',
		'until'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLTurnState class >> answered: aReason [
	^ self
		kind: #answered
		text: ''
		reason: aReason
]

{ #category : 'instance creation' }
GtLTurnState class >> endedWithoutText: aReason [
	^ self
		kind: #endedWithoutText
		text: self noAnswerText
		reason: aReason
]

{ #category : 'instance creation' }
GtLTurnState class >> interrupted [
	^ self
		kind: #interrupted
		text: 'no answer: the turn was interrupted'
		reason: 'the user interrupted the turn'
]

{ #category : 'instance creation' }
GtLTurnState class >> kind: aSymbol text: aString reason: aReasonString [
	^ self new
		setKind: aSymbol
		text: aString
		reason: aReasonString
]

{ #category : 'instance creation' }
GtLTurnState class >> noAnswerText [
	"What a turn says that the agent ended without a text, or that did not end for a reason no one knows."

	^ 'no answer'
]

{ #category : 'instance creation' }
GtLTurnState class >> notEnded: aText agent: anAgentText [
	"aText says why the agent did not end the turn, from what the run's status knows (GtLWorkSessionStatus>>#noAnswerText); anAgentText names what the agent does (GtLWorkSessionStatus>>#agentLabel)."

	^ self
		kind: #notEnded
		text: aText
		reason: 'not ended (' , anAgentText
				, '): no turn follows it, the transcript does not end it, and no run reports its end'
]

{ #category : 'instance creation' }
GtLTurnState class >> notInTheTranscript: aText [
	"The run's turn of its latest prompt, which the transcript does not show, once the agent no longer works on it; aText says why it has no answer (GtLWorkSessionStatus>>#noAnswerText)."

	^ self
		kind: #notInTheTranscript
		text: aText
		reason: 'pending: the run was asked after the last turn of the transcript, and the agent no longer works'
]

{ #category : 'instance creation' }
GtLTurnState class >> waitingForPermission: aReason [
	^ self
		kind: #waitingForPermission
		text: 'waiting for your permission'
		reason: aReason
]

{ #category : 'instance creation' }
GtLTurnState class >> working: aReason [
	^ self
		kind: #working
		text: 'working…'
		reason: aReason
]

{ #category : 'instance creation' }
GtLTurnState class >> working: aReason until: aDateAndTime [
	"The turn the agent works on, which lasts until aDateAndTime, now."

	^ (self working: aReason)
		setUntil: aDateAndTime;
		yourself
]

{ #category : 'comparing' }
GtLTurnState >> = anObject [
	"until is left out: a working state lasts until now, and the elements that show its duration compare that text on its own (GtLFullChatElement>>#signatureOf:), so an equal state never stops the duration from updating, and a condensed bar, which shows none, is not rebuilt each second."

	^ self class = anObject class
		and: [ kind = anObject kind
				and: [ text = anObject text and: [ reason = anObject reason ] ] ]
]

{ #category : 'accessing' }
GtLTurnState >> durationTextOf: aTurn [
	"How long aTurn lasted: until now while the agent works on it, else until its last record; never less than until its last record, so a clock behind the agent's records gives no negative duration."

	^ until
		ifNil: [ aTurn durationText ]
		ifNotNil: [ :aTime | 
			aTurn
				durationTextUntil: (aTurn lastTime ifNil: [ aTime ] ifNotNil: [ :aLastTime | aLastTime max: aTime ]) ]
]

{ #category : 'comparing' }
GtLTurnState >> hash [
	^ (kind hash bitXor: text hash) bitXor: reason hash
]

{ #category : 'testing' }
GtLTurnState >> isAnswer [
	"Whether the turn's last text is its answer; the texts of any other turn are interim, and shown gray."

	^ kind = #answered
]

{ #category : 'testing' }
GtLTurnState >> isWorking [
	^ kind = #working or: [ kind = #waitingForPermission ]
]

{ #category : 'accessing' }
GtLTurnState >> kind [
	"#working, #waitingForPermission, #answered, #interrupted, #endedWithoutText (the agent ended the turn without a text), #notEnded (it did not end it) or #notInTheTranscript (the run's prompt the transcript does not show, which the agent no longer works on)."

	^ kind
]

{ #category : 'printing' }
GtLTurnState >> printOn: aStream [
	aStream
		nextPutAll: (self isAnswer ifTrue: [ 'answered' ] ifFalse: [ text ]);
		nextPutAll: ' — ';
		nextPutAll: reason
]

{ #category : 'accessing' }
GtLTurnState >> reason [
	"Why the turn is in this state, for a developer who inspects it."

	^ reason
]

{ #category : 'initialization' }
GtLTurnState >> setKind: aSymbol text: aString reason: aReasonString [
	kind := aSymbol.
	text := aString.
	reason := aReasonString
]

{ #category : 'initialization' }
GtLTurnState >> setUntil: aDateAndTime [
	until := aDateAndTime
]

{ #category : 'accessing' }
GtLTurnState >> text [
	"What the turn says of its answer besides its text, in the caption: empty once answered."

	^ text
]

{ #category : 'accessing' }
GtLTurnState >> textOrNil [
	^ self isAnswer ifTrue: [ nil ] ifFalse: [ text ]
]
