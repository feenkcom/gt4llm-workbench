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
GtLCondensedMessageElement class >> maxBarWidth [
	^ 520
]

{ #category : 'accessing' }
GtLCondensedMessageElement class >> widthFor: aSize [
	"Grows with the square root of the size: a 10 000 character answer is long, not 100 times a short one."

	^ (aSize sqrt * 6 max: 6) min: self maxBarWidth
]

{ #category : 'accessing' }
GtLCondensedMessageElement >> answerStateTexts [
	^ state text ifEmpty: [ #() ] ifNotEmpty: [ :aText | {aText} ]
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
			aptitude: (BrGlamorousLabelAptitude new
					fontSize: 10;
					foreground: Color gray);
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
		size: (self class widthFor: turn answerSize) @ 10;
		background: (turn failedToolCalls isEmpty
				ifTrue: [ Color gray alpha: 0.45 ]
				ifFalse: [ BrGlamorousColors errorBackgroundColor ]);
		constraintsDo: [ :c | c linear horizontal alignLeft ].
	info
		text: (' · '
				join: {'Agent'.
						turn lastTime
							ifNil: [ '' ]
							ifNotNil: [ :aTime | aTime asLocal asTime print24 ].
						turn answerSize printString , ' characters'.
						turn outputTokens printString , ' output tokens'.
						turn workSummary} , self answerStateTexts);
		constraintsDo: [ :c | c linear horizontal alignLeft ]
]

{ #category : 'accessing' }
GtLCondensedMessageElement >> showPrompt [
	bar
		size: (self class widthFor: turn promptSize) @ 10;
		background: (BrGlamorousColors primaryBorderColor alpha: 0.6);
		constraintsDo: [ :c | c linear horizontal alignRight ].
	info
		text: (' · '
				join: {'You'.
						turn promptTime
							ifNil: [ '' ]
							ifNotNil: [ :aTime | aTime asLocal asTime print24 ].
						turn promptSize printString , ' characters'});
		constraintsDo: [ :c | c linear horizontal alignRight ]
]

{ #category : 'accessing' }
GtLCondensedMessageElement >> turn [
	^ turn
]

{ #category : 'accessing' }
GtLCondensedMessageElement >> turn: aTurn role: aSymbol at: anIndex state: aTurnState [
	"aTurnState is what aTurn says of its answer (GtLConversationChat>>#stateOf:)."

	turn := aTurn.
	role := aSymbol.
	index := anIndex.
	state := aTurnState.
	role = #user ifTrue: [ self showPrompt ] ifFalse: [ self showAnswer ]
]
