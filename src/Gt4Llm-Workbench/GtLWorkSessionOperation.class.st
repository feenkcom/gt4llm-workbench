"
I am one run of an operation kind on a work session, so that every change of a work session has steps, a trace and an outcome that the user can follow. My kind (a GtLOperationKind of the workbench's registry) asks a step builder (a GtLOperationStepBuilder) to add my steps once, when I run or for a preview that does not run. I own the processes my steps spawn until a step hands them over, so when I end failed or cancelled I stop what I still own and leave no VM behind. A script reacts to my end with whenEnded:, which runs after the probe that follows my end, so that the work session's status shows my effect or says that it is stale, or waits for my end in a process of its own with waitWithin:.
"
Class {
	#name : 'GtLWorkSessionOperation',
	#superclass : 'Object',
	#instVars : [
		'kindKey',
		'workSession',
		'steps',
		'state',
		'result',
		'failure',
		'failureStack',
		'refusalReason',
		'startedAt',
		'endedAt',
		'cancelRequested',
		'lastAnnouncement',
		'builder',
		'children',
		'handedOver',
		'endActions',
		'id',
		'requestedBy',
		'writer',
		'plannedAfter',
		'recoveryProblems',
		'failureContext',
		'endObservers',
		'endMutex',
		'endTold',
		'reactionFailures'
	],
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'journal' }
GtLWorkSessionOperation class >> fromJournalLines: theLines workSession: aWorkSession [
	^ (self kindKey: (theLines first at: 'kind') asSymbol workSession: aWorkSession)
		restoreFromJournalLines: theLines;
		yourself
]

{ #category : 'instance creation' }
GtLWorkSessionOperation class >> kindKey: aSymbol workSession: aWorkSession [
	^ self new setKindKey: aSymbol workSession: aWorkSession
]

{ #category : 'instance creation' }
GtLWorkSessionOperation class >> kindKey: aSymbol workSession: aWorkSession builder: aBlock [
	^ (self kindKey: aSymbol workSession: aWorkSession)
		builder: aBlock;
		yourself
]

{ #category : 'accessing' }
GtLWorkSessionOperation class >> labelFor: aKind [
	| aStream |
	aStream := WriteStream on: String new.
	aKind asString
		doWithIndex: [ :each :anIndex | 
			anIndex = 1
				ifTrue: [ aStream nextPut: each asUppercase ]
				ifFalse: [ each isUppercase
						ifTrue: [ aStream
								space;
								nextPut: each asLowercase ]
						ifFalse: [ aStream nextPut: each ] ] ].
	^ aStream contents
]

{ #category : 'private - steps' }
GtLWorkSessionOperation >> addEndAction: aBlock [
	"For the steps and the core: aBlock runs in my process when a run of mine ends, done, failed or cancelled, before the queue lets me go; a refusal runs none. A script reacts to my end with whenEnded:."

	self endActions add: aBlock
]

{ #category : 'building' }
GtLWorkSessionOperation >> addStep: aLabel do: aBlock [
	^ steps
		add: (GtLOperationStep new
				label: aLabel;
				action: aBlock;
				operation: self;
				yourself)
]

{ #category : 'announcing' }
GtLWorkSessionOperation >> announceChange [
	lastAnnouncement := DateAndTime now.
	workSession announceAspect: #operation
]

{ #category : 'announcing' }
GtLWorkSessionOperation >> announceProgress [
	(lastAnnouncement isNil
		or: [ DateAndTime now - lastAnnouncement >= 500 milliSeconds ])
		ifTrue: [ self announceChange ]
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> basicSummary [
	self outcome ifNotNil: [ :anOutcome | ^ anOutcome summaryOf: self label ].
	self isRunningElsewhere
		ifTrue: [ ^ self label , ' running in the manager that holds the lease (VM session '
				, writer , ')' ].
	^ self label , ' ' , state
		, (self currentStep ifNil: [ '' ] ifNotNil: [ :aStep | ': ' , aStep label ])
]

{ #category : 'journal' }
GtLWorkSessionOperation >> beInterrupted [
	"Journaled by a manager that ended before the operation did: the first step that did not end is where it was cut."

	state := #interrupted.
	(steps
		detect: [ :each | each isRunning or: [ each isPending ] ]
		ifNone: [ nil ]) ifNotNil: [ :aStep | aStep restoreState: #interrupted ]
]

{ #category : 'restoring' }
GtLWorkSessionOperation >> beRunningElsewhere [
	state := #runningElsewhere
]

{ #category : 'building' }
GtLWorkSessionOperation >> buildSteps [
	"The builder runs once: in the operation's process when it runs, or for a plan shown before it is submitted."

	| aBuilder |
	builder ifNil: [ ^ self ].
	aBuilder := builder.
	builder := nil.
	self isPending ifTrue: [ plannedAfter := workSession queue admittedCount ].
	aBuilder value: self
]

{ #category : 'building' }
GtLWorkSessionOperation >> builder: aBlock [
	builder := aBlock
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> canDebugFailure [
	^ failureContext notNil
]

{ #category : 'running' }
GtLWorkSessionOperation >> cancel [
	"Sends TERM to the children's trees at once, without waiting: the operation's own process stops them for good when it ends. The trees are snapshotted first and their members owned: a grandchild that ignores TERM is orphaned when its parent dies, and is still KILLed by identity. A second cancel does nothing, so a subscriber that cancels on the change it announces never re-enters."

	| aRunner |
	(self isEnded or: [ cancelRequested = true ]) ifTrue: [ ^ self ].
	cancelRequested := true.
	aRunner := workSession environment processRunner.
	self children copy
		do: [ :each | 
			[ (aRunner treeOf: each)
				do: [ :aMember | 
					(self children anySatisfy: [ :anOwned | anOwned isSameAs: aMember ])
						ifFalse: [ self children add: aMember ] ].
			aRunner signal: 'TERM' treeOf: each ]
				on: Error
				do: [ :anError | 
					self
						noteRecoveryFailure: anError
						while: 'cancel could not signal ' , each printString ] ].
	self announceChange
]

{ #category : 'children' }
GtLWorkSessionOperation >> children [
	"The child processes this operation started and still owns."

	^ children ifNil: [ children := OrderedCollection new ]
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> currentStep [
	^ steps detect: [ :each | each isRunning ] ifNone: [ nil ]
]

{ #category : 'running' }
GtLWorkSessionOperation >> debugFailure [
	(OupsDebugRequest newForContext: failureContext)
		label: failure messageText asString;
		submit
]

{ #category : 'running' }
GtLWorkSessionOperation >> endActions [
	^ endActions ifNil: [ endActions := OrderedCollection new ]
]

{ #category : 'private' }
GtLWorkSessionOperation >> endMutex [
	"Made here only for an operation an earlier version of this code made. No message is sent between the test and the assignment, so no other process runs in between and two processes cannot make two mutexes."

	| aMutex |
	endMutex ifNotNil: [ ^ endMutex ].
	aMutex := Mutex new.
	^ endMutex ifNil: [ endMutex := aMutex ]
]

{ #category : 'private' }
GtLWorkSessionOperation >> endObservers [
	^ endObservers ifNil: [ endObservers := OrderedCollection new ]
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> endReason [
	self isRefused ifTrue: [ ^ refusalReason ].
	self isFailed ifTrue: [ ^ failure messageText asString ].
	^ result isString ifTrue: [ result ] ifFalse: [ nil ]
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> endStep [
	"The step an operation that failed, was interrupted or was cancelled ended at."

	(#(#failed #interrupted #cancelled) includes: state) ifFalse: [ ^ nil ].
	^ steps detect: [ :each | each state = state ] ifNone: [ nil ]
]

{ #category : 'running' }
GtLWorkSessionOperation >> ended [
	"My whenEnded: blocks run once the probe that follows my end ran (GtLWorkSession>>#operationEnded:)."

	endedAt := workSession now.
	self journalEnded.
	workSession operationEnded: self.
	self announceChange
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> endedAt [
	^ endedAt
]

{ #category : 'running' }
GtLWorkSessionOperation >> failWith: anError [
	endedAt ifNotNil: [ ^ self ].
	self recordFailure: anError.
	self finish
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> failedStep [
	^ steps detect: [ :each | each state = #failed ] ifNone: [ nil ]
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> failure [
	^ failure
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> failureContext [
	^ failureContext
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> failureRows [
	"Rows of the Failure view: what, its text, and the object a click opens."

	| theRows |
	theRows := OrderedCollection new.
	failure ifNil: [ ^ theRows ].
	self failedStep
		ifNotNil: [ :aStep | 
			theRows
				add: {'Failed step'.
						aStep label , ': '
							, (aStep message ifNil: [ failure messageText asString ]).
						aStep}.
			aStep intent
				ifNotNil: [ :anIntent | 
					theRows
						add: {'Its intent'.
								anIntent.
								aStep} ] ].
	theRows
		add: {'Error'.
				failure class name , ': ' , failure messageText asString.
				failure}.
	self failureStack
		ifEmpty: [ theRows
				add: {'Stack'.
						'not kept: this operation was read back from the journal'.
						self} ]
		ifNotEmpty: [ :theFrames | 
			theFrames
				withIndexDo: [ :aFrame :anIndex | 
					theRows
						add: {anIndex = 1 ifTrue: [ 'Stack' ] ifFalse: [ '' ].
								aFrame key.
								aFrame value} ] ].
	^ theRows
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> failureStack [
	^ failureStack ifNil: [ #() ]
]

{ #category : 'running' }
GtLWorkSessionOperation >> finish [
	"Runs once, also when the operation's process is terminated: the children not handed over are stopped unless the operation is done, the end actions run, and the queue is released."

	endedAt ifNotNil: [ ^ self ].
	self isEnded
		ifFalse: [ self
				recordFailure: (Error new messageText: 'the operation process ended before the operation') ].
	self isDone ifFalse: [ self stopOwnedChildren ].
	self runEndActions.
	self ended
]

{ #category : 'failure' }
GtLWorkSessionOperation >> forgetFailureContext [
	"The context of a failure holds its whole stack and every object on it; it is kept only while the queue keeps the operation."

	failureContext := nil
]

{ #category : 'running' }
GtLWorkSessionOperation >> frameOf: aContext [
	"A frame is its text (class, selector, line) -> the method, so the Failure view opens it; the context itself is not kept here."

	| aMethod aLine aClassText |
	aMethod := aContext method method.
	aLine := [ (aMethod sourceCode
			copyFrom: 1
			to: aContext sourceNodeExecuted start) lineCount ]
			on: Error
			do: [ :anError | nil ].
	aClassText := aContext receiver class == aMethod methodClass
			ifTrue: [ aMethod methodClass name ]
			ifFalse: [ aContext receiver class name , '(' , aMethod methodClass name , ')' ].
	^ ((aContext method isCompiledBlock ifTrue: [ '[] in ' ] ifFalse: [ '' ])
		, aClassText , '>>' , aMethod selector
		, (aLine ifNil: [ '' ] ifNotNil: [ ' line ' , aLine printString ])) -> aMethod
]

{ #category : 'gt-extensions' }
GtLWorkSessionOperation >> gtCancelActionFor: anAction [
	<gtAction>
	(self isEnded or: [ self isPlan ]) ifTrue: [ ^ anAction noAction ].
	^ anAction button
		icon: BrGlamorousVectorIcons cancel;
		label: 'Cancel';
		action: [ self cancel ]
]

{ #category : 'gt-extensions' }
GtLWorkSessionOperation >> gtFailureFor: aView [
	<gtView>
	| aList |
	aList := aView columnedList
			title: 'Failure';
			priority: (failure ifNil: [ 12 ] ifNotNil: [ 5 ]);
			question: 'Which step failed, why, and where in the code (a frame opens its method)?';
			items: [ failure
					ifNil: [ {{'Failure'.
								'none: ' , self summary.
								self}} ]
					ifNotNil: [ self failureRows ] ];
			column: 'What'
				text: [ :each | each first ]
				width: 90;
			column: 'Detail' text: [ :each | each second ];
			send: [ :each | each third ];
			updateWhen: GtLWorkSessionChanged in: [ workSession announcer ].
	self canDebugFailure
		ifTrue: [ aList
				actionButtonIcon: BrGlamorousVectorIcons debug
				tooltip: 'Debug the failure on a copy of its stack'
				action: [ :aButton | self debugFailure ] ].
	^ aList
]

{ #category : 'gt-extensions' }
GtLWorkSessionOperation >> gtOutcomeFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Outcome';
		priority: (self isEnded ifTrue: [ 7 ] ifFalse: [ 11 ]);
		question: 'How did this operation end, why, and at which step?';
		items: [ self outcomeRows ];
		column: 'What'
			text: [ :each | each key ]
			width: 80;
		column: 'Value' text: [ :each | each value ifNil: [ '' ] ];
		updateWhen: GtLWorkSessionChanged in: [ workSession announcer ]
]

{ #category : 'views' }
GtLWorkSessionOperation >> gtPlanFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Plan';
		priority: 8;
		question: 'What will this operation do, which steps only check, and after which step is it no longer undone by stopping it?';
		items: [ steps ];
		column: '#'
			text: [ :each :anIndex | anIndex printString ]
			width: 40;
		column: 'Step'
			text: [ :each | each label ]
			width: 170;
		column: 'Marker'
			text: [ :each | 
				each isCommitPoint
					ifTrue: [ each markerText asRopedText bold ]
					ifFalse: [ each markerText ] ]
			width: 160;
		column: 'Intent' text: [ :each | each intent ifNil: [ '' ] ];
		updateWhen: GtLWorkSessionChanged in: [ workSession announcer ]

]

{ #category : 'actions' }
GtLWorkSessionOperation >> gtRunPlanActionFor: anAction [
	"A Create plan runs through its GtLWorkSessionCreatePlan: the workbench must add the new session, which no work session's queue does."

	<gtAction>
	(self isPlan and: [ kindKey ~= #create ]) ifFalse: [ ^ anAction noAction ].
	^ anAction button
		icon: BrGlamorousVectorIcons play;
		label: 'Run';
		tooltip: 'Run this plan: submit the operation shown, as it is';
		id: #'run-plan';
		priority: 1;
		action: [ :aButton | 
			workSession submit: self.
			aButton phlow fireToolUpdateWish ]
]

{ #category : 'gt-extensions' }
GtLWorkSessionOperation >> gtStepsFor: aView [
	<gtView>
	^ aView columnedTree
		title: 'Steps';
		priority: 10;
		question: 'Which steps does this operation run, how far is each, how long did it take, and where did it stop?';
		items: [ steps ];
		children: [ :each | each subSteps ];
		expandAll;
		column: 'Step' text: [ :each | each label ];
		column: 'State'
			text: [ :each | each stateText ]
			width: 90;
		column: 'Started'
			text: [ :each | each record startedText ]
			width: 70;
		column: 'Duration'
			text: [ :each | each record durationText ]
			width: 70;
		column: 'Progress'
			text: [ :each | each progressText ]
			width: 120;
		column: 'Message' text: [ :each | each message ifNil: [ '' ] ];
		updateWhen: GtLWorkSessionChanged in: [ workSession announcer ]
]

{ #category : 'views' }
GtLWorkSessionOperation >> gtTraceFor: aView [
	<gtView>
	^ aView columnedTree
		title: 'Trace';
		priority: 12;
		question: 'What did each step do, when, for how long, with which commands, files, waits, remote calls and decisions?';
		items: [ steps ];
		children: [ :each | each traceChildren ];
		expandAll;
		column: 'Step / entry'
			text: [ :each | each traceLabel ]
			width: 170;
		column: 'Started'
			text: [ :each | each traceTimeText ]
			width: 70;
		column: 'Duration'
			text: [ :each | each traceDurationText ]
			width: 70;
		column: 'What' text: [ :each | each traceDetailText ];
		updateWhen: GtLWorkSessionChanged in: [ workSession announcer ]
]

{ #category : 'children' }
GtLWorkSessionOperation >> handOver: aProcessIdentity [
	self children remove: aProcessIdentity ifAbsent: [ nil ].
	self handedOver add: aProcessIdentity.
	^ aProcessIdentity
]

{ #category : 'children' }
GtLWorkSessionOperation >> handOverChildren [
	"The one definition of a commit point: once its step is done, the processes the operation started are no longer its own, so a later failure or cancel leaves them running."

	self children copy do: [ :each | self handOver: each ]
]

{ #category : 'children' }
GtLWorkSessionOperation >> handedOver [
	^ handedOver ifNil: [ handedOver := OrderedCollection new ]
]

{ #category : 'journal' }
GtLWorkSessionOperation >> id [
	"The VM session of the manager that ran it and a random part: two managers in a row never share an id. It does not draw from the environment's id generator, which names work sessions."

	^ id
		ifNil: [ id := (workSession environment vmSessionId ifNil: [ 'vm' ]) asString , '-'
					, (UUID new asString36 first: 8) ]
]

{ #category : 'testing' }
GtLWorkSessionOperation >> isCancelRequested [
	^ cancelRequested
]

{ #category : 'testing' }
GtLWorkSessionOperation >> isCancelled [
	^ state = #cancelled
]

{ #category : 'testing' }
GtLWorkSessionOperation >> isCommittedAfter: aStep [
	"Whether a commit point after aStep was passed: from then on what aStep did is kept, whatever happens next."

	^ (steps copyAfter: aStep)
		anySatisfy: [ :each | each isCommitPoint and: [ each isDone ] ]
]

{ #category : 'testing' }
GtLWorkSessionOperation >> isDone [
	^ state = #done
]

{ #category : 'testing' }
GtLWorkSessionOperation >> isEndTold [
	"Whether my whenEnded: blocks ran: I ended and my work session's status follows my end. An earlier version of this code did not note it: when it made me, my end was told if I ended."

	^ endTold ifNil: [ self isEnded ]
]

{ #category : 'testing' }
GtLWorkSessionOperation >> isEnded [
	^ #(#done #failed #cancelled #refused #interrupted) includes: state
]

{ #category : 'testing' }
GtLWorkSessionOperation >> isFailed [
	^ state = #failed
]

{ #category : 'testing' }
GtLWorkSessionOperation >> isInterrupted [
	^ state = #interrupted
]

{ #category : 'testing' }
GtLWorkSessionOperation >> isPending [
	^ state = #pending
]

{ #category : 'testing' }
GtLWorkSessionOperation >> isPlan [
	"Built to be shown and never submitted: Run submits me."

	^ self isPending and: [ builder isNil and: [ workSession queue isNew: self ] ]
]

{ #category : 'testing' }
GtLWorkSessionOperation >> isRefused [
	^ state = #refused
]

{ #category : 'restoring' }
GtLWorkSessionOperation >> isRunByTheLeaseHolder [
	"An operation without an end line was cut only when its writer is gone: while its writer holds a live lease, it still runs there."

	| aLease aHolder |
	(writer isNil or: [ writer = workSession environment vmSessionId ])
		ifTrue: [ ^ false ].
	aLease := workSession workbench lease.
	aHolder := [ aLease currentHolder ] on: Error do: [ :anError | ^ false ].
	aHolder ifNil: [ ^ false ].
	^ (aHolder at: 'vmSessionId' ifAbsent: [ nil ]) = writer
		and: [ (aLease isStale: aHolder) not ]
]

{ #category : 'testing' }
GtLWorkSessionOperation >> isRunningElsewhere [
	^ state = #runningElsewhere
]

{ #category : 'journal' }
GtLWorkSessionOperation >> journalEnded [
	workSession journal
		append: ((self journalLine: 'operationEnded')
				at: 'state' put: state;
				at: 'outcome'
					put: (self outcome ifNotNil: [ :anOutcome | anOutcome asDictionary ]);
				at: 'summary' put: self summary;
				at: 'requestedBy' put: self requestedBy;
				at: 'result' put: (result isString ifTrue: [ result ] ifFalse: [ nil ]);
				at: 'failure'
					put: (failure ifNotNil: [ :anError | anError messageText asString ]);
				at: 'recoveryProblems' put: self recoveryProblems asArray;
				at: 'stepStates' put: (steps collect: [ :each | each state ]) asArray;
				yourself)
]

{ #category : 'journal' }
GtLWorkSessionOperation >> journalLine: anEvent [
	^ OrderedDictionary new
		at: 'event' put: anEvent;
		at: 'operation' put: self id;
		at: 'kind' put: kindKey;
		at: 'workSession' put: workSession id;
		at: 'writer' put: workSession environment vmSessionId;
		at: 'time' put: workSession now printString;
		yourself
]

{ #category : 'journal' }
GtLWorkSessionOperation >> journalRefused [
	workSession journal
		append: ((self journalLine: 'operationRefused')
				at: 'requestedBy' put: self requestedBy;
				at: 'reason' put: refusalReason;
				at: 'summary' put: self summary;
				yourself)
]

{ #category : 'journal' }
GtLWorkSessionOperation >> journalStarted [
	workSession journal
		append: ((self journalLine: 'operationStarted')
				at: 'requestedBy' put: self requestedBy;
				at: 'plan' put: (steps collect: [ :each | each label ]) asArray;
				at: 'intents' put: (steps collect: [ :each | each intent ]) asArray;
				at: 'markers'
					put: (steps
							collect: [ :each | each marker ifNotNil: [ :aMarker | aMarker asString ] ])
							asArray;
				yourself)
]

{ #category : 'journal' }
GtLWorkSessionOperation >> journalStepEnded: aStep [
	workSession journal
		append: ((self journalLine: 'stepEnded')
				at: 'step' put: aStep asJournalDictionary;
				yourself)
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> kind [
	"The kind of the workbench's registry; nil for a key the registry does not know, such as one in the journal of another version."

	workSession ifNil: [ ^ nil ].
	^ workSession workbench registry kindAt: kindKey ifAbsent: [ nil ]
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> kindKey [
	^ kindKey
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> label [
	^ self kind
		ifNil: [ self class labelFor: kindKey ]
		ifNotNil: [ :aKind | aKind label ]
]

{ #category : 'testing' }
GtLWorkSessionOperation >> leavesNoRow [
	"A create that failed or was cancelled before it wrote anything leaves no row: a rescan would not find it either, and every action of such a row would fail."

	^ kindKey = #create
		and: [ (self isFailed or: [ self isCancelled ]) and: [ workSession isPersisted not ] ]
]

{ #category : 'testing' }
GtLWorkSessionOperation >> losesWork [
	^ steps anySatisfy: [ :each | each losesWork ]
]

{ #category : 'running' }
GtLWorkSessionOperation >> markCancelled: aString [
	state := #cancelled.
	steps
		do: [ :each | (each isRunning or: [ each isPending ]) ifTrue: [ each beCancelled ] ].
	result := aString
]

{ #category : 'testing' }
GtLWorkSessionOperation >> needsConfirmation [
	"Decided by the plan: an operation that deletes, or that has a step that loses work, is shown and confirmed before it runs."

	^ self losesWork
		or: [ self kind ifNil: [ false ] ifNotNil: [ :aKind | aKind isDestructive ] ]
]

{ #category : 'private' }
GtLWorkSessionOperation >> noteFailedReaction: anError [
	| aText |
	aText := 'a block given to whenEnded: failed: ' , anError description.
	self reactionFailures add: aText.
	workSession workbench monitor noteError: self label , ': ' , aText
]

{ #category : 'running' }
GtLWorkSessionOperation >> noteRecoveryFailure: anError while: aString [
	self recoveryProblems add: aString , ': ' , anError messageText asString
]

{ #category : 'deprecated' }
GtLWorkSessionOperation >> onEnd: aBlock [
	"Kept for the steps an earlier version of this code built, still in flight when this version was loaded: use addEndAction:."

	self addEndAction: aBlock
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> outcome [
	"How I ended; nil while I am pending or running, here or in the manager that holds the lease."

	self isEnded ifFalse: [ ^ nil ].
	^ GtLOperationOutcome
		kind: state
		reason: self endReason
		step: (self endStep ifNotNil: [ :aStep | aStep label ])
]

{ #category : 'gt-extensions' }
GtLWorkSessionOperation >> outcomeRows [
	"Rows of the Outcome view. A plan pane builds its tabs once, before Run, so a pending or running operation answers a row that says so."

	^ self outcome
		ifNil: [ {'Kind' -> ('not ended yet: ' , self summary)} ]
		ifNotNil: [ :anOutcome | 
			{'Kind' -> anOutcome kind.
				'Reason' -> anOutcome reason.
				'Step' -> anOutcome step} ]
]

{ #category : 'children' }
GtLWorkSessionOperation >> own: aProcessIdentity [
	self children add: aProcessIdentity.
	^ aProcessIdentity
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> plannedAfter [
	"How many operations the queue had admitted when my steps were built as a plan, before I was submitted; nil when they are built as I run."

	^ plannedAfter
]

{ #category : 'printing' }
GtLWorkSessionOperation >> printOn: aStream [
	aStream nextPutAll: self summary
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> reactionFailures [
	"What went wrong in the blocks given to whenEnded:, as texts; they never change how I ended."

	^ reactionFailures ifNil: [ reactionFailures := OrderedCollection new ]
]

{ #category : 'private' }
GtLWorkSessionOperation >> reasonNotToWait [
	GtLWaitFailed refusalInTheActiveProcess ifNotNil: [ :aReason | ^ aReason ].
	self isRunningElsewhere
		ifTrue: [ ^ self label
				, ' runs in the manager that holds the lease: it never ends in this image' ].
	(self isPending and: [ (workSession queue history identityIncludes: self) not ])
		ifTrue: [ ^ self label , ' was never submitted: run its plan, or submit it, first' ].
	^ nil
]

{ #category : 'running' }
GtLWorkSessionOperation >> recordFailure: anError [
	| aContext |
	failure := anError.
	aContext := anError signalerContext.
	failureContext := aContext ifNotNil: [ aContext copyStack ].
	failureStack := (aContext
			ifNil: [ #() ]
			ifNotNil: [ (aContext stackOfSize: GtLStartupRun copiedStackDepth) collect: [ :each | self frameOf: each ] ])
			asArray.
	state := #failed.
	steps
		do: [ :each | each isRunning ifTrue: [ each failWith: anError messageText ] ]
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> recoveryProblems [
	^ recoveryProblems ifNil: [ recoveryProblems := OrderedCollection new ]
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> refusalReason [
	^ refusalReason
]

{ #category : 'testing' }
GtLWorkSessionOperation >> refusalWithoutConfirmation [
	"Why a caller that cannot confirm, such as the manager agent through MCP, may not run this plan: nil when the plan needs no confirmation. The text names what the plan would lose, as its Plan view does."

	| theStepsLosingWork |
	self needsConfirmation ifFalse: [ ^ nil ].
	theStepsLosingWork := steps select: [ :each | each losesWork ].
	theStepsLosingWork
		ifEmpty: [ ^ self label , ' needs a confirmation in the workbench: it is destructive' ].
	^ self label , ' needs a confirmation in the workbench: '
		, ('; ' join: (theStepsLosingWork collect: [ :each | each label , ' ' , each intent ]))
]

{ #category : 'running' }
GtLWorkSessionOperation >> refuse: aReason [
	self isPending ifFalse: [ ^ self ].
	state := #refused.
	refusalReason := aReason.
	endedAt := workSession now.
	self tellEndObservers
]

{ #category : 'children' }
GtLWorkSessionOperation >> release: aProcessIdentity [
	"A child that ended by itself."

	self children remove: aProcessIdentity ifAbsent: [ nil ]
]

{ #category : 'journal' }
GtLWorkSessionOperation >> requestedBy [
	^ requestedBy ifNil: [ 'API' ]
]

{ #category : 'journal' }
GtLWorkSessionOperation >> requestedBy: aString [
	requestedBy := aString
]

{ #category : 'private - journal' }
GtLWorkSessionOperation >> restoreEndFrom: aDictionary [
	"How the operation ended is read from its outcome. Read back ended: whenEnded: runs at once."

	| anOutcome |
	anOutcome := GtLOperationOutcome fromJournalLine: aDictionary.
	state := anOutcome kind.
	endedAt := GtLTraceEntry timeFrom: (aDictionary at: 'time').
	requestedBy
		ifNil: [ requestedBy := aDictionary at: 'requestedBy' ifAbsent: [ nil ] ].
	result := aDictionary
			at: 'result'
			ifAbsent: [ state = #failed ifTrue: [ nil ] ifFalse: [ anOutcome reason ] ].
	(aDictionary
		at: 'failure'
		ifAbsent: [ state = #failed ifTrue: [ anOutcome reason ] ifFalse: [ nil ] ])
		ifNotNil: [ :aText | failure := Error new messageText: aText ].
	recoveryProblems := (aDictionary at: 'recoveryProblems' ifAbsent: [ #() ])
			asOrderedCollection.
	(aDictionary at: 'stepStates' ifAbsent: [ #() ])
		withIndexDo: [ :aState :anIndex | 
			anIndex <= steps size
				ifTrue: [ (steps at: anIndex) restoreState: aState asSymbol ] ].
	endTold := true
]

{ #category : 'journal' }
GtLWorkSessionOperation >> restoreFromJournalLines: theLines [
	| linesByEvent |
	id := theLines first at: 'operation'.
	writer := theLines first at: 'writer' ifAbsent: [ nil ].
	linesByEvent := theLines groupedBy: [ :each | each at: 'event' ].
	(linesByEvent at: 'operationRefused' ifAbsent: [ nil ])
		ifNotNil: [ :theRefusals | ^ self restoreRefusalFrom: theRefusals first ].
	(linesByEvent at: 'operationStarted' ifAbsent: [ nil ])
		ifNotNil: [ :theStarts | self restoreStartFrom: theStarts first ].
	(linesByEvent at: 'stepEnded' ifAbsent: [ #() ])
		do: [ :each | self restoreStepFrom: (each at: 'step') ].
	(linesByEvent at: 'operationEnded' ifAbsent: [ nil ])
		ifNil: [ self restoreWithoutEnd ]
		ifNotNil: [ :theEnds | self restoreEndFrom: theEnds first ]
]

{ #category : 'private - journal' }
GtLWorkSessionOperation >> restoreRefusalFrom: aLine [
	"Read back ended: whenEnded: runs at once."

	requestedBy := aLine at: 'requestedBy' ifAbsent: [ nil ].
	state := #refused.
	refusalReason := aLine at: 'reason' ifAbsent: [ '' ].
	endedAt := GtLTraceEntry timeFrom: (aLine at: 'time').
	endTold := true
]

{ #category : 'journal' }
GtLWorkSessionOperation >> restoreStartFrom: aDictionary [
	| theIntents theMarkers |
	requestedBy := aDictionary at: 'requestedBy' ifAbsent: [ nil ].
	startedAt := GtLTraceEntry timeFrom: (aDictionary at: 'time').
	theIntents := aDictionary at: 'intents' ifAbsent: [ #() ].
	theMarkers := aDictionary at: 'markers' ifAbsent: [ #() ].
	(aDictionary at: 'plan' ifAbsent: [ #() ])
		doWithIndex: [ :aLabel :anIndex | 
			(self addStep: aLabel do: nil)
				restoreIntent: (theIntents at: anIndex ifAbsent: [ nil ])
				marker: (theMarkers at: anIndex ifAbsent: [ nil ]) ]
]

{ #category : 'journal' }
GtLWorkSessionOperation >> restoreStepFrom: aDictionary [
	| anIndex |
	anIndex := aDictionary at: 'index' ifAbsent: [ 0 ].
	[ steps size < anIndex ]
		whileTrue: [ self addStep: (aDictionary at: 'label') do: nil ].
	(anIndex = 0
		ifTrue: [ self addStep: (aDictionary at: 'label') do: nil ]
		ifFalse: [ steps at: anIndex ]) restoreFrom: aDictionary
]

{ #category : 'private - journal' }
GtLWorkSessionOperation >> restoreWithoutEnd [
	"No end line: the lease holder still runs the operation, or a quit cut it; one cut ended here, so whenEnded: runs at once."

	self isRunByTheLeaseHolder
		ifTrue: [ self beRunningElsewhere ]
		ifFalse: [ self beInterrupted.
			endTold := true ]
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> result [
	^ result
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> result: anObject [
	result := anObject
]

{ #category : 'running' }
GtLWorkSessionOperation >> run [
	state := #running.
	startedAt := workSession now.
	self announceChange.
	[ [ [ cancelRequested
		ifTrue: [ GtLOperationCancelled signal: 'cancelled before it started' ].
	self buildSteps.
	self journalStarted.
	steps
		do: [ :each | 
			cancelRequested
				ifTrue: [ GtLOperationCancelled signal: 'cancelled before ' , each label ].
			each run.
			each isCommitPoint ifTrue: [ self handOverChildren ] ].
	state := #done ]
		on: GtLOperationCancelled
		do: [ :aCancel | self markCancelled: aCancel messageText ] ]
		on: Error
		do: [ :anError | self recordFailure: anError ] ] ensure: [ self finish ]
]

{ #category : 'running' }
GtLWorkSessionOperation >> runEndActions [
	self endActions
		do: [ :each | 
			[ each value: self ]
				on: Error
				do: [ :anError | self noteRecoveryFailure: anError while: 'recovery failed' ] ]
]

{ #category : 'initialization' }
GtLWorkSessionOperation >> setKindKey: aSymbol workSession: aWorkSession [
	kindKey := aSymbol.
	workSession := aWorkSession.
	steps := OrderedCollection new.
	state := #pending.
	cancelRequested := false.
	endTold := false.
	endMutex := Mutex new
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> startedAt [
	^ startedAt
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> state [
	^ state
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> steps [
	^ steps
]

{ #category : 'children' }
GtLWorkSessionOperation >> stopOwnedChildren [
	"TERM, then KILL after the terminate timeout, by identity; a child that survives stays owned and is reported in the result."

	| anEnvironment |
	self children ifEmpty: [ ^ self ].
	anEnvironment := workSession environment.
	self children copy
		do: [ :each | 
			[ anEnvironment processRunner
				terminate: each
				waiter: anEnvironment waiter
				timeout: workSession workbench settings terminateTimeout ]
				on: Error
				do: [ :anError | self noteRecoveryFailure: anError while: 'could not stop ' , each printString ].
			(each isAliveIn: anEnvironment processRunner)
				ifFalse: [ self children remove: each ] ].
	self children
		ifNotEmpty: [ :theAlive | 
			result := 'children still alive: '
					, (', ' join: (theAlive collect: [ :each | each printString ])) ].
	workSession childrenStoppedBy: self
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> summary [
	^ self recoveryProblems
		inject: self basicSummary
		into: [ :aSummary :aProblem | aSummary , '; ' , aProblem ]
]

{ #category : 'private' }
GtLWorkSessionOperation >> tell: anEndObserver [
	"A block that fails is noted, never re-signalled, whichever process tells it: the operation's, the probe's or the caller's."

	[ anEndObserver value: self ]
		on: Error
		do: [ :anError | self noteFailedReaction: anError ]
]

{ #category : 'private' }
GtLWorkSessionOperation >> tellEndObservers [
	"Once: after my end and the probe that follows it, or at once when I was refused or no probe follows, so the status the blocks read shows my effect."

	| theObservers |
	theObservers := self endMutex
			critical: [ self isEndTold
					ifTrue: [ #() ]
					ifFalse: [ | them |
						endTold := true.
						them := self endObservers asArray.
						endObservers := nil.
						them ] ].
	theObservers do: [ :each | self tell: each ]
]

{ #category : 'waiting' }
GtLWorkSessionOperation >> waitWithin: aDuration [
	"Blocks the calling process until whenEnded: would run, and answers my outcome. Signals GtLWaitTimedOut when that did not happen within aDuration, and GtLWaitFailed at once when it never can: I was never submitted, another manager runs me, or this is the UI process, which a step may need (react with whenEnded: there)."

	| aSemaphore |
	self reasonNotToWait
		ifNotNil: [ :aReason | ^ GtLWaitFailed signal: aReason lastSeen: self ].
	aSemaphore := Semaphore new.
	self whenEnded: [ :anOperation | aSemaphore signal ].
	(aSemaphore waitTimeoutMilliseconds: aDuration asMilliSeconds)
		ifTrue: [ ^ GtLWaitTimedOut
				signal: self label , ' did not end within ' , (GtLWaitFailed textOf: aDuration)
						, '; it is ' , self summary
				lastSeen: self ].
	^ self outcome
]

{ #category : 'waiting' }
GtLWorkSessionOperation >> whenEnded: aBlock [
	"aBlock gets me once I ended, however (done, failed, cancelled, interrupted, or refused, also at admission), and after the probe that follows my end, so my work session's status shows my effect and aBlock may submit the next operation; at once when that happened already. It runs in a process of its own after a probe, or in the caller's when I was refused or that happened already. A block that fails is noted in reactionFailures and in the monitor's errors, whichever process runs it, and never changes how I ended. Answers me."

	| isToldAlready |
	isToldAlready := self endMutex
			critical: [ self isEndTold
					or: [ self endObservers add: aBlock.
						false ] ].
	isToldAlready ifTrue: [ self tell: aBlock ]
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> workSession [
	^ workSession
]

{ #category : 'journal' }
GtLWorkSessionOperation >> writer [
	"The VM session of the manager that journaled it; nil for an operation of this manager."

	^ writer
]
