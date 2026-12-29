"
I am one step of an operation as its events tell it, live or read back from the journal.

An operation answers me for each of its plan steps ({{gtMethod:GtLOperation>>#stepRuns}}): my state (pending, checking, running, skipped, done, failed, cancelled, notRun or interrupted), my check, my message, my outputs, my trace ({{gtMethod:GtLStepRun>>#stepTrace}}) and what became of my undo. While my step runs in this image I also answer its live {{gtClass:GtLStepContext}} ({{gtMethod:GtLStepRun>>#stepContext}}). {{gtMethod:GtLStepRun>>#checkNow}} asks my action's check again on the read-only host, to tell whether the step would act now; it writes nothing. Keeping these queries here keeps the operation small.
"
Class {
	#name : 'GtLStepRun',
	#superclass : 'Object',
	#instVars : [
		'operation',
		'planStep'
	],
	#category : 'Gt4Llm-Operations-Running',
	#package : 'Gt4Llm-Operations',
	#tag : 'Running'
}

{ #category : 'instance creation' }
GtLStepRun class >> operation: anOperation planStep: aPlanStep [
	^ self new setOperation: anOperation planStep: aPlanStep
]

{ #category : 'comparing' }
GtLStepRun >> = anObject [
	"Two runs are equal when they tell the same plan step of the same operation: the operation makes a new run on each ask."

	self == anObject ifTrue: [ ^ true ].
	self class = anObject class ifFalse: [ ^ false ].
	^ operation == anObject operation and: [ planStep == anObject planStep ]
]

{ #category : 'accessing' }
GtLStepRun >> check [
	^ (self lastEventNamed: #stepChecked) ifNotNil: [ :anEvent | GtLCheckResult fromRecord: anEvent data ]
]

{ #category : 'checking' }
GtLStepRun >> checkNow [
	"My action's check asked again now, on the read-only host of my operation's environment: whether my step would act if it ran now. It writes nothing and appends no event."

	operation environment ifNil: [ ^ GtLCheckResult impossible: 'no environment to check on' ].
	^ operation checkOf: planStep in: (GtLStepContext operation: operation planStep: planStep)
]

{ #category : 'accessing' }
GtLStepRun >> durationText [
	"From my start to my end, once I ended."

	| aStart anEnd |
	aStart := (self lastEventNamed: #stepStarted) ifNil: [ ^ '' ].
	anEnd := (self lastEventNamed: #stepEnded) ifNil: [ ^ '' ].
	^ GtLStepTrace textOfDuration: anEnd time - aStart time
]

{ #category : 'accessing' }
GtLStepRun >> eventState [
	(self lastEventNamed: #stepEnded) ifNotNil: [ :anEvent | ^ (anEvent data at: 'state') asSymbol ].
	(self lastEventNamed: #stepStarted)
		ifNotNil: [ ^ operation isReadBack | operation isEnded ifTrue: [ #interrupted ] ifFalse: [ #running ] ].
	(self lastEventNamed: #stepChecked) ifNotNil: [ ^ operation isEnded ifTrue: [ #notRun ] ifFalse: [ #checking ] ].
	^ operation isEnded | operation isReadBack ifTrue: [ #notRun ] ifFalse: [ #pending ]
]

{ #category : 'accessing' }
GtLStepRun >> events [
	^ (operation events select: [ :each | each step = planStep index ]) asArray
]

{ #category : 'private' }
GtLStepRun >> eventsNamed: aName [
	^ (operation events
		select: [ :each | each name = aName and: [ each step = planStep index ] ])
		asArray
]

{ #category : 'accessing' }
GtLStepRun >> fraction [
	"How far my step got while it runs here, between 0 and 1, or nil."

	^ self stepContext ifNotNil: [ :aStep | aStep progress fraction ]
]

{ #category : 'gt-extensions' }
GtLStepRun >> gtCheckNowFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Check now';
		priority: 15;
		question: 'Would this step act if it ran now, as its check answers on the read-only host?';
		items: [ | aCheck |
			aCheck := self checkNow.
			{'Now' -> aCheck state.
				'Reason' -> aCheck reason.
				'When it ran' -> self check} ];
		column: 'Property'
			text: [ :each | each key ]
			width: 120;
		column: 'Value' text: [ :each | GtLViewText of: each value ];
		send: [ :each | each value ];
		actionUpdateButton
]

{ #category : 'gt-extensions' }
GtLStepRun >> gtEventsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Events';
		priority: 20;
		question: 'Which events did this step append, in which order, and with which data?';
		items: [ self events ];
		column: '#'
			text: [ :each | each sequence ]
			width: 40;
		column: 'Event'
			text: [ :each | each name ]
			width: 160;
		column: 'Data' text: [ :each | GtLViewText of: each data ];
		send: [ :each | each ];
		updateWhen: GtLOperationChanged in: [ operation announcer ]
]

{ #category : 'views' }
GtLStepRun >> gtIntentFor: aView [
	<gtView>
	self intent ifNil: [ ^ aView empty ].
	^ aView textEditor
		title: 'Intent';
		priority: 1;
		question: 'What will this step do, and is it a guard, the commit point, or a step that loses work?';
		text: [ self intentText ]
]

{ #category : 'gt-extensions' }
GtLStepRun >> gtSummaryFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Summary';
		priority: 10;
		question: 'What did this step find, do and leave, and what became of its undo?';
		items: [ {'Step' -> (self index printString , '. ' , self label).
				'Role' -> planStep role.
				'State' -> self state.
				'Check' -> self check.
				'Why' -> self why.
				'Outputs'
					-> (self outputs associations
							collect: [ :each | each key , ': ' , (GtLViewText of: each value) ]).
				'Undo' -> self undoText.
				'Loses' -> planStep losesWork} ];
		column: 'Property'
			text: [ :each | each key ]
			width: 120;
		column: 'Value' text: [ :each | GtLViewText of: each value ];
		send: [ :each | each value ];
		updateWhen: GtLOperationChanged in: [ operation announcer ]
]

{ #category : 'views' }
GtLStepRun >> gtTraceFor: aView [
	<gtView>
	^ (self stepTrace gtEntriesFor: aView)
		question: 'What did this step do, in order and when: notes, decisions, commands, files, waits, remote calls?'
]

{ #category : 'comparing' }
GtLStepRun >> hash [
	^ operation identityHash bitXor: planStep identityHash
]

{ #category : 'accessing' }
GtLStepRun >> index [
	^ planStep index
]

{ #category : 'accessing' }
GtLStepRun >> intent [
	"What my step does, in a sentence: my plan step's, else my action's; nil when neither says."

	^ planStep intent ifNil: [ planStep action intent ifEmpty: [ nil ] ]
]

{ #category : 'printing' }
GtLStepRun >> intentText [
	| aText |
	aText := (String cr join: ((self intent ifNil: [ '' ]) splitOn: '; ')) asRopedText.
	self markerText
		ifNotEmpty: [ :aMarker |
			aText := aMarker asRopedText bold
					append: (String cr , String cr) asRopedText;
					append: aText;
					yourself ].
	^ aText
]

{ #category : 'testing' }
GtLStepRun >> isCommitPoint [
	^ planStep isCommitPoint
]

{ #category : 'testing' }
GtLStepRun >> isDone [
	^ self state = #done
]

{ #category : 'testing' }
GtLStepRun >> isGuard [
	^ planStep role = #guard
]

{ #category : 'testing' }
GtLStepRun >> isPending [
	^ self state = #pending
]

{ #category : 'testing' }
GtLStepRun >> isRunning [
	^ self state = #running
]

{ #category : 'accessing' }
GtLStepRun >> label [
	^ planStep label
]

{ #category : 'private' }
GtLStepRun >> lastEventNamed: aName [
	^ (self eventsNamed: aName) ifEmpty: [ nil ] ifNotEmpty: [ :them | them last ]
]

{ #category : 'testing' }
GtLStepRun >> losesWork [
	^ planStep losesWork notNil
]

{ #category : 'accessing' }
GtLStepRun >> marker [
	"The role of my plan step, when it is not a plain change: #guard or #commitPoint."

	^ planStep role = #change ifTrue: [ nil ] ifFalse: [ planStep role ]
]

{ #category : 'printing' }
GtLStepRun >> markerText [
	self isGuard ifTrue: [ ^ 'guard' ].
	self isCommitPoint
		ifTrue: [ ^ self losesWork
				ifTrue: [ 'commit point, loses work' ]
				ifFalse: [ 'commit point' ] ].
	self losesWork ifTrue: [ ^ 'loses work' ].
	^ ''
]

{ #category : 'accessing' }
GtLStepRun >> message [
	"What my step says while it runs here, or said last (also after its end, an abandon's report); else what my stepEnded line says, read back."

	self stepContext
		ifNotNil: [ :aStep | aStep message ifNotNil: [ :aMessage | ^ aMessage ] ].
	^ (self lastEventNamed: #stepEnded)
		ifNotNil: [ :anEvent | anEvent data at: 'message' ifAbsent: [ nil ] ]
]

{ #category : 'accessing' }
GtLStepRun >> operation [
	^ operation
]

{ #category : 'accessing' }
GtLStepRun >> outputs [
	^ (self lastEventNamed: #stepEnded)
		ifNil: [ Dictionary new ]
		ifNotNil: [ :anEvent | anEvent data at: 'outputs' ifAbsent: [ Dictionary new ] ]
]

{ #category : 'accessing' }
GtLStepRun >> planStep [
	^ planStep
]

{ #category : 'printing' }
GtLStepRun >> printOn: aStream [
	aStream print: self index; nextPutAll: '. '; nextPutAll: self label; space; print: self state
]

{ #category : 'accessing' }
GtLStepRun >> progressText [
	"What my action says of my progress, such as the steps a child operation ended, else how far my step got (live, or as my stepEnded line kept it); empty for most actions."

	| aText |
	aText := planStep action progressTextOf: self.
	aText ifNotEmpty: [ ^ aText ].
	self stepContext ifNotNil: [ :aStep | ^ aStep progress text ].
	^ (self lastEventNamed: #stepEnded)
		ifNil: [ '' ]
		ifNotNil: [ :anEvent | (anEvent data at: 'progress' ifAbsent: [ nil ]) ifNil: [ '' ] ]
]

{ #category : 'initialization' }
GtLStepRun >> setOperation: anOperation planStep: aPlanStep [
	operation := anOperation.
	planStep := aPlanStep
]

{ #category : 'accessing' }
GtLStepRun >> stack [
	"The first frames of my failure as my stepEnded line kept them, or an empty collection."

	^ (self lastEventNamed: #stepEnded)
		ifNil: [ #() ]
		ifNotNil: [ :anEvent | (anEvent data at: 'stack' ifAbsent: [ nil ]) ifNil: [ #() ] ]
]

{ #category : 'accessing' }
GtLStepRun >> startedText [
	^ (self lastEventNamed: #stepStarted)
		ifNil: [ '' ]
		ifNotNil: [ :anEvent | anEvent time asLocal asTime print24 ]
]

{ #category : 'accessing' }
GtLStepRun >> state [
	"pending, checking, running, done, skipped, failed, cancelled, notRun or interrupted, as my operation names the state of my events (GtLOperation>>#stateOfStep:)."

	^ operation stateOfStep: planStep
]

{ #category : 'printing' }
GtLStepRun >> stateText [
	| aColor |
	aColor := {#done -> Color green darker.
			#failed -> Color red.
			#running -> Color blue.
			#cancelled -> Color orange} asDictionary
			at: self state
			ifAbsent: [ Color gray ].
	^ self state asString asRopedText foreground: aColor
]

{ #category : 'accessing' }
GtLStepRun >> stepContext [
	"The step that runs or ran me in this image (GtLStepContext), with its live trace and progress; nil when my operation was read back or I did not start here."

	^ operation stepContextAt: planStep index
]

{ #category : 'accessing' }
GtLStepRun >> stepTrace [
	"My trace (GtLStepTrace): the live one of my step, else the one my stepEnded line kept, else my start alone when I started and never ended, else an empty one."

	self stepContext ifNotNil: [ :aStep | ^ aStep stepTrace ].
	(self lastEventNamed: #stepEnded)
		ifNotNil: [ :anEvent | 
			^ GtLStepTrace
				fromDictionary: ((anEvent data at: 'trace' ifAbsent: [ nil ]) ifNil: [ Dictionary new ]) ].
	(self lastEventNamed: #stepStarted)
		ifNotNil: [ :anEvent | 
			^ GtLStepTrace
				fromDictionary: (Dictionary new
						at: 'startedAt' put: anEvent time printString;
						yourself) ].
	^ GtLStepTrace fromDictionary: Dictionary new
]

{ #category : 'trace' }
GtLStepRun >> traceChildren [
	^ self stepTrace entries
]

{ #category : 'trace' }
GtLStepRun >> traceDetailText [
	^ self stateText
]

{ #category : 'trace' }
GtLStepRun >> traceDurationText [
	^ self stepTrace durationText
]

{ #category : 'trace' }
GtLStepRun >> traceLabel [
	^ self label
]

{ #category : 'trace' }
GtLStepRun >> traceTimeText [
	^ self stepTrace startedText
]

{ #category : 'accessing' }
GtLStepRun >> undoStates [
	^ (self eventsNamed: #undoEnded) collect: [ :each | (each data at: 'state') asSymbol ]
]

{ #category : 'accessing' }
GtLStepRun >> undoText [
	| theRecorded |
	theRecorded := self eventsNamed: #undoRecorded.
	theRecorded ifEmpty: [ ^ '' ].
	^ ', '
		join: (theRecorded
				collect: [ :each | 
					(each data at: 'label')
						, ((operation events detect: [ :e | e name = #undoEnded and: [ (e data at: 'of') = each sequence ] ] ifNone: [ nil ])
								ifNil: [ '' ]
								ifNotNil: [ :e | ' (' , (e data at: 'state') , ')' ]) ])
]

{ #category : 'accessing' }
GtLStepRun >> why [
	^ self message ifNil: [ self check ifNil: [ '' ] ifNotNil: [ :aCheck | aCheck reason ] ]
]
