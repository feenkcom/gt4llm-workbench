"
I show the current conversation of a work session as questions and answers, one GtLAgentTurnElement per turn, the latest last. I update when the monitor reads more of the transcript.
"
Class {
	#name : 'GtLAgentTurnsElement',
	#superclass : 'BrVerticalPane',
	#instVars : [
		'workSession',
		'list',
		'emptyLabel',
		'markdownCache',
		'shownSignature',
		'expansions'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'accessing' }
GtLAgentTurnsElement >> expansionKeyOf: aTurn at: anIndex [
	"A turn is known by its prompt time, so what the user expanded does not carry over to the turn at the same index of another conversation."

	^ aTurn promptTime ifNil: [ anIndex ]

]

{ #category : 'initialization' }
GtLAgentTurnsElement >> initialize [
	super initialize.
	self matchParent.
	markdownCache := Dictionary new.
	expansions := Dictionary new.
	emptyLabel := BrLabel new
			aptitude: (BrGlamorousLabelAptitude new foreground: Color gray);
			margin: (BlInsets all: 12);
			text: 'No conversation yet: the transcript is read when the agent writes it.'.
	list := BrSimpleList new
			matchParent;
			itemStencil: [ GtLAgentTurnElement new ];
			itemDataBinder: [ :anElement :aTurn :anIndex | 
				anElement
					markdownSource: self;
					expansionSource: self;
					turn: aTurn at: anIndex ].
	self
		addChildren: {emptyLabel.
				list}

]

{ #category : 'accessing' }
GtLAgentTurnsElement >> isSection: aName ofTurn: aTurn at: anIndex [
	^ (expansions at: (self expansionKeyOf: aTurn at: anIndex) ifAbsent: [ Dictionary new ])
		at: aName
		ifAbsent: [ GtLAgentTurnElement isSectionExpandedByDefault: aName ]

]

{ #category : 'accessing' }
GtLAgentTurnsElement >> markdownTextOf: aString [
	^ (markdownCache
		at: aString
		ifAbsentPut: [ GtLAgentTurnElement markdownTextOf: aString ]) copy
]

{ #category : 'updating' }
GtLAgentTurnsElement >> onWorkSessionChanged: anAnnouncement [
	BlTaskAction enqueueElement: self action: [ self updateTurns ]
]

{ #category : 'accessing' }
GtLAgentTurnsElement >> promptWaitingForTheTranscript [
	^ workSession currentRun
		ifNil: [ #() ]
		ifNotNil: [ :aRun | 
			(aRun prompt ifNil: [ '' ])
				ifEmpty: [ #() ]
				ifNotEmpty: [ :aPrompt | {GtLAgentTurn prompt: aPrompt at: aRun startedAt} ] ]
]

{ #category : 'accessing' }
GtLAgentTurnsElement >> section: aName ofTurn: aTurn at: anIndex expanded: aBoolean [
	(expansions at: (self expansionKeyOf: aTurn at: anIndex) ifAbsentPut: [ Dictionary new ])
		at: aName
		put: aBoolean

]

{ #category : 'accessing' }
GtLAgentTurnsElement >> signatureOf: theTurns [
	"What changes when the transcript grows: a monitor tick that read nothing new rebinds nothing."

	theTurns ifEmpty: [ ^ #() ].
	^ {theTurns size.
		theTurns last texts size.
		theTurns last toolCalls size.
		theTurns last toolCalls count: [ :each | each hasResult ].
		theTurns last lastTime.
		theTurns last prompt}
]

{ #category : 'accessing' }
GtLAgentTurnsElement >> turnElements [
	^ (list query // GtLAgentTurnElement) all
]

{ #category : 'accessing' }
GtLAgentTurnsElement >> turns [
	^ (workSession activity
		ifNil: [ #() ]
		ifNotNil: [ :anActivity | anActivity turns ])
		ifEmpty: [ self promptWaitingForTheTranscript ]
]

{ #category : 'updating' }
GtLAgentTurnsElement >> updateTurns [
	| theTurns aSignature |
	theTurns := self turns asArray.
	aSignature := self signatureOf: theTurns.
	aSignature = shownSignature ifTrue: [ ^ self ].
	shownSignature := aSignature.
	emptyLabel
		visibility: (theTurns isEmpty
				ifTrue: [ BlVisibility visible ]
				ifFalse: [ BlVisibility gone ]).
	list items: theTurns.
	theTurns ifNotEmpty: [ list scrollToIndex: theTurns size ]
]

{ #category : 'accessing' }
GtLAgentTurnsElement >> workSession: aWorkSession [
	workSession ifNotNil: [ workSession announcer unsubscribe: self ].
	workSession := aWorkSession.
	aWorkSession announcer weak
		when: GtLWorkSessionChanged
		send: #onWorkSessionChanged:
		to: self.
	self updateTurns
]
