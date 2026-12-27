"
I am one run of one plan: I run its steps, keep the undo of each, journal every event, and end once.

The runner makes and admits me for a submitted plan ({{gtMethod:GtLOperationRunner>>#submit:}}) and schedules my {{gtMethod:GtLOperation>>#run}}. My events ({{gtClass:GtLOperationEvent}}), appended to my target's journal as they happen, are my truth: my state, each step's run ({{gtMethod:GtLOperation>>#stepRuns}}), my pending undo ({{gtMethod:GtLOperation>>#pendingCompensations}}) and my outcome ({{gtMethod:GtLOperation>>#outcome}}) are computed from them, so after a restart I read back from the journal with the same views.

Each step runs its action's check, then its undo, decided on a read-only host and journaled first, then the change: a step whose undo or start cannot be journaled does not run. A commit point ({{gtMethod:GtLPlanStep>>#beCommitPoint}}) is the step past which I go forward rather than back: once it ends done, the undo recorded before it, its own included, is dropped, so a later failure undoes only the steps after it. On a failure or a cancel ({{gtMethod:GtLOperation>>#cancel}}) the pending undo runs, newest first, each checked first. My end runs in an ensure, so a terminated process still ends me (abandoned) and releases what I hold; what was not undone stays pending.

When I did not end done I offer my repairs, each a plan of its own: Undo ({{gtMethod:GtLOperation>>#undoPlanOn:}}), Plan again ({{gtMethod:GtLOperation>>#planAgainOn:}}) and Accept as is ({{gtMethod:GtLOperation>>#acceptAsIsPlanOn:}}). A fourth repair starts from the target, not from me: Retry ({{gtMethod:GtLTarget>>#retryPlanOf:kind:}}) plans a request of my kind again and repairs the last operation of that kind while the repair rule admits it. Once one repair repaired me, the others are refused.

Rules:
- a process a step starts and owns ({{gtMethod:GtLOperationStep>>#own:}}) is mine until the commit point: a cancel stops it at once and my undo stops it;
- a terminate of an operation's process goes once through {{gtMethod:GtLOperation class>>#terminateProcess:}}, since a second terminate of a terminating process can quit a headless image;
- a caller waits for my end with {{gtMethod:GtLOperation>>#waitWithin:}} or reacts to it with {{gtMethod:GtLOperation>>#whenEnded:}};
- a subscriber or a whenEnded: block that fails is a problem of mine ({{gtMethod:GtLOperation>>#problems}}), never my failure; an observer that fails is a problem of the environment ({{gtMethod:GtLOperationEnvironment>>#observerProblems}}); a journal line after the started one that cannot be written is kept in memory and flagged ({{gtMethod:GtLOperation>>#isJournalComplete}}).
"
Class {
	#name : 'GtLOperation',
	#superclass : 'Object',
	#instVars : [
		'id',
		'plan',
		'target',
		'environment',
		'events',
		'eventMutex',
		'readBack',
		'requester',
		'causeId',
		'parentId',
		'cancelRequested',
		'compensating',
		'ownedProcesses',
		'childOperations',
		'endActions',
		'readBackJournal',
		'alreadySubmitted',
		'failureStack',
		'liveSteps',
		'outputs',
		'secretOutputs',
		'compensationActions',
		'failureMessage',
		'journalProblems',
		'problems',
		'announcer',
		'process',
		'endObservers',
		'endTold',
		'endMutex',
		'leaseLost',
		'startedLine',
		'readProblem',
		'inertEnded',
		'leaseRefusal',
		'lastProgressAt',
		'keepsOwnedProcesses'
	],
	#classVars : [
		'TerminateMutex',
		'TerminatesSent'
	],
	#category : 'Gt4Llm-Operations-Running',
	#package : 'Gt4Llm-Operations',
	#tag : 'Running'
}

{ #category : 'terminating' }
GtLOperation class >> claimTerminateOf: aProcess [
	"An atomic test-and-set: answers true for the first caller only, so of two terminators, also one that preempts the other between its check and its terminate, only one sends terminate."

	^ self terminateMutex
		critical: [ (TerminatesSent includes: aProcess)
				ifTrue: [ false ]
				ifFalse: [ TerminatesSent add: aProcess.
					true ] ]
]

{ #category : 'printing' }
GtLOperation class >> displayTextOf: aValue [
	"The text a view shows for a value: nothing for nil, yes or no, a time to the second, a list joined by commas, a dictionary as its key: value pairs that have a value, nested JSON as JSON."

	aValue ifNil: [ ^ '' ].
	aValue isString ifTrue: [ ^ aValue asString ].
	aValue == true ifTrue: [ ^ 'yes' ].
	aValue == false ifTrue: [ ^ 'no' ].
	aValue isNumber ifTrue: [ ^ aValue printString ].
	(aValue isKindOf: DateAndTime)
		ifTrue: [ ^ (aValue printString first: 19) copyReplaceAll: 'T' with: ' ' ].
	aValue isDictionary
		ifTrue: [ ^ '; '
				join: ((aValue associations reject: [ :each | each value isNil ])
						collect: [ :each | 
							each key asString , ': '
								, ((each value isCollection and: [ each value isString not and: [ GtLJson isJson: each value ] ])
										ifTrue: [ GtLJson write: each value ]
										ifFalse: [ self displayTextOf: each value ]) ]) ].
	aValue isCollection
		ifTrue: [ ^ ', ' join: (aValue asArray collect: [ :each | self displayTextOf: each ]) ].
	^ aValue printString
]

{ #category : 'class initialization' }
GtLOperation class >> initialize [
	TerminateMutex := Mutex new.
	TerminatesSent := WeakIdentitySet new
]

{ #category : 'instance creation' }
GtLOperation class >> plan: aPlan target: aTarget environment: anEnvironment [
	^ self new setPlan: aPlan target: aTarget environment: anEnvironment
]

{ #category : 'instance creation' }
GtLOperation class >> readBack: theEvents id: anId [
	^ self new setReadBack: theEvents id: anId
]

{ #category : 'repairs' }
GtLOperation class >> refusalOfOwnedProcess: aPid of: aLabel [
	"The one text of the rule that an operation which still owns a process that runs is repaired only by its Undo (GtLOperation>>#ownedLiveProcessesOn:)."

	^ aLabel , ' still owns process ' , aPid printString , ': undo it first'
]

{ #category : 'terminating' }
GtLOperation class >> releaseTerminateClaimOf: aProcess [
	"Undoes claimTerminateOf: when no terminate was sent, so that a later caller can still send it."

	self terminateMutex critical: [ TerminatesSent remove: aProcess ifAbsent: [ nil ] ]
]

{ #category : 'terminating' }
GtLOperation class >> terminateMutex [
	TerminateMutex ifNil: [ self initialize ].
	^ TerminateMutex
]

{ #category : 'terminating' }
GtLOperation class >> terminateProcess: aProcess [
	"Terminates aProcess once: never one that ended or is already terminating, also one that ends itself (ProcessorScheduler>>#terminateRealActive, then Process>>#doTerminationFromYourself). Answers whether it terminated it.
	Invariant: a second terminate of a process that is terminating resumes it later in Process>>endProcess, whose return signals 'computation has been terminated' at the bottom of that process, which quits a headless image. The check and the terminate run above aProcess's priority (at it for a process at the highest priority, which then cannot preempt them either), so aProcess cannot start terminating in between, and only the first caller gets that far (claimTerminateOf:), so a second terminator never sends terminate either. A call that sends no terminate, also one that fails before it, gives up its claim (releaseTerminateClaimOf:).
	The core has no ^ inside a critical:, ensure: or ifCurtailed: block: a terminate that lands while such a return unwinds can fail to stop the process."

	| anActive aPriority isSent |
	aProcess ifNil: [ ^ false ].
	anActive := Processor activeProcess.
	aProcess == anActive ifTrue: [ ^ false ].
	(self claimTerminateOf: aProcess) ifFalse: [ ^ false ].
	aPriority := anActive priority.
	isSent := false.
	[ anActive
		priority: (aPriority max: (aProcess priority + 1 min: Processor highestPriority)).
	(aProcess isTerminated or: [ aProcess isTerminating ])
		ifFalse: [ isSent := true.
			aProcess terminate ] ]
		ensure: [ anActive priority: aPriority.
			isSent ifFalse: [ self releaseTerminateClaimOf: aProcess ] ].
	^ isSent
]

{ #category : 'running' }
GtLOperation >> abandonReason [
	"Why finish ends me abandoned: my process was terminated, or my submitter was before my started line was known to be whole."

	self isStartedLineInDoubt
		ifFalse: [ ^ self ownPendingCompensations
				ifEmpty: [ 'the operation process was terminated' ]
				ifNotEmpty: [ 'the operation process was terminated: its undo is pending' ] ].
	^ 'its started line may not have been written: '
		, ((problems detect: [ :each | each beginsWith: 'its started line may be torn: ' ] ifNone: [ nil ])
				ifNil: [ 'the submitting process was terminated' ]
				ifNotNil: [ :aProblem | aProblem allButFirst: 'its started line may be torn: ' size ])

]

{ #category : 'repairs' }
GtLOperation >> acceptAsIsPlanOn: aTarget [
	^ (aTarget environment plannerAt: 'acceptAsIs') planFor: (Dictionary new at: 'acceptOf' put: id; yourself) on: aTarget
]

{ #category : 'children' }
GtLOperation >> addChildOperation: anOperation [
	"Asked by the runner inside its mutex, before the child is admitted: a cancel of mine reaches it, also one that came first."

	childOperations add: anOperation.
	cancelRequested ifTrue: [ anOperation cancel ]
]

{ #category : 'ending' }
GtLOperation >> addEndAction: aBlock [
	"The end bookkeeping of a step (rule 7: a typed action that must tidy up however its operation ends): aBlock gets me once I ended, however I ended, before the resources are released and the end observers are told. A failing block is a problem of mine, never a failure."

	endActions add: aBlock
]

{ #category : 'live views' }
GtLOperation >> announceChange [
	[ self announcer announce: (GtLOperationChanged new operation: self) ]
		on: Error
		do: [ :anError | 
			problems add: 'a subscriber failed: ' , anError messageText.
			anError return: nil ]
]

{ #category : 'live views' }
GtLOperation >> announceProgress [
	"A step's message or progress: announced at most every 500 ms."

	| aNow |
	aNow := Time millisecondClockValue.
	(lastProgressAt isNil or: [ aNow - lastProgressAt >= 500 ])
		ifTrue: [ lastProgressAt := aNow.
			self announceChange ]
]

{ #category : 'journal' }
GtLOperation >> announceRefused [
	"After the runner's mutex: observers and subscribers learn of my refusal."

	(events detect: [ :each | each name = #refused ] ifNone: [ nil ]) ifNotNil: [ :anEvent | self tellAppended: anEvent ]
]

{ #category : 'journal' }
GtLOperation >> announceStarted [
	"After the runner's mutex: observers and subscribers learn of my started line, and a cancel that came first is journaled right after it."

	self tellAppended: events first.
	(cancelRequested and: [ (events anySatisfy: [ :each | each name = #cancelRequested ]) not ])
		ifTrue: [ self appendCancelRequested ]
]

{ #category : 'live views' }
GtLOperation >> announcer [
	^ announcer ifNil: [ announcer := Announcer new ]
]

{ #category : 'private' }
GtLOperation >> append: aName step: anIndex data: aDictionary [
	^ (self record: aName step: anIndex data: aDictionary keepUnwritten: true) key
]

{ #category : 'running' }
GtLOperation >> appendCancelRequested [
	"After my started line only: a cancel that came first (a child of a parent that was cancelling) is journaled right after it."

	self
		append: #cancelRequested
		step: nil
		data: (Dictionary new
				at: 'terminated' put: (ownedProcesses collect: [ :each | each printString ]) asArray;
				yourself)
]

{ #category : 'repairs' }
GtLOperation >> beAlreadySubmitted [
	alreadySubmitted := true
]

{ #category : 'running' }
GtLOperation >> cancel [
	(readBack or: [ self isEnded or: [ cancelRequested ] ]) ifTrue: [ ^ self ].
	cancelRequested := true.
	self termOwnedProcesses.
	childOperations copy do: [ :each | each cancel ].
	(events anySatisfy: [ :each | each name = #started ]) ifTrue: [ self appendCancelRequested ]
]

{ #category : 'accessing' }
GtLOperation >> causeId [
	^ causeId
]

{ #category : 'private' }
GtLOperation >> checkOf: aPlanStep in: aStep [
	^ [ aPlanStep action checkIn: aStep readOnly ]
		on: Error
		do: [ :anError | 
			(self isCancel: anError) ifTrue: [ anError pass ].
			anError return: (GtLCheck impossible: 'its check failed: ' , anError messageText) ]
]

{ #category : 'children' }
GtLOperation >> childOperations [
	^ childOperations copy
]

{ #category : 'running' }
GtLOperation >> commitAt: anIndex [
	self append: #committed step: anIndex data: Dictionary new.
	ownedProcesses removeAll: ownedProcesses copy
]

{ #category : 'running' }
GtLOperation >> compensate [
	"My own uncommitted steps, also when I am a repair: only an interrupted operation, or one whose undo failed, leaves undo pending. Never once this image lost the lease: the lease is asked before each undo, so no undo runs after the loss and the new holder finds them all pending in the journal."

	self isInert ifTrue: [ ^ self ].
	compensating := true.
	[ self runOwnPendingCompensations ] ensure: [ compensating := false ]
]

{ #category : 'journal' }
GtLOperation >> dataNamingMyTarget: aDictionary for: anEventName [
	"My target is known by another id than my plan's (a Create names its work session while it runs, GtLTarget>>#knownId): the first stepEnded line after that and my ended line give it as targetId, so a reader finds me under it, also when I never ended."

	| anId |
	(#(#stepEnded #ended) includes: anEventName) ifFalse: [ ^ aDictionary ].
	(target isNil or: [ plan isNil ]) ifTrue: [ ^ aDictionary ].
	anId := target knownId.
	(anId isNil or: [ anId = plan targetId ]) ifTrue: [ ^ aDictionary ].
	(anEventName = #stepEnded
		and: [ events anySatisfy: [ :each | each data isDictionary and: [ (each data at: 'targetId' ifAbsent: [ nil ]) = anId ] ] ])
		ifTrue: [ ^ aDictionary ].
	^ aDictionary copy
		at: 'targetId' put: anId;
		yourself
]

{ #category : 'private' }
GtLOperation >> endData: aState message: aMessage step: aStepOrNil [
	| aData |
	aData := OrderedDictionary new
			at: 'state' put: aState;
			at: 'message' put: aMessage;
			yourself.
	aStepOrNil
		ifNotNil: [ aData
				at: 'outputs' put: aStepOrNil outputs;
				at: 'secretOutputs' put: aStepOrNil secretOutputNames asArray;
				at: 'progress' put: aStepOrNil progressText;
				at: 'record' put: aStepOrNil record asDictionary ].
	^ aData
]

{ #category : 'running' }
GtLOperation >> endFailedBy: anError [
	"An error that escaped my run (a scheduler's handler): unless I ended already, I end failed with it and my end runs; after my end it is one of my problems."

	self hasEnded
		ifTrue: [ ^ self noteProblem: 'its process failed after its end: ' , anError messageText ].
	self noteFailure: anError.
	self endWith: #failed reason: (self failureReasonOfError: anError).
	self finish
]

{ #category : 'running' }
GtLOperation >> endWith: aState reason: aReason [
	self waitForChildOperations.
	self journalEnd: aState reason: aReason
]

{ #category : 'accessing' }
GtLOperation >> endedAt [
	"When my end line (ended or refused) was written; nil before I ended."

	^ (events reverse detect: [ :each | each isEnd ] ifNone: [ nil ]) ifNotNil: [ :anEvent | anEvent time ]
]

{ #category : 'accessing' }
GtLOperation >> environment [
	^ environment
]

{ #category : 'accessing' }
GtLOperation >> events [
	^ events
]

{ #category : 'accessing' }
GtLOperation >> failedStepLabels [
	^ (self stepRuns select: [ :each | each eventState = #failed ]) collect: [ :each | each label ]
]

{ #category : 'running' }
GtLOperation >> failureReasonOf: aPlanStep message: aMessage [
	"The reason I end failed with when aPlanStep failed and is not best effort."

	^ aPlanStep label , ': ' , aMessage
]

{ #category : 'running' }
GtLOperation >> failureReasonOfError: anError [
	"The reason I end failed with when anError came outside my steps."

	^ 'the operation failed: ' , anError messageText
]

{ #category : 'running' }
GtLOperation >> finish [
	"In the ensure: of run, so also when the process was terminated or a debugger abandoned it. A process terminated from another one runs this while the terminating process waits, so then only the TERM and the end line are written here; the wait for the children, the end actions, the release and the tell run in a process of their own, and I hold my resources until they ran."

	self hasEnded ifTrue: [ ^ self finishEnded ].
	self termOwnedProcesses.
	childOperations copy do: [ :each | each cancel ].
	[ self journalEnd: #abandoned reason: self abandonReason ]
		ensure: [ environment
				fork: [ [ self waitForChildOperations.
					self finishEnded ]
						on: Error
						do: [ :anError | anError return: (problems add: 'its end failed: ' , anError messageText) ] ]
				at: environment priority
				named: 'End of ' , id ]
]

{ #category : 'running' }
GtLOperation >> finishEnded [
	"An operation that lost the lease is inert, so it runs no end action and no end hook and persists nothing; it releases its resources and tells, in memory only. Inertness is decided here too: an operation whose end line was written just before this image noted the loss is inert as well."

	self isInertAtEnd ifTrue: [ ^ [ environment runner release: self ] ensure: [ self tellEndObservers ] ].
	[ self runEndActions ]
		ensure: [ [ environment runner release: self ]
				ensure: [ [ target operationEnded: self thenDo: [ self tellEndObservers ] ]
						on: Error
						do: [ :anError | 
							self noteProblem: 'its end could not be told after a look: ' , anError messageText.
							anError return: self tellEndObservers ] ] ]
]

{ #category : 'journal' }
GtLOperation >> forgetStartedEvent [
	"The started line was not written after all (its write failed before any byte reached the file): nothing of me is kept."

	startedLine := nil.
	events removeAll: (events select: [ :each | each name = #started ])
]

{ #category : 'private' }
GtLOperation >> frameTextOf: aContext [
	"aContext as one line: [] in, the receiver's class (the method's class in parentheses when it differs), the selector and the line."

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
	^ (aContext method isCompiledBlock ifTrue: [ '[] in ' ] ifFalse: [ '' ])
		, aClassText , '>>' , aMethod selector
		, (aLine ifNil: [ '' ] ifNotNil: [ ' line ' , aLine printString ])
]

{ #category : 'views' }
GtLOperation >> gtChildrenFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Children';
		question: 'Which child operations does this operation have, and in which state?';
		priority: 40;
		items: [ self childOperations asArray ];
		column: 'Child' text: [ :each | each printString ];
		column: 'State'
			text: [ :each | each state ]
			width: 110;
		updateWhen: GtLOperationChanged in: [ self announcer ]
]

{ #category : 'views' }
GtLOperation >> gtEventsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Events';
		question: 'Which events did this operation append, in which order, and with which data?';
		priority: 30;
		items: [ events copy ];
		column: '#' text: [ :each | each sequence ] width: 40;
		column: 'Event' text: [ :each | each name ] width: 160;
		column: 'Step' text: [ :each | each step ifNil: [ '' ] ] width: 40;
		column: 'Data' text: [ :each | GtLOperation displayTextOf: each data ];
		send: [ :each | each ];
		updateWhen: GtLOperationChanged in: [ self announcer ]
]

{ #category : 'views' }
GtLOperation >> gtOutputsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Outputs';
		question: 'Which outputs did each step leave for the later steps?';
		priority: 45;
		items: [ (self outputs associations
				flatCollect: [ :aStep | aStep value associations collect: [ :each | {aStep key. each key. GtLOperation displayTextOf: each value} ] ])
				, (self secretOutputs associations
						flatCollect: [ :aStep | aStep value keys collect: [ :each | {aStep key. each. '(secret: kept in memory only)'} ] ]) ];
		column: 'Step' text: [ :each | each first ] width: 40;
		column: 'Output' text: [ :each | each second ] width: 160;
		column: 'Value' text: [ :each | each third ];
		updateWhen: GtLOperationChanged in: [ self announcer ]
]

{ #category : 'views' }
GtLOperation >> gtOwnedProcessesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Owned processes';
		question: 'Which OS processes does this operation still own: a cancel TERMs them, its undo stops them?';
		priority: 41;
		items: [ self ownedProcesses asArray ];
		column: 'Process' text: [ :each | each printString ];
		updateWhen: GtLOperationChanged in: [ self announcer ]
]

{ #category : 'views' }
GtLOperation >> gtStepsFor: aView [
	<gtView>
	plan ifNil: [ ^ aView empty ].
	^ aView columnedList
		title: 'Steps';
		question: 'Which steps did this operation run, how did each end, how long did it take, and what became of its undo? Would a step with a check act if it ran now (Check now, in the step''s menu)?';
		priority: 10;
		items: [ self stepRuns ];
		column: '#'
			text: [ :each | each index ]
			width: 30;
		column: 'Step' text: [ :each | each label ];
		column: 'State'
			text: [ :each | each state ]
			width: 90;
		column: 'Started'
			text: [ :each | each startedText ]
			width: 70;
		column: 'Duration'
			text: [ :each | each durationText ]
			width: 70;
		column: 'Progress'
			text: [ :each | each progressText ]
			width: 120;
		column: 'Why' text: [ :each | each why ];
		column: 'Undo' text: [ :each | each undoText ];
		contextItemLabel: 'Check now'
			action: [ :anElement :aStepRun | anElement phlow spawnObject: aStepRun checkNow ];
		send: [ :each | each ];
		updateWhen: GtLOperationChanged in: [ self announcer ]
]

{ #category : 'views' }
GtLOperation >> gtSummaryFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Summary';
		question: 'What is this operation, who asked for it, how did it end, and does anything need attention?';
		priority: 5;
		items: [ {'Id' -> id.
				'Operation' -> self label.
				'Target' -> (plan ifNil: [ '?' ] ifNotNil: [ self journaledTargetIds last ]).
				'State' -> self state.
				'Outcome' -> self summary.
				'Cause' -> causeId.
				'Parent' -> parentId.
				'Requested by' -> requester.
				'Started' -> (events ifEmpty: [ nil ] ifNotEmpty: [ events first time ]).
				'Ended' -> ((events detect: [ :e | e isEnd ] ifNone: [ nil ]) ifNotNil: [ :e | e time ]).
				'Pending undo' -> (self pendingCompensations collect: [ :each | each value label ]) asArray.
				'Journal' -> (self isJournalComplete ifTrue: [ 'complete' ] ifFalse: [ journalProblems ifEmpty: [ leaseLost ] ifNotEmpty: [ journalProblems asArray ] ]).
				'Problems' -> problems asArray.
				'Read back' -> readBack} ];
		column: 'Property' text: [ :each | each key ] width: 120;
		column: 'Value' text: [ :each | GtLOperation displayTextOf: each value ];
		updateWhen: GtLOperationChanged in: [ self announcer ]
]

{ #category : 'views' }
GtLOperation >> gtUndoFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Pending undo';
		question: 'What would an Undo of this operation run, in which order, and which undo may have run already?';
		priority: 20;
		items: [ self pendingCompensations reversed ];
		column: 'Of step' text: [ :each | each key step ] width: 60;
		column: 'Undo' text: [ :each | each value label ];
		column: 'Recorded' text: [ :each | (each key data at: 'refined') ifTrue: [ 'while it ran' ] ifFalse: [ 'before it ran' ] ];
		column: 'Note' text: [ :each | (self undoMayHaveRun: each) ifTrue: [ 'may have run: Accept as is' ] ifFalse: [ '' ] ];
		updateWhen: GtLOperationChanged in: [ self announcer ]
]

{ #category : 'testing' }
GtLOperation >> hasBegunStartedLine [
	"Once the write of my started line began, I am never rolled back: the journal may hold it."

	^ startedLine notNil
]

{ #category : 'testing' }
GtLOperation >> hasEnded [
	^ inertEnded == true or: [ events anySatisfy: [ :each | each name = #ended ] ]
]

{ #category : 'accessing' }
GtLOperation >> id [
	^ id
]

{ #category : 'accessing' }
GtLOperation >> imageRecord [
	"The image that started me, from my started line: role, VM session, pid and start time."

	^ (events detect: [ :each | each name = #started ] ifNone: [ ^ nil ]) data at: 'image' ifAbsent: [ nil ]
]

{ #category : 'testing' }
GtLOperation >> isAlreadySubmitted [
	^ alreadySubmitted = true
]

{ #category : 'private' }
GtLOperation >> isCancel: anError [
	^ anError isKindOf: GtLOperationCancelled
]

{ #category : 'testing' }
GtLOperation >> isCancelRequested [
	^ cancelRequested
]

{ #category : 'undo' }
GtLOperation >> isCompensated: aRecordedEvent [
	^ events
		anySatisfy: [ :each | 
			each name = #compensated
				and: [ (each data at: 'of' ifAbsent: [ nil ]) = aRecordedEvent sequence ] ]
]

{ #category : 'testing' }
GtLOperation >> isCompensating [
	^ compensating
]

{ #category : 'testing' }
GtLOperation >> isDone [
	^ self state = #done
]

{ #category : 'ending' }
GtLOperation >> isEndTold [
	"Whether my whenEnded: blocks ran: the runner released what I held before."

	^ endTold == true
]

{ #category : 'testing' }
GtLOperation >> isEnded [
	"Done, failed, cancelled, refused or abandoned: my end line is written, or this image ended me. An operation read back interrupted has not ended: no image runs it any more, it waits for a repair, a rotation keeps its lines, and a wait for it is refused (reasonNotToWait)."

	^ #(#done #failed #cancelled #refused #abandoned) includes: self state
]

{ #category : 'testing' }
GtLOperation >> isInert [
	"Once this image lost the lease (a noted other holder, or a refused line) I do nothing more. Asked before every check, perform and undo."

	leaseLost
		ifNil: [ environment holdsLease
				ifFalse: [ self loseLeaseBecause: 'this image lost the lease to ' , environment lease holderText ] ].
	^ leaseLost notNil
]

{ #category : 'running' }
GtLOperation >> isInertAtEnd [
	"Asked once my end line is written, before my end actions, end hook and outcome: the loss may have been noted after my end line, when loseLeaseBecause: no longer stops me."

	(leaseLost isNil and: [ environment holdsLease not ])
		ifTrue: [ leaseLost := 'this image lost the lease to ' , environment lease holderText , ' after my end' ].
	^ leaseLost notNil
]

{ #category : 'testing' }
GtLOperation >> isInterrupted [
	"Read back without an end, from an image that no longer runs me (GtLTarget>>#stateOfUnended:image:)."

	^ self state = #interrupted
]

{ #category : 'testing' }
GtLOperation >> isJournalComplete [
	"Not once this image lost the lease: my later lines were never written."

	^ journalProblems isEmpty and: [ leaseLost isNil ]
]

{ #category : 'testing' }
GtLOperation >> isLive [
	"Admitted here and still this image's: not read back, and the lease was not lost (then a restore replaces me)."

	^ readBack not and: [ leaseLost isNil ]
]

{ #category : 'testing' }
GtLOperation >> isPending [
	^ self state = #pending
]

{ #category : 'testing' }
GtLOperation >> isReadBack [
	^ readBack
]

{ #category : 'testing' }
GtLOperation >> isReadOnly [
	"A read-back operation whose plan cannot be read is not read-only."

	^ plan notNil and: [ plan isReadOnly ]
]

{ #category : 'testing' }
GtLOperation >> isRefused [
	^ self state = #refused
]

{ #category : 'repairs' }
GtLOperation >> isRepair [
	^ plan notNil and: [ plan repairs notNil ]
]

{ #category : 'testing' }
GtLOperation >> isStartedLineInDoubt [
	"The write of my started line began, and did not return (a terminated submitter, a write error after bytes may have reached the file): a reader may not find the whole line."

	^ startedLine = #begun
]

{ #category : 'accessing' }
GtLOperation >> journal [
	readBack ifTrue: [ ^ readBackJournal ].
	^ target journalFor: plan
]

{ #category : 'initialization' }
GtLOperation >> journal: aJournal [
	readBackJournal := aJournal
]

{ #category : 'running' }
GtLOperation >> journalEnd: aState reason: aReason [
	"An operation of an image that lost the lease ends abandoned here only: nothing is written, and the end is kept in memory (inertEnded). When my started line is in doubt, its bytes are appended again first (a reader reads an identical line once), so my end never stands without a started line."

	| aData |
	self isStartedLineInDoubt
		ifTrue: [ self isInert
				ifFalse: [ [ self journal append: (events detect: [ :each | each name = #started ]) asDictionary.
					startedLine := #written ]
						on: GtLJournalUnavailable
						do: [ :anError | anError return: (journalProblems add: 'its started line could not be written again: ' , anError messageText) ] ] ].
	aData := OrderedDictionary new
			at: 'state' put: aState;
			at: 'reason' put: aReason;
			yourself.
	self isReadOnly ifFalse: [ aData at: 'epoch' put: (target ifNotNil: [ target nextEpoch ]) ].
	self
		append: #ended
		step: nil
		data: aData.
	((events anySatisfy: [ :each | each name = #ended ]) not and: [ leaseLost notNil ])
		ifTrue: [ inertEnded := true.
			self announceChange ]
]

{ #category : 'journal' }
GtLOperation >> journalProblems [
	^ journalProblems
]

{ #category : 'journal' }
GtLOperation >> journalRefusal [
	"A refusal line is worth having but never required."

	[ self journal append: events last asDictionary ]
		on: GtLJournalUnavailable
		do: [ :anError | journalProblems add: 'refused: ' , anError messageText ]
]

{ #category : 'journal' }
GtLOperation >> journaledTargetIds [
	"The ids my lines name my target by: my plan's, then the one a stepEnded or my ended line gives when my target took its id while I ran (dataNamingMyTarget:for:)."

	| theIds |
	theIds := OrderedCollection new.
	plan ifNotNil: [ theIds add: plan targetId ].
	events
		do: [ :each | 
			(each data isDictionary and: [ (each data at: 'targetId' ifAbsent: [ nil ]) isString ])
				ifTrue: [ (theIds includes: (each data at: 'targetId')) ifFalse: [ theIds add: (each data at: 'targetId') ] ] ].
	^ theIds
]

{ #category : 'running' }
GtLOperation >> keepOwnedProcesses [
	"The processes I and my child operations own get no signal when I stop (an image start): marked on all of them before any of them stops."

	keepsOwnedProcesses := true.
	childOperations do: [ :each | each keepOwnedProcesses ]
]

{ #category : 'accessing' }
GtLOperation >> kindKey [
	"The key of my plan's kind (create, undo, refreshImage…), nil while my plan is unknown."

	^ plan ifNotNil: [ :aPlan | aPlan kindKey ]
]

{ #category : 'accessing' }
GtLOperation >> label [
	^ plan ifNil: [ 'an operation whose plan is unknown' ] ifNotNil: [ plan label ]
]

{ #category : 'accessing' }
GtLOperation >> labelWithStart [
	"My label and when I started, as the Operations views show the time, so that a repair and what it repairs can be found in a list."

	^ self label
		, (self startedAt
				ifNil: [ '' ]
				ifNotNil: [ :aTime | ' of ' , (aTime asLocal printString first: 19) ])
]

{ #category : 'running' }
GtLOperation >> leaseLost [
	^ leaseLost
]

{ #category : 'running' }
GtLOperation >> leaseRefusal [
	"Why the lease refused my started line, if it did: the runner then stops every operation of this image."

	^ leaseRefusal
]

{ #category : 'running' }
GtLOperation >> leaseRefusal: aString [
	leaseRefusal := aString
]

{ #category : 'accessing' }
GtLOperation >> liveStepAt: anIndex [
	"The step that ran or runs the plan step at anIndex in this image, or nil (read back, or not started)."

	liveSteps ifNil: [ ^ nil ].
	^ liveSteps at: anIndex ifAbsent: [ nil ]
]

{ #category : 'running' }
GtLOperation >> loseLeaseBecause: aReason [
	"This image lost the lease: I stop without undo. My owned process trees get TERM, I write nothing more, and I end abandoned here only; the new holder reads me back interrupted with my undo pending, as the disk is."

	(readBack or: [ leaseLost notNil ]) ifTrue: [ ^ self ].
	self isEnded
		ifTrue: [ "Ended but not finished: no end action, end hook or outcome."
			endTold ifFalse: [ leaseLost := aReason ].
			^ self ].
	leaseLost := aReason.
	cancelRequested := true.
	self termOwnedProcesses.
	childOperations copy do: [ :each | each loseLeaseBecause: aReason ]
]

{ #category : 'private' }
GtLOperation >> newEvent: aName step: anIndex data: aDictionary [
	^ GtLOperationEvent new
		operationId: id
		sequence: events size + 1
		name: aName
		time: environment now
		step: anIndex
		data: (GtLJson canonical: aDictionary)
]

{ #category : 'running' }
GtLOperation >> noteFailure: anError [
	"A step's perform, or my run outside the steps, failed with anError: its first frames go into the step's end line."

	failureStack := self stackOf: anError
]

{ #category : 'outputs' }
GtLOperation >> noteOutput: aKey value: aValue step: anIndex secret: aBoolean [
	((aBoolean ifTrue: [ secretOutputs ] ifFalse: [ outputs ]) at: anIndex ifAbsentPut: [ Dictionary new ])
		at: aKey asString
		put: aValue
]

{ #category : 'accessing' }
GtLOperation >> noteProblem: aString [
	problems add: aString
]

{ #category : 'accessing' }
GtLOperation >> outcome [
	"How I ended, for the callers that read it (a script's wait, the MCP tools): my state (done, failed, cancelled, refused, interrupted or abandoned), my reason and the step I ended at."

	| anEndStep |
	anEndStep := self stepRuns
			detect: [ :each | #(#failed #cancelled #interrupted) includes: each eventState ]
			ifNone: [ nil ].
	^ GtLOperationOutcome
		kind: self state
		reason: self reason
		step: (anEndStep ifNotNil: [ :aStepRun | aStepRun label ])
]

{ #category : 'outputs' }
GtLOperation >> outputOf: aReference [
	"Secret outputs live only in memory: after a restart a step that needs one is impossible."

	(self outputsOfStep: aReference stepIndex)
		at: aReference key
		ifPresent: [ :aValue | ^ aValue ].
	(secretOutputs at: aReference stepIndex ifAbsent: [ nil ])
		ifNotNil: [ :theOutputs | 
			(theOutputs includesKey: aReference key)
				ifTrue: [ ^ theOutputs at: aReference key ] ].
	^ self
		error: 'step ' , aReference stepIndex printString , ' has no output ' , aReference key
]

{ #category : 'accessing' }
GtLOperation >> outputs [
	"The outputs of my steps by step index, in memory (secret ones apart)."

	^ outputs
]

{ #category : 'outputs' }
GtLOperation >> outputsOfStep: anIndex [
	"The outputs of my step anIndex (secret ones apart): those its stepEnded lines hold, so an operation read back from its journal has them too, and those in memory."

	| theOutputs |
	theOutputs := Dictionary new.
	events
		do: [ :each | 
			(each name = #stepEnded and: [ each step = anIndex ])
				ifTrue: [ theOutputs addAll: (each data at: 'outputs' ifAbsent: [ Dictionary new ]) ] ].
	(outputs at: anIndex ifAbsent: [ nil ])
		ifNotNil: [ :theMine | theOutputs addAll: theMine ].
	^ theOutputs
]

{ #category : 'running' }
GtLOperation >> own: aProcess [
	ownedProcesses add: aProcess
]

{ #category : 'running' }
GtLOperation >> own: aProcess from: aStep [
	"Owned until the commit point: a cancel TERMs it at once, and its undo, journaled now, stops it and deletes the files the step said it leaves (GtLOperationStep>>#own:leaving:)."

	self own: aProcess.
	aStep
		addCompensation: (GtLStopProcessTreeAction
				process: aProcess
				leaving: (aStep leftoversOf: aProcess))
]

{ #category : 'undo' }
GtLOperation >> ownPendingCompensations [
	"My recorded undo after my last commit that I did not run done or skipped myself, each with its action (read back from its record after a restart). Only the undo of a step whose stepStarted line is in the journal: a step that never started never needs its undo."

	| thePending theStarted |
	thePending := OrderedCollection new.
	theStarted := Set new.
	events
		do: [ :each | 
			each name = #committed ifTrue: [ thePending removeAll: thePending copy ].
			each name = #compensationRecorded ifTrue: [ thePending add: each ].
			each name = #stepStarted ifTrue: [ theStarted add: each step ].
			(each name = #compensated and: [ #('done' 'skipped') includes: (each data at: 'state') asString ])
				ifTrue: [ thePending removeAllSuchThat: [ :aRecorded | aRecorded sequence = (each data at: 'of') ] ] ].
	^ (thePending select: [ :each | theStarted includes: each step ])
		collect: [ :each | 
			each
				-> (compensationActions
						at: each sequence
						ifAbsent: [ GtLAction fromRecord: (each data at: 'action') ]) ]
]

{ #category : 'undo' }
GtLOperation >> ownedLiveProcessesOn: aHost [
	"The undos still pending of mine that stop a process which runs on aHost (an installer, an image started before my commit point): I still own those processes, and only my Undo stops them. A process my target holds as its own (a work session's agent image, GtLTarget>>#nameOfHeldProcessStoppedBy:) is handed over: it is not mine."

	^ (self pendingCompensations collect: [ :each | each value ])
		select: [ :each | 
			each stopsProcessTree
				and: [ (target isNil or: [ (target nameOfHeldProcessStoppedBy: each) isNil ])
						and: [ (aHost processWithPid: each pid startTime: each startTime) notNil ] ] ]
]

{ #category : 'accessing' }
GtLOperation >> ownedProcesses [
	^ ownedProcesses
]

{ #category : 'accessing' }
GtLOperation >> parentId [
	^ parentId
]

{ #category : 'undo' }
GtLOperation >> pendingCompensations [
	"Recorded and not yet run, after the last commit, in the order they were recorded; each with its action (read back from its record after a restart)."

	"Of an operation that is not a repair and is not repaired: its own pending undo and that of its repairs (a Plan again or Retry that was interrupted, or whose own undo failed; an Undo records none), less every undo that ran done or skipped in a step of an Undo of it (each step names the undo it runs)."

	^ self pendingCompensationsWithRepairs: self repairs
]

{ #category : 'undo' }
GtLOperation >> pendingCompensationsWithRepairs: theRepairs [
	"The one pending rule, also of the rotation, which gives the repairs it read."

	| thePending theUndone |
	(plan isNil or: [ self isRepair or: [ self state = #done or: [ theRepairs anySatisfy: [ :each | each isDone ] ] ] ]) ifTrue: [ ^ #() ].
	theUndone := Set new.
	theRepairs
		do: [ :aRepair | 
			aRepair stepRuns
				do: [ :aRun | 
					(aRun planStep undoes notNil and: [ #(#done #skipped) includes: aRun eventState ])
						ifTrue: [ theUndone add: aRun planStep undoes ] ] ].
	thePending := self ownPendingCompensations asOrderedCollection.
	theRepairs do: [ :aRepair | thePending addAll: aRepair ownPendingCompensations ].
	^ thePending reject: [ :each | theUndone includes: (self undoKeyOf: each key) ]
]

{ #category : 'accessing' }
GtLOperation >> plan [
	^ plan
]

{ #category : 'repairs' }
GtLOperation >> planAgainLabel [
	"The label of my Plan again, named after me as an Undo and an Accept as is are."

	^ 'Plan again ' , self label
]

{ #category : 'repairs' }
GtLOperation >> planAgainOn: aTarget [
	"A repair: my kind planned again from fresh facts, labelled as the repair it is. The repair rule of the runner judges it first, so a Plan again of an operation that ended done or was repaired says so, as Undo and Accept as is do; it is refused while my pending undo still stops a process that runs (GtLOperationRunner>>#ownedProcessRefusalOf:on:). A kind that no planner of this image reads is a refused plan, as an Undo or Accept as is that cannot run is."

	| aPlan aPlanner aRunner aRefusal |
	aRunner := aTarget environment runner.
	aPlanner := aTarget environment plannerAt: plan kindKey.
	aRefusal := (aRunner repairRefusalOf: id on: aTarget)
			ifNil: [ aPlanner isNil
					ifTrue: [ 'no planner reads the kind ' , plan kindKey printString , ' in this image' ] ].
	aRefusal
		ifNotNil: [ ^ GtLPlan new
				id: aTarget environment ids next;
				kindKey: plan kindKey;
				label: self planAgainLabel;
				targetId: aTarget id;
				request: plan request;
				repairs: id;
				refusal: aRefusal;
				yourself ].
	aPlan := aPlanner planFor: plan request on: aTarget.
	aPlan repairs: id.
	aPlan label: self planAgainLabel.
	aPlan journalsInParent: plan journalsInParent.
	aPlan refusal
		ifNil: [ (aRunner ownedProcessRefusalOf: id on: aTarget)
				ifNotNil: [ :aRefusalOfOwned | aPlan refusal: aRefusalOfOwned ] ].
	^ aPlan
]

{ #category : 'printing' }
GtLOperation >> printOn: aStream [
	aStream nextPutAll: self label; nextPutAll: ' ('; nextPutAll: (id ifNil: [ '?' ]); nextPutAll: ') '; print: self state
]

{ #category : 'accessing' }
GtLOperation >> problems [
	^ problems
]

{ #category : 'accessing' }
GtLOperation >> process [
	^ process
]

{ #category : 'initialization' }
GtLOperation >> readBackTarget: aTarget [
	"An operation read back learns the target whose journals hold it, so its repairs are found in all of them, and that target's environment."

	readBack
		ifTrue: [ target := aTarget.
			environment ifNil: [ environment := aTarget environment ] ]
]

{ #category : 'accessing' }
GtLOperation >> readProblem [
	^ readProblem
]

{ #category : 'accessing' }
GtLOperation >> reason [
	"The reason of my ended line, as text: a line of another shape (an ended line with no reason, or with a reason that is not a string) never makes my summary or outcome signal."

	| aReason |
	leaseLost ifNotNil: [ self isEnded ifTrue: [ ^ leaseLost ] ].
	aReason := (events reverse detect: [ :each | each isEnd ] ifNone: [ ^ nil ])
			data at: 'reason' ifAbsent: [ nil ].
	^ (aReason isNil or: [ aReason isString ])
		ifTrue: [ aReason ]
		ifFalse: [ aReason printString ]
]

{ #category : 'waiting' }
GtLOperation >> reasonNotToWait [
	"Why a wait for my end can never end, or nil: I was read back from a journal and have not ended (another image or an earlier start runs me; one that ended answers its outcome), or the active process must not block (GtLOperationEnvironment>>#waitRefusal:, which a client gives)."

	endTold ifTrue: [ ^ nil ].
	readBack
		ifTrue: [ self isEnded ifTrue: [ ^ nil ].
			^ self label , ' was read back from the journal and does not run in this image: it cannot be waited for here' ].
	^ environment waitRefusalOfTheActiveProcess
]

{ #category : 'journal' }
GtLOperation >> record: aName step: anIndex data: aDictionary keepUnwritten: aBoolean [
	"Answers the event -> nil once it is in my journal, or the event (or nil) -> why it is not.
	Invariant: once this image lost the lease I keep no event my journal did not get, and nothing more is written. A line the lease refuses stops every operation of this image at once, outside my locks. Any other failure is a journal problem (isJournalComplete); aBoolean keeps the event in memory then, except for the lines a step needs before its perform.
	Invariant: the event is in my events right before its bytes may reach the file, as the started one is, so a terminate between the bytes and the return never makes my next line, or the end that finish writes, repeat its number; a terminate before the bytes leaves a gap, which a reader accepts."

	| aNew aFailure aLeaseRefusal aLost |
	eventMutex
		critical: [ leaseLost
				ifNotNil: [ aLost := leaseLost ]
				ifNil: [ aNew := self
							newEvent: aName
							step: anIndex
							data: (self dataNamingMyTarget: aDictionary for: aName).
					[ self journal append: aNew asDictionary beforeWrite: [ events add: aNew ] ]
						on: GtLJournalUnavailable
						do: [ :anError | 
							aFailure := anError messageText.
							journalProblems add: aName , ': ' , aFailure.
							anError isLeaseRefusal ifTrue: [ aLeaseRefusal := aFailure ].
							anError hasWritten
								ifFalse: [ (aBoolean and: [ aLeaseRefusal isNil ])
										ifTrue: [ (events includes: aNew) ifFalse: [ events add: aNew ] ]
										ifFalse: [ events remove: aNew ifAbsent: [  ] ] ].
							anError return: nil ] ] ].
	aLost ifNotNil: [ ^ nil -> aLost ].
	aLeaseRefusal
		ifNotNil: [ self loseLeaseBecause: 'this image lost the lease: ' , aLeaseRefusal.
			environment runner
				stopInFlightBecause: 'this image lost the lease: ' , aLeaseRefusal.
			^ nil -> leaseLost ].
	(aFailure isNil or: [ events includes: aNew ])
		ifTrue: [ self tellAppended: aNew ].
	^ (aFailure isNil or: [ events includes: aNew ])
		ifTrue: [ aNew -> aFailure ]
		ifFalse: [ nil -> aFailure ]
]

{ #category : 'running' }
GtLOperation >> recordCompensation: anAction step: anIndex refined: aBoolean [
	"Write-ahead: the undo is in the journal before the change it undoes is made. Answers why it is not (nil when it is): a step whose undo line is not in the journal does not perform. An undo refined while the step runs is kept in memory when its line fails, since the change may be made already."

	| aRecord |
	aRecord := self
			record: #compensationRecorded
			step: anIndex
			data: (OrderedDictionary new
					at: 'action' put: anAction asRecord;
					at: 'label' put: anAction label;
					at: 'refined' put: aBoolean;
					yourself)
			keepUnwritten: aBoolean.
	aRecord key ifNotNil: [ :anEvent | compensationActions at: anEvent sequence put: anAction ].
	^ aRecord value
]

{ #category : 'running' }
GtLOperation >> refuse: aReason [
	| anEvent |
	anEvent := self
			newEvent: #refused
			step: nil
			data: (OrderedDictionary new
					at: 'reason' put: aReason;
					at: 'plan' put: plan asRecord;
					at: 'cause' put: causeId;
					at: 'parent' put: parentId;
					at: 'requester' put: self requesterRecord;
					yourself).
	events add: anEvent
]

{ #category : 'running' }
GtLOperation >> release: aProcess [
	"aProcess, which I owned, is no longer mine: it ended by itself (its long command wrote its exit code), or its step handed it over. The undo that would stop it is journaled as skipped, so neither my own undo nor an Undo of me read back after a cut offers to stop it."

	| anIdentity |
	ownedProcesses remove: aProcess ifAbsent: [ nil ].
	anIdentity := aProcess asProcessIdentity.
	(events
		select: [ :each | 
			each name = #compensationRecorded
				and: [ (self isCompensated: each) not
						and: [ (compensationActions at: each sequence ifAbsent: [ nil ])
								ifNil: [ false ]
								ifNotNil: [ :anAction | 
									anAction stopsProcessTree
										and: [ anAction pid = anIdentity pid
												and: [ anAction startTime = anIdentity startTime ] ] ] ] ] ])
		do: [ :each | 
			self
				append: #compensated
				step: each step
				data: (OrderedDictionary new
						at: 'of' put: each sequence;
						at: 'label' put: (each data at: 'label' ifAbsent: [ nil ]);
						at: 'state' put: #skipped;
						at: 'message'
							put: 'pid ' , anIdentity pid printString
									, ' is no longer owned: it ended by itself, or its step handed it over';
						yourself) ]
]

{ #category : 'children' }
GtLOperation >> removeChildOperation: anOperation [
	"A child rolled back before its started line is no child of mine."

	childOperations remove: anOperation ifAbsent: [ nil ]
]

{ #category : 'repairs' }
GtLOperation >> repairedBy [
	"The repair of me that ended done, or nil: then I am repaired, and my undo is no longer pending."

	^ self repairs detect: [ :each | each isDone ] ifNone: [ nil ]
]

{ #category : 'repairs' }
GtLOperation >> repairs [
	"The operations whose plan repairs me, from the runner's index (filled when they are admitted and when a target restores), or from my own journal when I am read back without a target: a repair journals where I journaled."

	target ifNotNil: [ ^ target environment runner repairsOf: id ].
	^ self journal
		ifNil: [ #() ]
		ifNotNil: [ :aJournal | aJournal operations select: [ :each | each plan notNil and: [ each plan repairs = id ] ] ]
]

{ #category : 'accessing' }
GtLOperation >> requestedBy [
	"Who asked, as the views and journals show it: the requester named, else API. Every operation a target lists answers it, a core operation such as an Undo as well as a workbench's."

	^ self requesterRecord ifNil: [ 'API' ]
]

{ #category : 'accessing' }
GtLOperation >> requestedBy: aString [
	requester := aString
]

{ #category : 'accessing' }
GtLOperation >> requester [
	^ requester
]

{ #category : 'initialization' }
GtLOperation >> requester: aRequester cause: aCauseId parent: aParentId [
	requester := aRequester.
	causeId := aCauseId.
	parentId := aParentId
]

{ #category : 'accessing' }
GtLOperation >> requesterRecord [
	"Who asked, as data: a requester object is journaled by its print string, never as an object the JSON writer refuses."

	^ (GtLJson isJson: requester)
		ifTrue: [ requester ]
		ifFalse: [ requester printString ]
]

{ #category : 'running' }
GtLOperation >> run [
	"An operation that its submitter ended before it ran (the submitter was terminated after its started line) does not run."

	self isEnded ifTrue: [ ^ self ].
	process := Processor activeProcess.
	[ self runSteps ] ensure: [ self finish ]
]

{ #category : 'running' }
GtLOperation >> runCompensation: anAction of: aRecordedEvent [
	"An undo is checked before it runs (satisfied when the world already is as it leaves it), its start is journaled before its perform (compensationStarted), and the lease is asked before its check and before its perform. An undo whose start line cannot be written does not run."

	| aStep aCheck aState aMessage |
	self isInert ifTrue: [ ^ self ].
	aStep := GtLOperationStep
			operation: self
			planStep: ((GtLPlanStep index: aRecordedEvent step action: anAction) label: 'Undo: ' , anAction label).
	aCheck := [ anAction checkIn: aStep readOnly ]
			on: Error
			do: [ :anError | anError return: (GtLCheck impossible: 'its check failed: ' , anError messageText) ].
	aCheck isSatisfied
		ifTrue: [ aState := #skipped.
			aMessage := aCheck reason ].
	aCheck isImpossible
		ifTrue: [ aState := #impossible.
			aMessage := aCheck reason.
			problems add: 'the undo ' , anAction label , ' was not run: ' , aCheck reason ].
	aCheck isNeeded
		ifTrue: [ (self
				record: #compensationStarted
				step: aRecordedEvent step
				data: (OrderedDictionary new
						at: 'of' put: aRecordedEvent sequence;
						at: 'label' put: anAction label;
						yourself)
				keepUnwritten: false) value
				ifNotNil: [ :aFailure | 
					self isInert ifTrue: [ ^ self ].
					aState := #failed.
					aMessage := 'its start could not be journaled: ' , aFailure.
					problems add: 'the undo ' , anAction label , ' was not run: ' , aMessage ]
				ifNil: [ self isInert ifTrue: [ ^ self ].
					aStep record start.
					[ aStep record during: [ anAction performIn: aStep ].
					aState := #done.
					aMessage := aStep message ]
						on: Error
						do: [ :anError | 
							aState := #failed.
							aMessage := anError messageText.
							problems add: 'the undo ' , anAction label , ' failed: ' , anError messageText.
							anError return: nil ].
					aStep record end ] ].
	self
		append: #compensated
		step: aRecordedEvent step
		data: (OrderedDictionary new
				at: 'of' put: aRecordedEvent sequence;
				at: 'label' put: anAction label;
				at: 'state' put: aState;
				at: 'message' put: aMessage;
				yourself)
]

{ #category : 'ending' }
GtLOperation >> runEndActions [
	endActions
		do: [ :each | 
			[ each value: self ]
				on: Error
				do: [ :anError | 
					problems add: 'an end action failed: ' , anError messageText.
					anError return: nil ] ]
]

{ #category : 'running' }
GtLOperation >> runOwnPendingCompensations [
	"The undo of compensate, last first, until I am inert. A method of its own, so that its return is not inside compensate's ensure: block."

	self ownPendingCompensations
		reverseDo: [ :each | 
			self isInert ifTrue: [ ^ self ].
			self runCompensation: each value of: each key ]
]

{ #category : 'running' }
GtLOperation >> runStep: aPlanStep [
	"Answers whether the plan goes on. The lease is asked before the check and before the perform. Write-ahead: a step performs only once its undo line and its stepStarted line are in the journal; otherwise it fails before its perform."

	| anIndex aStep aCheck aCompensation aFailure isOk |
	anIndex := aPlanStep index.
	self signalIfInertBefore: aPlanStep.
	aStep := self stepFor: aPlanStep.
	aCheck := self checkOf: aPlanStep in: aStep.
	self
		append: #stepChecked
		step: anIndex
		data: aCheck asRecord.
	aCheck isSatisfied
		ifTrue: [ aCheck outputs
				keysAndValuesDo: [ :aKey :aValue | 
					self
						noteOutput: aKey
						value: aValue
						step: anIndex
						secret: false ].
			self
				append: #stepEnded
				step: anIndex
				data: ((self
						endData: #skipped
						message: aCheck reason
						step: nil)
						at: 'outputs' put: aCheck outputs;
						yourself).
			aPlanStep isCommitPoint ifTrue: [ self commitAt: anIndex ].
			^ true ].
	aCheck isImpossible
		ifTrue: [ ^ self
				step: aPlanStep
				failed: aCheck reason
				with: nil ].
	aCompensation := plan recordsUndo
			ifFalse: [ nil ]
			ifTrue: [ [ aPlanStep action compensationIn: aStep readOnly ]
					on: Error
					do: [ :anError | 
						(self isCancel: anError) ifTrue: [ anError pass ].
						^ self
							step: aPlanStep
							failed: 'its undo could not be decided: ' , anError messageText
							with: nil ] ].
	aCompensation
		ifNotNil: [ (self
				recordCompensation: aCompensation
				step: anIndex
				refined: false)
				ifNotNil: [ :aReason | 
					self signalIfInertBefore: aPlanStep.
					^ self
						step: aPlanStep
						failed: 'its undo could not be journaled: ' , aReason
						with: nil ] ].
	(self
		record: #stepStarted
		step: anIndex
		data: Dictionary new
		keepUnwritten: false) value
		ifNotNil: [ :aReason | 
			self signalIfInertBefore: aPlanStep.
			^ self
				step: aPlanStep
				failed: 'its start could not be journaled: ' , aReason
				with: nil ].
	self signalIfInertBefore: aPlanStep.
	aStep record start.
	isOk := [ aStep record during: [ aPlanStep action performIn: aStep ].
		true ]
			on: Error
			do: [ :anError | 
				aStep record end.
				(self isCancel: anError)
					ifTrue: [ self
							append: #stepEnded
							step: anIndex
							data: (self
									endData: #cancelled
									message: anError messageText
									step: aStep).
						anError pass ].
				aFailure := anError messageText.
				self noteFailure: anError.
				anError return: false ].
	isOk
		ifFalse: [ ^ self
				step: aPlanStep
				failed: aFailure
				with: aStep ].
	aStep record end.
	(cancelRequested and: [ aPlanStep isCommitPoint not ])
		ifTrue: [ self
				append: #stepEnded
				step: anIndex
				data: (self
						endData: #cancelled
						message: 'cancelled while it ran: its undo runs'
						step: aStep).
			GtLOperationCancelled signal: 'cancelled while ' , aPlanStep label , ' ran' ].
	self
		append: #stepEnded
		step: anIndex
		data: (self
				endData: #done
				message: aStep message
				step: aStep).
	aPlanStep isCommitPoint ifTrue: [ self commitAt: anIndex ].
	^ true
]

{ #category : 'running' }
GtLOperation >> runSteps [
	[ [ plan steps
		do: [ :each | 
			cancelRequested
				ifTrue: [ GtLOperationCancelled signal: 'cancelled before ' , each label ].
			(self runStep: each)
				ifFalse: [ self compensate.
					^ self endWith: #failed reason: failureMessage ] ].
	cancelRequested ifTrue: [ GtLOperationCancelled signal: 'cancelled before it ended' ].
	(plan runsEveryStep and: [ self failedStepLabels notEmpty ])
		ifTrue: [ ^ self endWith: #failed reason: ('; ' join: self failedStepLabels) , ' failed: the rest ran' ].
	self endWith: #done reason: nil ]
		on: GtLOperationCancelled
		do: [ :aCancel | 
			self compensate.
			self endWith: #cancelled reason: aCancel messageText ] ]
		on: Error
		do: [ :anError | 
			self noteFailure: anError.
			self compensate.
			self endWith: #failed reason: (self failureReasonOfError: anError) ]
]

{ #category : 'accessing' }
GtLOperation >> secretOutputs [
	^ secretOutputs
]

{ #category : 'initialization' }
GtLOperation >> setCollections [
	eventMutex := Mutex new.
	cancelRequested := false.
	compensating := false.
	ownedProcesses := OrderedCollection new.
	childOperations := OrderedCollection new.
	endActions := OrderedCollection new.
	outputs := Dictionary new.
	secretOutputs := Dictionary new.
	compensationActions := Dictionary new.
	journalProblems := OrderedCollection new.
	problems := OrderedCollection new.
	endObservers := OrderedCollection new.
	endTold := false.
	endMutex := Mutex new
]

{ #category : 'initialization' }
GtLOperation >> setPlan: aPlan target: aTarget environment: anEnvironment [
	id := aPlan id.
	plan := aPlan.
	target := aTarget.
	environment := anEnvironment.
	events := OrderedCollection new.
	readBack := false.
	self setCollections
]

{ #category : 'initialization' }
GtLOperation >> setReadBack: theEvents id: anId [
	| aFirst |
	id := anId.
	events := theEvents asOrderedCollection.
	readBack := true.
	self setCollections.
	aFirst := events detect: [ :each | each name = #started or: [ each name = #refused ] ] ifNone: [ nil ].
	aFirst
		ifNotNil: [ plan := [ GtLPlan fromRecord: (aFirst data at: 'plan') ]
					on: Error
					do: [ :anError | 
						readProblem := 'the plan of ' , anId , ' cannot be read: ' , anError messageText.
						anError return: nil ].
			requester := aFirst data at: 'requester' ifAbsent: [ nil ].
			causeId := aFirst data at: 'cause' ifAbsent: [ nil ].
			parentId := aFirst data at: 'parent' ifAbsent: [ nil ] ]
]

{ #category : 'running' }
GtLOperation >> signalIfInertBefore: aPlanStep [
	"Once this image lost the lease, a step neither starts nor journals: the operation stops as cancelled before aPlanStep."

	self isInert
		ifTrue: [ GtLOperationCancelled
				signal: 'this image lost the lease before ' , aPlanStep label ]
]

{ #category : 'private' }
GtLOperation >> stackOf: anError [
	"The first frames of a step's failure, one readable line each (class, selector, line), as the step's end line keeps them."

	| theLines aContext |
	theLines := OrderedCollection new.
	aContext := anError signalerContext.
	[ aContext notNil and: [ theLines size < 20 ] ]
		whileTrue: [ theLines add: (self frameTextOf: aContext).
			aContext := aContext sender ].
	^ theLines asArray
]

{ #category : 'accessing' }
GtLOperation >> startedAt [
	"When my started line was written; nil before I started."

	^ (events detect: [ :each | each name = #started ] ifNone: [ nil ]) ifNotNil: [ :anEvent | anEvent time ]
]

{ #category : 'accessing' }
GtLOperation >> state [
	| anEnd |
	anEnd := events reverse detect: [ :each | each isEnd ] ifNone: [ nil ].
	anEnd
		ifNotNil: [ ^ anEnd name = #refused
				ifTrue: [ #refused ]
				ifFalse: [ (anEnd data at: 'state') asSymbol ] ].
	inertEnded == true ifTrue: [ ^ #abandoned ].
	readBack
		ifTrue: [ self journal ifNil: [ ^ #interrupted ].
			^ self journal stateOfUnended: id image: self imageRecord ].
	(events anySatisfy: [ :each | each name = #started ]) ifTrue: [ ^ #running ].
	^ #pending
]

{ #category : 'accessing' }
GtLOperation >> stateOfStep: aPlanStep [
	"The state of aPlanStep as my events tell it (GtLStepRun>>#eventState); a client names its own states by overriding me."

	^ (GtLStepRun operation: self planStep: aPlanStep) eventState
]

{ #category : 'accessing' }
GtLOperation >> states [
	^ (self stepRuns collect: [ :each | each eventState ]) asArray
]

{ #category : 'running' }
GtLOperation >> step: aPlanStep failed: aMessage with: aStepOrNil [
	| aData |
	aData := self
			endData: #failed
			message: aMessage
			step: aStepOrNil.
	failureStack ifNotNil: [ aData at: 'stack' put: failureStack ].
	failureStack := nil.
	aStepOrNil ifNotNil: [ :aStep | aStep endMessage: aMessage ].
	self
		append: #stepEnded
		step: aPlanStep index
		data: aData.
	aPlanStep isBestEffort ifTrue: [ ^ true ].
	failureMessage := self failureReasonOf: aPlanStep message: aMessage.
	^ false
]

{ #category : 'running' }
GtLOperation >> stepFor: aPlanStep [
	"What the action of aPlanStep gets while it runs: kept while I am in this image, so my step runs show its trace and progress live (GtLStepRun>>#step)."

	liveSteps ifNil: [ liveSteps := Dictionary new ].
	^ liveSteps
		at: aPlanStep index
		put: (GtLOperationStep operation: self planStep: aPlanStep)
]

{ #category : 'accessing' }
GtLOperation >> stepRuns [
	plan ifNil: [ ^ #() ].
	^ plan steps collect: [ :each | GtLStepRun operation: self planStep: each ]
]

{ #category : 'running' }
GtLOperation >> stopAfterRestartBecause: aReason [
	"At an image start: I am an operation of the previous VM session. I am inert, as one that lost the lease, but the processes I and my child operations own are left as they are: an interrupted operation waits for the user, and nothing is undone on its own."

	self keepOwnedProcesses.
	self loseLeaseBecause: aReason
]

{ #category : 'accessing' }
GtLOperation >> summary [
	"My state while I run; once I ended (or was read back interrupted), the one line of my outcome."

	^ (self isEnded or: [ self isInterrupted ])
		ifTrue: [ self outcome summaryOf: self label ]
		ifFalse: [ self state asString ]
]

{ #category : 'accessing' }
GtLOperation >> target [
	^ target
]

{ #category : 'ending' }
GtLOperation >> tell: aBlock [
	[ aBlock value: self ]
		on: Error
		do: [ :anError | 
			problems add: 'a whenEnded: block failed: ' , anError messageText.
			anError return: nil ]
]

{ #category : 'private' }
GtLOperation >> tellAppended: anEvent [
	"Outside my event mutex: observers and subscribers never run under a lock of mine (one lock order: the runner's mutex, then a journal's)."

	environment ifNotNil: [ environment notify: self appended: anEvent ].
	self announceChange
]

{ #category : 'ending' }
GtLOperation >> tellEndObservers [
	"Once, after my end and after my target looked at the world again."

	| theBlocks |
	theBlocks := endMutex
			critical: [ endTold
					ifTrue: [ #() ]
					ifFalse: [ endTold := true.
						endObservers asArray ] ].
	theBlocks do: [ :each | self tell: each ]
]

{ #category : 'running' }
GtLOperation >> termOwnedProcesses [
	"Fire and forget: TERM now, the undo (or the abandon's pending undo) waits for the whole tree and KILLs what is left. The tree is noted first, since a child that outlives its root is no longer found below it. Not for an operation of an earlier VM session (stopAfterRestartBecause:)."

	keepsOwnedProcesses == true ifTrue: [ ^ self ].
	ownedProcesses copy
		do: [ :each | 
			[ environment noteProcessTree: (environment host processTreeOf: each) of: each.
			environment host signal: 'TERM' treeOf: each ]
				on: Error
				do: [ :anError | 
					problems add: 'could not signal ' , each printString , ': ' , anError messageText.
					anError return: nil ] ]
]

{ #category : 'terminating' }
GtLOperation >> terminate [
	"The Terminate of a view or a caller: my process ends at once, my end runs in its unwind (abandoned, my undo pending). Answers whether it terminated my process: false when it ended or is terminating already (terminateProcess:)."

	^ self class terminateProcess: process
]

{ #category : 'undo' }
GtLOperation >> undoKeyOf: aRecordedEvent [
	^ aRecordedEvent operationId , '#' , aRecordedEvent sequence printString
]

{ #category : 'undo' }
GtLOperation >> undoMayHaveRun: aPending [
	"aPending (recorded event -> action) is not repeatable and its undo started without an end: its compensationStarted line with no compensated line, or a step of an Undo of me that runs it started and did not end."

	| aRecorded aKey anOwner |
	aPending value isRepeatable ifTrue: [ ^ false ].
	aRecorded := aPending key.
	aKey := self undoKeyOf: aRecorded.
	anOwner := aRecorded operationId = id
			ifTrue: [ self ]
			ifFalse: [ self repairs detect: [ :each | each id = aRecorded operationId ] ifNone: [ nil ] ].
	(anOwner notNil
		and: [ (anOwner events anySatisfy: [ :each | each name = #compensationStarted and: [ (each data at: 'of' ifAbsent: [ nil ]) = aRecorded sequence ] ])
				and: [ (anOwner events anySatisfy: [ :each | each name = #compensated and: [ (each data at: 'of' ifAbsent: [ nil ]) = aRecorded sequence ] ]) not ] ])
		ifTrue: [ ^ true ].
	^ self repairs
		anySatisfy: [ :aRepair | aRepair stepRuns anySatisfy: [ :aRun | aRun planStep undoes = aKey and: [ #(#running #interrupted) includes: aRun eventState ] ] ]
]

{ #category : 'repairs' }
GtLOperation >> undoPlanOn: aTarget [
	^ (aTarget environment plannerAt: 'undo') planFor: (Dictionary new at: 'undoOf' put: id; yourself) on: aTarget
]

{ #category : 'ending' }
GtLOperation >> waitForChildOperations [
	"A parent ends after its children: they were cancelled with it, their undo may wait."

	| aDeadline |
	aDeadline := Time millisecondClockValue + 10000.
	[ (childOperations allSatisfy: [ :each | each isEnded ]) or: [ Time millisecondClockValue > aDeadline ] ]
		whileFalse: [ (Delay forMilliseconds: 2) wait ].
	(childOperations reject: [ :each | each isEnded ])
		ifNotEmpty: [ :theRunning | problems add: 'ended before its children: ' , (', ' join: (theRunning collect: [ :each | each id ])) ]
]

{ #category : 'ending' }
GtLOperation >> waitWithin: aDuration [
	"Blocks the calling process until whenEnded: would run, and answers my outcome. Signals GtLWaitTimedOut when that did not happen within aDuration, and GtLWaitFailed at once when it never can (reasonNotToWait)."

	| aSemaphore |
	self reasonNotToWait ifNotNil: [ :aReason | ^ GtLWaitFailed signal: aReason lastSeen: self ].
	aSemaphore := Semaphore new.
	self whenEnded: [ :anOperation | aSemaphore signal ].
	(aSemaphore waitTimeoutMilliseconds: aDuration asMilliSeconds)
		ifTrue: [ ^ GtLWaitTimedOut
				signal: self label , ' did not end within ' , (GtLWaitFailed textOf: aDuration) , '; it is ' , self summary
				lastSeen: self ].
	^ self outcome
]

{ #category : 'ending' }
GtLOperation >> whenEnded: aBlock [
	"aBlock gets me once, after my end and after my target looked at the world again (tellEndObservers), whichever process ends me; at once, in the caller's process, when that happened already or I was read back ended. A block that fails is one of my problems and never changes how I ended. Answers me."

	| isToldAlready |
	isToldAlready := endMutex
			critical: [ endTold
					or: [ (readBack and: [ self isEnded ])
							or: [ endObservers add: aBlock.
								false ] ] ].
	isToldAlready ifTrue: [ self tell: aBlock ]
]

{ #category : 'journal' }
GtLOperation >> writeStarted [
	"Asked by the runner in its mutex. A started line that cannot be written signals, and nothing of me is kept. Invariant: the begun mark and my started event are set by the journal right before the bytes, after its rotation, so a curtail after the mark always finds my started event and numbers my end 2. My observers and subscribers are told after the runner's mutex (announceStarted). A read-only plan's line carries no epoch."

	| aData anEvent |
	aData := OrderedDictionary new
			at: 'plan' put: plan asRecord;
			at: 'cause' put: causeId;
			at: 'parent' put: parentId;
			at: 'requester' put: self requesterRecord;
			at: 'image' put: environment imageRecord;
			at: 'priority' put: environment priority;
			yourself.
	self isReadOnly ifFalse: [ aData at: 'epoch' put: target nextEpoch ].
	anEvent := self
			newEvent: #started
			step: nil
			data: aData.
	self journal
		append: anEvent asDictionary
		beforeWrite: [ startedLine := #begun.
			events add: anEvent ].
	startedLine := #written
]
