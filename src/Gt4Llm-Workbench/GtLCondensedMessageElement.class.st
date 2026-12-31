"
I am one message of the condensed chat ({{gtClass:GtLCondensedChatElement}}): a bar for the size of a turn's prompt or answer, and a line of information under it.

A prompt (role #user) is a blue bar on the right with its time and size; an answer (role #agent) is a grey bar on the left, red when a tool call of the turn failed, with its time, size, output tokens, tools and the turn's state. The bar's width grows with the square root of the size ({{gtMethod:GtLCondensedMessageElement class>>#widthFor:}}), so a long answer is long but does not hide the others. A click opens the turn.
"
Class {
	#name : 'GtLCondensedMessageElement',
	#superclass : 'BrVerticalPane',
	#instVars : [
		'turn',
		'role',
		'bar',
		'info',
		'state',
		'index'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'accessing' }
GtLCondensedMessageElement class >> agentInfoPartsOf: aTurn state: aState [
	"What the line under an answer's bar says: the agent's name and the full chat's caption of the agent (GtLSessionChatTurn>>#agentCaptionPartsWith:, the one rule both follow); then what only the condensed chat says, as it shows no text: the answer's characters, the work, and what the full chat says in the place of an answer (GtLSessionChatTurnState>>#noAnswerText), unless the caption says it already (a working turn)."

	| theCaption aText |
	theCaption := aTurn agentCaptionPartsWith: aState.
	aText := aState noAnswerText.
	^ {aTurn chat agentName} , theCaption
		, {aTurn shownAnswerText size printString , ' characters'.
				aTurn workSummary}
		, ((aText isEmpty or: [ theCaption includes: aText ])
				ifTrue: [ #() ]
				ifFalse: [ {aText} ])
]

{ #category : 'accessing' }
GtLCondensedMessageElement class >> maxBarWidth [
	^ 520
]

{ #category : 'accessing' }
GtLCondensedMessageElement class >> promptInfoPartsOf: aTurn [
	"What the line under a prompt's bar says: the full chat's caption of the prompt (GtLSessionChatTurn>>#promptRole, #promptCaptionParts), then the prompt's characters."

	^ {aTurn promptRole} , aTurn promptCaptionParts
		, {aTurn shownPromptText size printString , ' characters'}
]

{ #category : 'accessing' }
GtLCondensedMessageElement class >> widthFor: aSize [
	"Grows with the square root of the size: a 10 000 character answer is long, not 100 times a short one."

	^ (aSize sqrt * 6 max: 6) min: self maxBarWidth
]

{ #category : 'accessing' }
GtLCondensedMessageElement >> barWidth [
	^ bar width
]

{ #category : 'accessing' }
GtLCondensedMessageElement >> index [
	^ index
]

{ #category : 'accessing' }
GtLCondensedMessageElement >> infoString [
	^ info text asString
]

{ #category : 'initialization' }
GtLCondensedMessageElement >> initialize [
	super initialize.
	self
		hMatchParent;
		vFitContent;
		cellSpacing: 1;
		padding: (BlInsets
				top: 3
				left: 10
				bottom: 3
				right: 10).
	bar := BlElement new
			geometry: (BlRoundedRectangleGeometry cornerRadius: 3);
			id: #messageBar.
	info := BrLabel new
			aptitude: (GtLTextStyles greyLabelAptitudeOfSize: 10);
			id: #messageInfo.
	self
		addChildren: {bar.
				info}.
	self
		when: BlClickEvent
		do: [ :anEvent | 
			anEvent consumed: true.
			self phlow spawnObject: turn ]
]

{ #category : 'accessing' }
GtLCondensedMessageElement >> showAnswer [
	bar
		size: (self class widthFor: turn shownAnswerText size) @ 10;
		background: ((turn toolCalls anySatisfy: [ :each | each isError ])
				ifFalse: [ Color gray alpha: 0.45 ]
				ifTrue: [ BrGlamorousColors errorBackgroundColor ]);
		constraintsDo: [ :c | c linear horizontal alignLeft ].
	info
		text: (' · ' join: (self class agentInfoPartsOf: turn state: state));
		constraintsDo: [ :c | c linear horizontal alignLeft ]
]

{ #category : 'accessing' }
GtLCondensedMessageElement >> showPrompt [
	bar
		size: (self class widthFor: turn shownPromptText size) @ 10;
		background: (BrGlamorousColors primaryBorderColor alpha: 0.6);
		constraintsDo: [ :c | c linear horizontal alignRight ].
	info
		text: (' · ' join: (self class promptInfoPartsOf: turn));
		constraintsDo: [ :c | c linear horizontal alignRight ]
]

{ #category : 'accessing' }
GtLCondensedMessageElement >> turn [
	^ turn
]

{ #category : 'accessing' }
GtLCondensedMessageElement >> turn: aTurn role: aSymbol at: anIndex state: aTurnState [
	"aTurn is a turn of a chat (GtLSessionChatTurn), aTurnState what it says of its answer (GtLSessionChat>>#stateOf:)."

	turn := aTurn.
	role := aSymbol.
	index := anIndex.
	state := aTurnState.
	role = #user ifTrue: [ self showPrompt ] ifFalse: [ self showAnswer ]
]
