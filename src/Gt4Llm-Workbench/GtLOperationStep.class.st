"
I am one step of an operation: a label, an action, a state, progress (done / total / unit), a message, the child processes I started (cancel stops them TERM then KILL) and sub-steps mirrored from the session image. My record keeps what I did (times, commands, files, waits, remote calls, decisions). A plan marks me as a guard (I only check) or as the commit point (after me stopping no longer undoes the operation), with my intent.
"
Class {
	#name : 'GtLOperationStep',
	#superclass : 'Object',
	#instVars : [
		'label',
		'action',
		'state',
		'done',
		'total',
		'unit',
		'message',
		'children',
		'subSteps',
		'operation',
		'record',
		'marker',
		'intent',
		'losesWork'
	],
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'accessing' }
GtLOperationStep >> action: aBlock [
	action := aBlock
]

{ #category : 'children' }
GtLOperationStep >> addChild: aProcessIdentity [
	"The child belongs to the operation, across steps, until it is handed over; the step keeps it for display."

	self children add: aProcessIdentity.
	operation own: aProcessIdentity.
	^ aProcessIdentity
]

{ #category : 'journal' }
GtLOperationStep >> asJournalDictionary [
	^ OrderedDictionary new
		at: 'index' put: (operation steps indexOf: self);
		at: 'label' put: label;
		at: 'state' put: self state;
		at: 'message' put: (message ifNotNil: [ :aMessage | aMessage asString ]);
		at: 'record' put: self record asDictionary;
		yourself
]

{ #category : 'running' }
GtLOperationStep >> beCancelled [
	state := #cancelled
]

{ #category : 'plan' }
GtLOperationStep >> beCommitPoint: anIntent [
	"After this step the operation cannot be undone by stopping it; the steps after it finish or clean up."

	marker := #commitPoint.
	intent := anIntent
]

{ #category : 'plan' }
GtLOperationStep >> beGuard: anIntent [
	"A guard only checks: when it refuses, nothing was changed yet."

	marker := #guard.
	intent := anIntent
]

{ #category : 'plan' }
GtLOperationStep >> beLosingWork [
	"Running me loses work that exists nowhere else, such as an image's unsaved changes: my operation is confirmed before it runs."

	losesWork := true
]

{ #category : 'accessing' }
GtLOperationStep >> children [
	^ children ifNil: [ children := OrderedCollection new ]
]

{ #category : 'recording' }
GtLOperationStep >> decided: aString [
	message := aString.
	self record decided: aString.
	operation announceProgress
]

{ #category : 'running' }
GtLOperationStep >> failWith: aString [
	state := #failed.
	message := aString
]

{ #category : 'progress' }
GtLOperationStep >> fraction [
	(total isNil or: [ total = 0 or: [ done isNil ] ]) ifTrue: [ ^ nil ].
	^ (done / total) asFloat min: 1.0
]

{ #category : 'views' }
GtLOperationStep >> gtIntentFor: aView [
	<gtView>
	intent ifNil: [ ^ aView empty ].
	^ aView textEditor
		title: 'Intent';
		priority: 1;
		question: 'What will this step do, and is it a guard, the commit point, or a step that loses work?';
		text: [ self intentText ]

]

{ #category : 'views' }
GtLOperationStep >> gtTraceFor: aView [
	<gtView>
	^ (self record gtEntriesFor: aView)
		question: 'What did this step do, in order and when: notes, decisions, commands, files, waits, remote calls?'
]

{ #category : 'plan' }
GtLOperationStep >> intent [
	^ intent
]

{ #category : 'plan' }
GtLOperationStep >> intent: aString [
	intent := aString
]

{ #category : 'accessing' }
GtLOperationStep >> intentText [
	| aText |
	aText := (String cr join: ((intent ifNil: [ '' ]) splitOn: '; ')) asRopedText.
	self markerText
		ifNotEmpty: [ :aMarker | 
			aText := (aMarker asRopedText bold)
					append: (String cr , String cr) asRopedText;
					append: aText;
					yourself ].
	^ aText

]

{ #category : 'plan' }
GtLOperationStep >> isCommitPoint [
	^ marker = #commitPoint
]

{ #category : 'testing' }
GtLOperationStep >> isDone [
	^ self state = #done
]

{ #category : 'plan' }
GtLOperationStep >> isGuard [
	^ marker = #guard
]

{ #category : 'testing' }
GtLOperationStep >> isPending [
	^ self state = #pending
]

{ #category : 'testing' }
GtLOperationStep >> isRunning [
	^ self state = #running
]

{ #category : 'accessing' }
GtLOperationStep >> label [
	^ label
]

{ #category : 'accessing' }
GtLOperationStep >> label: aString [
	label := aString
]

{ #category : 'testing' }
GtLOperationStep >> losesWork [
	^ losesWork == true
]

{ #category : 'plan' }
GtLOperationStep >> marker [
	^ marker
]

{ #category : 'plan' }
GtLOperationStep >> markerText [
	self isGuard ifTrue: [ ^ 'guard' ].
	self isCommitPoint
		ifTrue: [ ^ self losesWork
				ifTrue: [ 'commit point, loses work' ]
				ifFalse: [ 'commit point' ] ].
	self losesWork ifTrue: [ ^ 'loses work' ].
	^ ''
]

{ #category : 'accessing' }
GtLOperationStep >> message [
	^ message
]

{ #category : 'progress' }
GtLOperationStep >> message: aString [
	message := aString.
	self record note: aString.
	operation announceProgress
]

{ #category : 'sub-steps' }
GtLOperationStep >> mirrorImageSteps: aCollectionOfDictionaries [
	subSteps := aCollectionOfDictionaries
			collect: [ :each | 
				GtLOperationStep new
					label: (each at: 'label');
					setState: (each at: 'state' ifAbsent: [ #pending ]) asSymbol
						message: (each at: 'message' ifAbsent: [ nil ]);
					yourself ].
	operation announceProgress
]

{ #category : 'accessing' }
GtLOperationStep >> operation [
	^ operation
]

{ #category : 'accessing' }
GtLOperationStep >> operation: anOperation [
	operation := anOperation
]

{ #category : 'plan' }
GtLOperationStep >> planText [
	^ String
		streamContents: [ :aStream | 
			aStream nextPutAll: label.
			marker
				ifNotNil: [ aStream
						nextPutAll: ' — ';
						nextPutAll: self markerText ].
			intent
				ifNotNil: [ aStream
						nextPutAll: ': ';
						nextPutAll: intent ] ]
]

{ #category : 'printing' }
GtLOperationStep >> printOn: aStream [
	aStream
		nextPutAll: label;
		nextPutAll: ' (';
		nextPutAll: self state;
		nextPutAll: ')'
]

{ #category : 'progress' }
GtLOperationStep >> progress: aDone of: aTotal unit: aUnit [
	done := aDone.
	total := aTotal.
	unit := aUnit.
	operation announceProgress
]

{ #category : 'progress' }
GtLOperationStep >> progressText [
	total
		ifNil: [ ^ done
				ifNil: [ '' ]
				ifNotNil: [ done printString , ' ' , (unit ifNil: [ '' ]) ] ].
	unit = #bytes
		ifTrue: [ ^ (done / 1048576) rounded printString , ' / '
				, (total / 1048576) rounded printString , ' MB' ].
	^ done printString , ' / ' , total printString , ' ' , (unit ifNil: [ '' ])
]

{ #category : 'accessing' }
GtLOperationStep >> record [
	^ record
		ifNil: [ record := GtLStepRecord
					clock: (operation ifNotNil: [ :anOperation | anOperation workSession ]) ]
]

{ #category : 'journal' }
GtLOperationStep >> restoreFrom: aDictionary [
	state := (aDictionary at: 'state') asSymbol.
	message := aDictionary at: 'message' ifAbsent: [ nil ].
	record := GtLStepRecord
			fromDictionary: (aDictionary at: 'record' ifAbsent: [ Dictionary new ])
]

{ #category : 'journal' }
GtLOperationStep >> restoreIntent: aString marker: aMarkerName [
	"An older journal line has neither: the step stays unmarked."

	intent := aString.
	marker := aMarkerName ifNotNil: [ :aName | aName asSymbol ]
]

{ #category : 'journal' }
GtLOperationStep >> restoreState: aSymbol [
	state := aSymbol
]

{ #category : 'running' }
GtLOperationStep >> run [
	state := #running.
	self record start.
	operation announceChange.
	[ [ self record during: [ action value: self ] ]
		on: Error
		do: [ :anError | 
			(GtLOperationCancelled handles: anError)
				ifFalse: [ self failWith: anError messageText ].
			anError pass ].
	state := #done ]
		ensure: [ self record end.
			operation journalStepEnded: self ].
	operation announceChange
]

{ #category : 'running' }
GtLOperationStep >> run: aCommand [
	| anEntry aResult |
	anEntry := self record add: (GtLTraceCommand of: aCommand mode: #ran).
	aResult := operation workSession environment processRunner runShort: aCommand.
	anEntry endedWith: aResult.
	^ aResult
]

{ #category : 'running' }
GtLOperationStep >> runLong: aCommand exitCodeFile: anExitFile timeout: aDuration progress: aBlock [
	| anEnvironment anIdentity anEntry anExitCode |
	anEnvironment := operation workSession environment.
	anEntry := self record add: (GtLTraceCommand of: aCommand mode: #started).
	anExitFile parent ensureCreateDirectory.
	anIdentity := self
			addChild: (anEnvironment processRunner startLong: aCommand exitCodeFile: anExitFile).
	anEntry process: anIdentity.
	(self
		waitFor: aCommand executable , ' to end'
		until: [ aBlock value.
			anExitFile exists and: [ anExitFile contents trimBoth notEmpty ] ]
		timeout: aDuration)
		ifFalse: [ self
				error: aCommand executable , ' did not end within ' , aDuration printString ].
	children remove: anIdentity ifAbsent: [ nil ].
	operation release: anIdentity.
	operation isCancelRequested
		ifTrue: [ GtLOperationCancelled signal: 'cancelled' ].
	anExitCode := anExitFile contents trimBoth asNumber.
	anEntry exitCode: anExitCode.
	^ anExitCode
]

{ #category : 'private' }
GtLOperationStep >> setState: aSymbol message: aString [
	state := aSymbol.
	message := aString
]

{ #category : 'running' }
GtLOperationStep >> spawn: aCommand [
	| anEntry anIdentity |
	anEntry := self record add: (GtLTraceCommand of: aCommand mode: #spawned).
	anIdentity := operation workSession environment processRunner
			spawnDetached: aCommand.
	anEntry process: anIdentity.
	^ anIdentity
]

{ #category : 'accessing' }
GtLOperationStep >> state [
	^ state ifNil: [ #pending ]
]

{ #category : 'accessing' }
GtLOperationStep >> stateText [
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
GtLOperationStep >> subSteps [
	^ subSteps ifNil: [ #() ]
]

{ #category : 'views' }
GtLOperationStep >> traceChildren [
	^ self record entries
]

{ #category : 'views' }
GtLOperationStep >> traceDetailText [
	^ self stateText
]

{ #category : 'views' }
GtLOperationStep >> traceDurationText [
	^ self record durationText
]

{ #category : 'views' }
GtLOperationStep >> traceLabel [
	^ label
]

{ #category : 'views' }
GtLOperationStep >> traceTimeText [
	^ self record startedText
]

{ #category : 'running' }
GtLOperationStep >> waitFor: aSubject until: aBlock timeout: aDuration [
	| aWait aStart anOutcome |
	aWait := self record add: (GtLTraceWait subject: aSubject).
	aStart := self record now.
	anOutcome := #cancelled.
	^ [ | aMet |
	aMet := operation workSession workbench environment waiter
			waitUntil: [ aWait addPoll.
				aBlock value ]
			timeout: aDuration
			cancelIf: [ operation isCancelRequested ].
	anOutcome := aMet ifTrue: [ #met ] ifFalse: [ #timedOut ].
	aMet ] ensure: [ aWait ended: anOutcome after: self record now - aStart ]
]

{ #category : 'running' }
GtLOperationStep >> waitUntil: aBlock timeout: aDuration [
	^ self
		waitFor: (message ifNil: [ 'the condition of ' , label ])
		until: aBlock
		timeout: aDuration
]
