"
I am one run of one plan: I run its steps, keep the undo of each, journal every event, and end once.

The runner makes and admits me for a submitted plan ({{gtMethod:GtLOperationRunner>>#submit:}}, rules in {{gtClass:GtLOperationAdmission}}); until its scheduler runs me I am pending, and a refused one of me names the rule that refused it ({{gtMethod:GtLOperation>>#refusingRuleName}}). My events ({{gtClass:GtLOperationEvent}}), appended to my target's journal as they happen, are my truth: my state, step runs ({{gtMethod:GtLOperation>>#stepRuns}}), pending undo ({{gtClass:GtLPendingUndo}}) and outcome ({{gtMethod:GtLOperation>>#outcome}}) are read from them, so one of me read back after a restart shows the same.

Each step ({{gtMethod:GtLOperation>>#runStep:}}) runs its action's check, journals its undo, then makes the change; a step whose undo or start line cannot be journaled does not run. On a failure or a cancel ({{gtMethod:GtLOperation>>#cancel}}) my pending undo runs, newest first, back to the last commit point ({{gtMethod:GtLPlanStep>>#beCommitPoint}}). My end runs in an ensure, so a terminated process still ends me, abandoned.

My end rules:
- my end is one GT promise ({{gtMethod:GtLOperation>>#endPromise}}), settled once with my outcome after my end line, my end actions ({{gtMethod:GtLOperation>>#runEndActions}}), the runner's release and my target's end hook; a refusal settles it too;
- {{gtMethod:GtLOperation>>#whenEnded:}} blocks run in the order given, in the process that settles my end, or at once when it is settled; a block that fails is one of my problems, never my failure;
- {{gtMethod:GtLOperation>>#waitWithin:}} answers my outcome; it signals {{gtClass:GtLWaitTimedOut}}, or {{gtClass:GtLWaitFailed}} at once when the wait can never end or the process must not block;
- an error that escapes my run ends me once, failed with its text ({{gtMethod:GtLOperation>>#endFailedBy:}}).

When I did not end done I offer three repairs, each a plan of its own: {{gtMethod:GtLOperation>>#planUndoOn:}}, {{gtMethod:GtLOperation>>#planAgainOn:}} and {{gtMethod:GtLOperation>>#planAcceptAsIsOn:}}; once one repaired me, the others are refused. The OS processes I own follow {{gtClass:GtLOwnedProcesses}}.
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
		'ownedProcesses',
		'childOperations',
		'endActions',
		'readBackJournal',
		'failureStack',
		'liveSteps',
		'journalProblems',
		'problems',
		'announcer',
		'process',
		'leaseLost',
		'startedLine',
		'readProblem',
		'inertEnded',
		'lastProgressAt',
		'endPromise',
		'pendingUndo'
	],
	#category : 'Gt4Llm-Operations-Running',
	#package : 'Gt4Llm-Operations',
	#tag : 'Running'
}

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
	"The one text of the rule that an operation which still owns a process that runs is repaired only by its Undo (GtLPendingUndo>>#liveProcessesOn:)."

	^ aLabel , ' still owns process ' , aPid printString , ': undo it first'
]

{ #category : 'running' }
GtLOperation >> abandonReason [
	"Why finish ends me abandoned: my process was terminated, or my submitter was before my started line was known to be whole."

	self isStartedLineInDoubt
		ifFalse: [ ^ self pendingUndo ownActions
				ifEmpty: [ 'the operation process was terminated' ]
				ifNotEmpty: [ 'the operation process was terminated: its undo is pending' ] ].
	^ 'its started line may not have been written: '
		, ((problems
				detect: [ :each | each beginsWith: 'its started line may be torn: ' ]
				ifNone: [ nil ])
				ifNil: [ 'the submitting process was terminated' ]
				ifNotNil: [ :aProblem | aProblem allButFirst: 'its started line may be torn: ' size ])
]

{ #category : 'children' }
GtLOperation >> addChildOperation: anOperation [
	"Asked by the runner inside its mutex, before the child is admitted: a cancel of mine reaches it, also one that came first."

	childOperations add: anOperation.
	cancelRequested ifTrue: [ anOperation cancel ]
]

{ #category : 'ending' }
GtLOperation >> addEndAction: aBlock [
	"aBlock gets me once I ended, however I ended, before my resources are released and my end is settled; a failing block is a problem of mine, never a failure."

	endActions add: aBlock
]

{ #category : 'views' }
GtLOperation >> admissionOutcomeOf: aRule from: thePhaseOutcomes [
	"The outcome of aRule from those of the phases it is asked in, first before the mutex, then in it."

	(aRule judges: self) ifFalse: [ ^ aRule notJudgedText ].
	(thePhaseOutcomes size = 1
		or: [ thePhaseOutcomes first = thePhaseOutcomes last ])
		ifTrue: [ ^ thePhaseOutcomes first ].
	thePhaseOutcomes first = 'passed'
		ifTrue: [ ^ 'passed before the mutex, then in the mutex ' , thePhaseOutcomes last ].
	^ thePhaseOutcomes first , ' (before the mutex)'
]

{ #category : 'views' }
GtLOperation >> admissionRefusal [
	"{rule name. phase. outcome text} of my refusal, or of the refusal my preview found while I am a plan shown; nil when there is none."

	self isRefused
		ifTrue: [ ^ {self refusingRuleName.
				self refusingPhase.
				(self refusingPhase = 'before submit'
					ifTrue: [ 'refused before submit: ' ]
					ifFalse: [ 'refused: ' ]) , (self reason ifNil: [ '' ])} ].
	(self isPending and: [ self hasBegunStartedLine not ]) ifFalse: [ ^ nil ].
	^ self previewAttempt
		ifNotNil: [ :anAttempt | 
			anAttempt isRefused
				ifTrue: [ {anAttempt refusingRule name.
						'unlocked'.
						'would refuse: ' , (anAttempt refusal ifNil: [ '' ])} ] ]
]

{ #category : 'views' }
GtLOperation >> admissionRows [
	"One row per rule ({rule. when the runner asks it. outcome}), in the order it is first asked; a refusal made before my submit is the first row and its rule is not listed again, and a plan shown answers what its preview found."

	| theOrder aRefusal anIndex theOutcomes theRows |
	theOrder := environment runner admission askedOrder.
	aRefusal := self admissionRefusal.
	anIndex := aRefusal
			ifNil: [ (self isPending and: [ self hasBegunStartedLine not ])
					ifTrue: [ 0 ]
					ifFalse: [ theOrder size + 1 ] ]
			ifNotNil: [ theOrder
					findFirst: [ :each | 
						each key name = aRefusal first
							and: [ each value asString = aRefusal second asString ] ] ].
	theOutcomes := theOrder
			withIndexCollect: [ :each :anIndexOfRule | 
				anIndexOfRule < anIndex
					ifTrue: [ 'passed' ]
					ifFalse: [ anIndexOfRule = anIndex ifTrue: [ aRefusal third ] ifFalse: [ 'not asked' ] ] ].
	theRows := OrderedCollection new.
	(aRefusal notNil and: [ anIndex = 0 ])
		ifTrue: [ theRows
				add: {aRefusal first ifNil: [ 'no rule' ].
						'before submit'.
						aRefusal third} ].
	(theOrder collect: [ :each | each key ]) asOrderedCollection removeDuplicates
		do: [ :aRule | 
			(theRows anySatisfy: [ :aRow | aRow first = aRule name ])
				ifFalse: [ theRows
						add: {aRule name.
								aRule askedText.
								self
									admissionOutcomeOf: aRule
									from: ((1 to: theOrder size)
											select: [ :anIndexOfRule | (theOrder at: anIndexOfRule) key == aRule ]
											thenCollect: [ :anIndexOfRule | theOutcomes at: anIndexOfRule ])} ] ].
	^ theRows asArray
]

{ #category : 'accessing' }
GtLOperation >> admissionRuleNamed: aName [
	"The rule of my runner's admission named aName (a class-side name of GtLOperationAdmission, or of a client), which a refusal outside the admission names."

	^ environment runner admission ruleNamed: aName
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
	"After the runner's mutex: the subscribers of my environment and of my announcer learn of my refusal."

	(events detect: [ :each | each name = #refused ] ifNone: [ nil ])
		ifNotNil: [ :anEvent | self tellAppended: anEvent ]
]

{ #category : 'journal' }
GtLOperation >> announceStarted [
	"After the runner's mutex: the subscribers of my environment and of my announcer learn of my started line, and a cancel that came first is journaled right after it."

	self tellAppended: events first.
	(cancelRequested
		and: [ (events anySatisfy: [ :each | each name = #cancelRequested ]) not ])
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
				at: 'terminated'
					put: (ownedProcesses processes collect: [ :each | each printString ]) asArray;
				yourself)
]

{ #category : 'running' }
GtLOperation >> cancel [
	(readBack or: [ self isEnded or: [ cancelRequested ] ]) ifTrue: [ ^ self ].
	cancelRequested := true.
	ownedProcesses termAll.
	childOperations copy do: [ :each | each cancel ].
	(events anySatisfy: [ :each | each name = #started ])
		ifTrue: [ self appendCancelRequested ]
]

{ #category : 'accessing' }
GtLOperation >> causeId [
	^ causeId
]

{ #category : 'private' }
GtLOperation >> checkOf: aPlanStep in: aContext [
	^ [ aPlanStep action checkIn: aContext readOnly ]
		on: Error
		do: [ :anError | 
			(self isCancel: anError) ifTrue: [ anError pass ].
			anError
				return: (GtLCheckResult impossible: 'its check failed: ' , anError messageText) ]
]

{ #category : 'children' }
GtLOperation >> childOperations [
	^ childOperations copy
]

{ #category : 'running' }
GtLOperation >> commitAt: anIndex [
	"Past a commit point the processes I own are handed over (GtLOwnedProcesses>>#handOverAll)."

	self
		append: #committed
		step: anIndex
		data: Dictionary new.
	ownedProcesses handOverAll
]

{ #category : 'running' }
GtLOperation >> disown: aProcess [
	"aProcess, which I owned, is no longer mine: it ended by itself (its long command wrote its exit code), or its step handed it over. The undo that would stop it is journaled as skipped (GtLPendingUndo>>#skipTheStopOf:)."

	ownedProcesses disown: aProcess.
	pendingUndo skipTheStopOf: aProcess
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
				at: 'progress' put: aStepOrNil progress text;
				at: 'trace' put: aStepOrNil stepTrace asDictionary ].
	^ aData
]

{ #category : 'running' }
GtLOperation >> endFailedBy: anError [
	"An error that escaped my run, in my process before run's ensure: finishes me (GtLForkingScheduler>>#schedule:): unless my end line is written, I end failed with it; after it, it is one of my problems. My environment notes it either way. Never signals."

	| aText |
	aText := self textOfError: anError.
	[ environment noteError: 'its process failed: ' , aText of: self.
	self hasEnded
		ifTrue: [ problems add: 'its process failed after its end: ' , aText ]
		ifFalse: [ self noteFailure: anError.
			self endWith: #failed reason: aText ] ]
		on: Error
		do: [ :aSecond | 
			problems
				add: 'its process failed: ' , aText , '; ending it failed: '
						, (self textOfError: aSecond).
			aSecond return: nil ]
]

{ #category : 'submitting' }
GtLOperation >> endFailedUnadmitted: aReason [
	"My steps could not be planned before my admission (prepareToSubmit): I end failed at once with aReason, in memory only, since nothing ran and nothing is journaled; my subscribers are told and my end is settled."

	| anEvent |
	anEvent := self
			newEvent: #ended
			step: nil
			data: (OrderedDictionary new
					at: 'state' put: #failed;
					at: 'reason' put: aReason;
					yourself).
	events add: anEvent.
	self tellAppended: anEvent.
	self settleEnd
]

{ #category : 'ending' }
GtLOperation >> endPromise [
	"The promise of my end, fulfilled once with my outcome (settleEnd), as the class comment's end rules say. One read back ended is settled when first asked."

	(readBack and: [ endPromise isPending and: [ self isEnded ] ])
		ifTrue: [ self settleEnd ].
	^ endPromise
]

{ #category : 'refusing' }
GtLOperation >> endRefusalJournaled: aBoolean [
	"The one end of every refused operation, after its refused event: the refused line is journaled when aBoolean, the subscribers are told and my end is settled; never inside the runner's mutex."

	aBoolean ifTrue: [ self journalRefusal ].
	self announceRefused.
	self settleEnd
]

{ #category : 'refusing' }
GtLOperation >> endRefused: aReason by: aRuleOrNil journaled: aBoolean [
	"A refusal made before my submit reached the admission, by the admission's rule it stands for (GtLOperation>>#admissionRuleNamed:), ended at once (endRefusalJournaled:)."

	self
		refuse: aReason
		by: aRuleOrNil
		asked: #beforeSubmit.
	self endRefusalJournaled: aBoolean
]

{ #category : 'running' }
GtLOperation >> endStep: aContext as: aState message: aMessage [
	self
		append: #stepEnded
		step: aContext index
		data: (self
				endData: aState
				message: aMessage
				step: aContext)
]

{ #category : 'running' }
GtLOperation >> endWith: aState reason: aReason [
	"My end line comes after the wait for my children; a wait that fails is one of my problems, not my end."

	self waitForChildOperationsNotingAFailure.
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
GtLOperation >> finish [
	"In the ensure: of run, also when my process was terminated. Terminated from another process, I write only the TERM and my end line here; the wait for my children, the end actions, the release and the settling run in a process of their own, and I hold my resources until they ran. A wait that fails is one of my problems, and my end still settles."

	self hasEnded ifTrue: [ ^ self finishEnded ].
	ownedProcesses termAll.
	childOperations copy do: [ :each | each cancel ].
	[ self journalEnd: #abandoned reason: self abandonReason ]
		ensure: [ (environment scheduler
				newProcessFor: [ [ [ self waitForChildOperationsNotingAFailure ] ensure: [ self finishEnded ] ]
						on: Error
						do: [ :anError | 
							anError
								return: (self noteProblem: 'its end failed: ' , (self textOfError: anError)) ] ]
				named: 'End of ' , id) resume ]
]

{ #category : 'running' }
GtLOperation >> finishEnded [
	"An operation that lost the lease is inert, so it runs no end action and no end hook and persists nothing; it releases its resources and tells, in memory only. Inertness is decided here too: an operation whose end line was written just before this image noted the loss is inert as well."

	self isInertAtEnd
		ifTrue: [ ^ [ environment runner release: self ] ensure: [ self settleEnd ] ].
	[ self runEndActions ]
		ensure: [ [ environment runner release: self ]
				ensure: [ [ target operationEnded: self thenDo: [ self settleEnd ] ]
						on: Error
						do: [ :anError | 
							self
								noteProblem: 'its end could not be told after a look: ' , anError messageText.
							anError return: self settleEnd ] ] ]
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
GtLOperation >> gtAdmissionFor: aView [
	<gtView>
	(environment isNil or: [ environment runner isNil ]) ifTrue: [ ^ aView empty ].
	^ aView columnedList
		title: 'Admission';
		priority: 42;
		question: 'Which rules did my submit pass, in the order they were asked, which one refused me, and which were not asked?';
		items: [ self admissionRows ];
		column: 'Rule'
			text: [ :each | each first ]
			width: 140;
		column: 'Asked'
			text: [ :each | each second ]
			width: 150;
		column: 'Outcome' text: [ :each | each third ]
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
		column: '#'
			text: [ :each | each sequence ]
			width: 40;
		column: 'Event'
			text: [ :each | each name ]
			width: 160;
		column: 'Step'
			text: [ :each | each step ifNil: [ '' ] ]
			width: 40;
		column: 'Data' text: [ :each | GtLViewText of: each data ];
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
		items: [ (events select: [ :each | each name = #stepEnded ])
				flatCollect: [ :anEvent | 
					(anEvent data at: 'outputs' ifAbsent: [ Dictionary new ]) associations
						collect: [ :each | 
							{anEvent step.
								each key.
								GtLViewText of: each value} ] ] ];
		column: 'Step'
			text: [ :each | each first ]
			width: 40;
		column: 'Output'
			text: [ :each | each second ]
			width: 160;
		column: 'Value' text: [ :each | each third ];
		updateWhen: GtLOperationChanged in: [ self announcer ]
]

{ #category : 'views' }
GtLOperation >> gtOwnedProcessesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Owned processes';
		question: 'Which OS processes does this operation still own: a cancel TERMs them, its undo and its end stop them?';
		priority: 41;
		items: [ ownedProcesses processes asArray ];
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
				'Target' -> (plan ifNil: [ '?' ] ifNotNil: [ plan targetId ]).
				'State' -> self state.
				'Outcome' -> self summary.
				'Cause' -> causeId.
				'Parent' -> parentId.
				'Requested by' -> requester.
				'Started' -> (events ifEmpty: [ nil ] ifNotEmpty: [ events first time ]).
				'Ended'
					-> ((events detect: [ :e | e isEnd ] ifNone: [ nil ]) ifNotNil: [ :e | e time ]).
				'Pending undo'
					-> (self pendingUndo actions collect: [ :each | each value label ]) asArray.
				'Journal'
					-> (self isJournalComplete
							ifTrue: [ 'complete' ]
							ifFalse: [ journalProblems ifEmpty: [ leaseLost ] ifNotEmpty: [ journalProblems asArray ] ]).
				'Problems' -> problems asArray.
				'Read back' -> readBack} ];
		column: 'Property'
			text: [ :each | each key ]
			width: 120;
		column: 'Value' text: [ :each | GtLViewText of: each value ];
		updateWhen: GtLOperationChanged in: [ self announcer ]
]

{ #category : 'views' }
GtLOperation >> gtUndoFor: aView [
	<gtView>
	^ pendingUndo gtActionsFor: aView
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

{ #category : 'private' }
GtLOperation >> isCancel: anError [
	^ anError isKindOf: GtLOperationCancelled
]

{ #category : 'testing' }
GtLOperation >> isCancelRequested [
	^ cancelRequested
]

{ #category : 'testing' }
GtLOperation >> isDone [
	^ self state = #done
]

{ #category : 'testing' }
GtLOperation >> isEndSettled [
	"Whether my end is settled (my end promise is fulfilled): the runner released what I held before, and my whenEnded: blocks ran."

	^ self endPromise isSettled
]

{ #category : 'testing' }
GtLOperation >> isEnded [
	"Done, failed, cancelled, refused or abandoned. One read back interrupted has not ended: it waits for a repair."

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
	"Read back without an end, from an image that no longer runs me (GtLOperationTarget>>#stateOfUnended:image:)."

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

{ #category : 'running' }
GtLOperation >> journalStartOf: aPlanStep in: aContext [
	"Its undo line, when my plan records undo, then its stepStarted line; answers why the step cannot start, or nil."

	| anUndo |
	anUndo := plan recordsUndo
			ifTrue: [ [ aPlanStep action undoActionIn: aContext readOnly ]
					on: Error
					do: [ :anError | 
						(self isCancel: anError) ifTrue: [ anError pass ].
						^ 'its undo could not be decided: ' , anError messageText ] ].
	anUndo
		ifNotNil: [ (pendingUndo
				record: anUndo
				step: aPlanStep index
				addedWhileRunning: false)
				ifNotNil: [ :aReason | 
					self signalIfInertBefore: aPlanStep.
					^ 'its undo could not be journaled: ' , aReason ] ].
	(self
		record: #stepStarted
		step: aPlanStep index
		data: Dictionary new
		keepUnwritten: false) value
		ifNotNil: [ :aReason | 
			self signalIfInertBefore: aPlanStep.
			^ 'its start could not be journaled: ' , aReason ].
	^ nil
]

{ #category : 'running' }
GtLOperation >> keepOwnedProcesses [
	"The processes I and my child operations own get no signal when I stop (an image start): marked on all of them before any of them stops."

	ownedProcesses keep.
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
GtLOperation >> loseLeaseBecause: aReason [
	"This image lost the lease: I stop without undo. My owned process trees get TERM, I write nothing more, and I end abandoned here only; the new holder reads me back interrupted with my undo pending, as the disk is."

	(readBack or: [ leaseLost notNil ]) ifTrue: [ ^ self ].
	self isEnded
		ifTrue: [  "Ended but not finished: no end action, end hook or outcome."self
				isEndSettled ifFalse: [ leaseLost := aReason ].
			^ self ].
	leaseLost := aReason.
	cancelRequested := true.
	ownedProcesses termAll.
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
		data: (GtLCanonicalJson canonical: aDictionary)
]

{ #category : 'running' }
GtLOperation >> noteFailure: anError [
	"A step's perform, or my run outside the steps, failed with anError: its first frames go into the step's end line."

	failureStack := self stackOf: anError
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

{ #category : 'ending' }
GtLOperation >> outcomeOr: aFailureBlock [
	"My outcome; when it cannot be computed, aFailureBlock gets why, and an outcome with that reason is answered."

	^ [ self outcome ]
		on: Error
		do: [ :anError | 
			| aText |
			aText := 'its outcome could not be computed: ' , anError description.
			aFailureBlock value: aText.
			anError
				return: (GtLOperationOutcome
						kind: ([ self state ]
								on: Error
								do: [ :aStateError | aStateError return: #failed ])
						reason: aText
						step: nil) ]
]

{ #category : 'outputs' }
GtLOperation >> outputOf: aReference [
	(self outputsOfStep: aReference stepIndex)
		at: aReference key
		ifPresent: [ :aValue | ^ aValue ].
	^ self
		error: 'step ' , aReference stepIndex printString , ' has no output ' , aReference key
]

{ #category : 'outputs' }
GtLOperation >> outputsOfStep: anIndex [
	"The outputs of my step anIndex, as its stepEnded line keeps them: a later step and an operation read back from its journal read the same."

	| theOutputs |
	theOutputs := Dictionary new.
	events
		do: [ :each | 
			(each name = #stepEnded and: [ each step = anIndex ])
				ifTrue: [ theOutputs addAll: (each data at: 'outputs' ifAbsent: [ Dictionary new ]) ] ].
	^ theOutputs
]

{ #category : 'running' }
GtLOperation >> own: aProcess from: aContext leaving: theLocations [
	"Owned until the commit point (GtLOwnedProcesses): a cancel TERMs it at once, and its undo, journaled now, stops it and deletes theLocations, the files the step said it leaves (GtLStepContext>>#own:leaving:)."

	ownedProcesses own: aProcess.
	aContext
		addUndo: (GtLStopProcessTreeAction process: aProcess leaving: theLocations asArray)
]

{ #category : 'accessing' }
GtLOperation >> ownedProcesses [
	"The OS processes I own (GtLOwnedProcesses)."

	^ ownedProcesses
]

{ #category : 'accessing' }
GtLOperation >> parentId [
	^ parentId
]

{ #category : 'undo' }
GtLOperation >> pendingUndo [
	"What is left to undo of me (GtLPendingUndo)."

	^ pendingUndo
]

{ #category : 'running' }
GtLOperation >> performStep: aPlanStep in: aContext [
	"Once its start is journaled: a failure fails the step, a cancel ends it cancelled, and a cancel asked while it ran undoes it unless it is a commit point."

	| aFailure |
	self signalIfInertBefore: aPlanStep.
	aContext stepTrace start.
	([ aContext stepTrace during: [ aPlanStep action performIn: aContext ].
	true ]
		on: Error
		do: [ :anError | 
			aContext stepTrace end.
			(self isCancel: anError)
				ifTrue: [ self
						endStep: aContext
						as: #cancelled
						message: anError messageText.
					anError pass ].
			aFailure := anError messageText.
			self noteFailure: anError.
			anError return: false ])
		ifFalse: [ ^ self
				step: aPlanStep
				failed: aFailure
				with: aContext ].
	aContext stepTrace end.
	(cancelRequested and: [ aPlanStep isCommitPoint not ])
		ifTrue: [ self
				endStep: aContext
				as: #cancelled
				message: 'cancelled while it ran: its undo runs'.
			GtLOperationCancelled signal: 'cancelled while ' , aPlanStep label , ' ran' ].
	self
		endStep: aContext
		as: #done
		message: aContext message.
	aPlanStep isCommitPoint ifTrue: [ self commitAt: aPlanStep index ].
	^ nil
]

{ #category : 'accessing' }
GtLOperation >> plan [
	^ plan
]

{ #category : 'repairs' }
GtLOperation >> planAcceptAsIsOn: aTarget [
	^ (aTarget environment plannerAt: 'acceptAsIs') planFor: (Dictionary new at: 'acceptOf' put: id; yourself) on: aTarget
]

{ #category : 'repairs' }
GtLOperation >> planAgainLabel [
	"The label of my Plan again, named after me as an Undo and an Accept as is are."

	^ 'Plan again ' , self label
]

{ #category : 'repairs' }
GtLOperation >> planAgainOn: aTarget [
	"A repair: my kind planned again from fresh facts, judged first by the repair rule, and refused while my pending undo still stops a process that runs (GtLOperationRunner>>#ownedProcessRefusalOf:on:) or when no planner of this image reads my kind."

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

{ #category : 'repairs' }
GtLOperation >> planUndoOn: aTarget [
	^ (aTarget environment plannerAt: 'undo') planFor: (Dictionary new at: 'undoOf' put: id; yourself) on: aTarget
]

{ #category : 'submitting' }
GtLOperation >> prepareToSubmit [
	"Before the admission asks its rules: answers why I cannot be submitted, or nil. With a reason, I end failed (endFailedUnadmitted:) unless an unlocked rule refuses me first (busy, the state of my work session), and either way nothing of me is journaled: my plan has no steps. A client's operation plans its steps here (GtLWorkSessionOperation>>#prepareToSubmit)."

	^ nil
]

{ #category : 'accessing' }
GtLOperation >> previewAttempt [
	"What the admission found when my plan was shown before its submit (GtLOperationAdmission>>#previewOf:), or nil: the core shows no plan."

	^ nil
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

	self isEndSettled ifTrue: [ ^ nil ].
	readBack
		ifTrue: [ self isEnded ifTrue: [ ^ nil ].
			^ self label
				, ' was read back from the journal and does not run in this image: it cannot be waited for here' ].
	^ environment waitRefusalOfTheActiveProcess
]

{ #category : 'accessing' }
GtLOperation >> reasonUnlessDone [
	"What a caller shows of my end: nil when I ended done, my summary when I failed, which names the step, else why I was refused or what I am still doing."

	self isDone ifTrue: [ ^ nil ].
	self state = #failed ifTrue: [ ^ self summary ].
	^ self reason ifNil: [ self summary ]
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
							data: aDictionary.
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

{ #category : 'refusing' }
GtLOperation >> refuse: aReason by: aRuleOrNil asked: aPhase [
	"My refused event, in memory: the rule that refused me, or none, and when it was asked (#unlocked, #locked or #beforeSubmit). endRefusalJournaled: ends me after it."

	| aData |
	aData := OrderedDictionary new
			at: 'reason' put: aReason;
			at: 'plan' put: plan asRecord;
			at: 'cause' put: causeId;
			at: 'parent' put: parentId;
			at: 'requester' put: self requesterRecord;
			yourself.
	aRuleOrNil ifNotNil: [ aData at: 'rule' put: aRuleOrNil name ].
	aData
		at: 'asked'
		put: (aPhase = #beforeSubmit ifTrue: [ 'before submit' ] ifFalse: [ aPhase asString ]).
	events
		add: (self
				newEvent: #refused
				step: nil
				data: aData)
]

{ #category : 'refusing' }
GtLOperation >> refuseIn: anAttempt [
	"The refusal anAttempt got from the admission's rule that refused it."

	^ self
		refuse: anAttempt refusal
		by: anAttempt refusingRule
		asked: anAttempt refusingPhase
]

{ #category : 'accessing' }
GtLOperation >> refusingPhase [
	"When the rule that refused me was asked, as my refused event keeps it: 'unlocked', 'locked', or 'before submit' for a refusal made before my submit reached the admission; nil when I was not refused."

	^ (events detect: [ :each | each name = #refused ] ifNone: [ nil ])
		ifNotNil: [ :anEvent | anEvent data at: 'asked' ifAbsent: [ nil ] ]
]

{ #category : 'accessing' }
GtLOperation >> refusingRuleName [
	"The name of the admission's rule that refused me, as my refused event keeps it; nil when I was not refused by a rule."

	^ (events detect: [ :each | each name = #refused ] ifNone: [ nil ])
		ifNotNil: [ :anEvent | anEvent data at: 'rule' ifAbsent: [ nil ] ]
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

	^ (GtLCanonicalJson isJson: requester)
		ifTrue: [ requester ]
		ifFalse: [ requester printString ]
]

{ #category : 'refusing' }
GtLOperation >> resubmissionRefusedBy: aReason asked: aPhase [
	"A record of its own for a submit of me again, after I was admitted or judged: an operation of my plan, refused by the admission's rule already submitted, not ended yet (endRefusalJournaled:, never journaled)."

	^ (target newOperationFor: plan)
		requester: requester
			cause: causeId
			parent: parentId;
		refuse: aReason
			by: (self admissionRuleNamed: GtLOperationAdmission alreadySubmittedRuleName)
			asked: aPhase;
		yourself
]

{ #category : 'running' }
GtLOperation >> run [
	"An operation that its submitter ended before it ran (the submitter was terminated after its started line) does not run."

	self isEnded ifTrue: [ ^ self ].
	process := Processor activeProcess.
	[ self runSteps ] ensure: [ self finish ]
]

{ #category : 'ending' }
GtLOperation >> runEndActions [
	"Unless I ended done, the processes I still own are stopped first; then the end actions run. Each is guarded, so a failing one is a problem of mine and the others still run."

	self isDone
		ifFalse: [ self runGuarded: [ self stopOwnedProcesses ] as: 'the stop of its processes' ].
	endActions
		do: [ :each | self runGuarded: [ each value: self ] as: 'an end action' ]
]

{ #category : 'ending' }
GtLOperation >> runEndBlock: aBlock [
	"A whenEnded: block that fails is one of my problems, and my environment notes it (GtLOperationEnvironment>>#noteError:of:); it never changes how I ended nor reaches the process that settles my end."

	[ aBlock value: self ]
		on: Error
		do: [ :anError | 
			| aText |
			aText := 'a whenEnded: block failed: ' , anError description.
			problems add: aText.
			[ environment noteError: aText of: self ]
				on: Error
				do: [ :aNoteError | aNoteError return: nil ].
			anError return: nil ]
]

{ #category : 'ending' }
GtLOperation >> runGuarded: aBlock as: aName [
	aBlock
		on: Error
		do: [ :anError | 
			problems add: aName , ' failed: ' , (self textOfError: anError).
			anError return: nil ]
]

{ #category : 'running' }
GtLOperation >> runStep: aPlanStep [
	"Answers nil when the plan goes on, else the reason I fail with. The lease is asked before the check and before the perform. Write-ahead: a step performs only once its undo line and its stepStarted line are in the journal; otherwise it fails before its perform."

	| aStep aCheck |
	self signalIfInertBefore: aPlanStep.
	aStep := self stepFor: aPlanStep.
	aCheck := self checkOf: aPlanStep in: aStep.
	self
		append: #stepChecked
		step: aPlanStep index
		data: aCheck asRecord.
	aCheck isSatisfied ifTrue: [ ^ self skip: aPlanStep with: aCheck ].
	aCheck isImpossible
		ifTrue: [ ^ self
				step: aPlanStep
				failed: aCheck reason
				with: nil ].
	(self journalStartOf: aPlanStep in: aStep)
		ifNotNil: [ :aReason | 
			^ self
				step: aPlanStep
				failed: aReason
				with: nil ].
	^ self performStep: aPlanStep in: aStep
]

{ #category : 'running' }
GtLOperation >> runSteps [
	[ [ plan steps
		do: [ :each | 
			cancelRequested
				ifTrue: [ GtLOperationCancelled signal: 'cancelled before ' , each label ].
			(self runStep: each)
				ifNotNil: [ :aReason | 
					pendingUndo run.
					^ self endWith: #failed reason: aReason ] ].
	cancelRequested
		ifTrue: [ GtLOperationCancelled signal: 'cancelled before it ended' ].
	(plan runsEveryStep and: [ self failedStepLabels notEmpty ])
		ifTrue: [ ^ self
				endWith: #failed
				reason: ('; ' join: self failedStepLabels) , ' failed: the rest ran' ].
	self endWith: #done reason: nil ]
		on: GtLOperationCancelled
		do: [ :aCancel | 
			pendingUndo run.
			self endWith: #cancelled reason: aCancel messageText ] ]
		on: Error
		do: [ :anError | 
			self noteFailure: anError.
			pendingUndo run.
			self endWith: #failed reason: (self textOfError: anError) ]
]

{ #category : 'initialization' }
GtLOperation >> setCollections [
	eventMutex := Mutex new.
	cancelRequested := false.
	ownedProcesses := GtLOwnedProcesses operation: self.
	childOperations := OrderedCollection new.
	endActions := OrderedCollection new.
	journalProblems := OrderedCollection new.
	problems := OrderedCollection new.
	endPromise := AsyncManualPromise new.
	pendingUndo := GtLPendingUndo operation: self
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

{ #category : 'ending' }
GtLOperation >> settleEnd [
	"Once: my end promise is fulfilled with my outcome, as the class comment's end rules say; an outcome that cannot be computed fulfils it with one whose reason says why, so every wait for my end ends."

	| anOutcome |
	endPromise isSettled ifTrue: [ ^ self ].
	anOutcome := self outcomeOr: [ :aText | problems add: aText ].
	[ endPromise fulfillWithValue: anOutcome ]
		on: AssertionFailure
		do: [ :anError | 
			endPromise isSettled ifFalse: [ anError pass ].
			anError return: nil ]
]

{ #category : 'running' }
GtLOperation >> signalIfInertBefore: aPlanStep [
	"Once this image lost the lease, a step neither starts nor journals: the operation stops as cancelled before aPlanStep."

	self isInert
		ifTrue: [ GtLOperationCancelled
				signal: 'this image lost the lease before ' , aPlanStep label ]
]

{ #category : 'running' }
GtLOperation >> skip: aPlanStep with: aCheck [
	"A satisfied check: the step does not run and leaves the outputs its check found."

	self
		append: #stepEnded
		step: aPlanStep index
		data: ((self
				endData: #skipped
				message: aCheck reason
				step: nil)
				at: 'outputs' put: aCheck outputs;
				yourself).
	aPlanStep isCommitPoint ifTrue: [ self commitAt: aPlanStep index ].
	^ nil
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
	"pending until my process runs me: not submitted yet, or admitted and not yet scheduled (my started line is written, no process runs me); running; done, failed, cancelled, refused, abandoned (my process was terminated); read back from a journal also interrupted, runningElsewhere or livenessUnknown."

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
	(process notNil and: [ events anySatisfy: [ :each | each name = #started ] ])
		ifTrue: [ ^ #running ].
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
	"Its stepEnded line; answers nil when aPlanStep is best effort and the plan goes on, else aMessage, the reason I fail with: my outcome names the step."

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
	^ aPlanStep isBestEffort ifFalse: [ aMessage ]
]

{ #category : 'accessing' }
GtLOperation >> stepContextAt: anIndex [
	"The step that ran or runs the plan step at anIndex in this image, or nil (read back, or not started)."

	liveSteps ifNil: [ ^ nil ].
	^ liveSteps at: anIndex ifAbsent: [ nil ]
]

{ #category : 'running' }
GtLOperation >> stepFor: aPlanStep [
	"What the action of aPlanStep gets while it runs: kept while I am in this image, so my step runs show its trace and progress live (GtLStepRun>>#stepContext)."

	liveSteps ifNil: [ liveSteps := Dictionary new ].
	^ liveSteps
		at: aPlanStep index
		put: (GtLStepContext operation: self planStep: aPlanStep)
]

{ #category : 'accessing' }
GtLOperation >> stepRuns [
	plan ifNil: [ ^ #() ].
	^ plan steps collect: [ :each | GtLStepRun operation: self planStep: each ]
]

{ #category : 'running' }
GtLOperation >> stopAfterRestartBecause: aReason [
	"At an image start, as an operation of the previous VM session: I am inert, and the processes I and my children own are left as they are, for a repair to decide."

	self keepOwnedProcesses.
	self loseLeaseBecause: aReason
]

{ #category : 'ending' }
GtLOperation >> stopOwnedProcesses [
	"At my end when I did not end done: what I still own after my undo is stopped (GtLOwnedProcesses>>#stopRemaining)."

	ownedProcesses stopRemaining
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

{ #category : 'private' }
GtLOperation >> tellAppended: anEvent [
	"Outside my event mutex: subscribers never run under a lock of mine (one lock order: the runner's mutex, then a journal's)."

	environment ifNotNil: [ environment announceAppended: anEvent of: self ].
	self announceChange
]

{ #category : 'terminating' }
GtLOperation >> terminate [
	"My process ends at once and my end runs in its unwind (abandoned, my undo pending). Answers whether it was terminated (GtLProcessTerminator class>>#terminate:)."

	^ GtLProcessTerminator terminate: process
]

{ #category : 'private' }
GtLOperation >> textOfError: anError [
	"The text of anError for a reason or a problem: its messageText, or its description when that is empty or fails itself."

	^ [ anError messageText asString ifEmpty: [ anError description asString ] ]
		on: Error
		do: [ :aSecond | 
			aSecond
				return: ([ anError description asString ]
						on: Error
						do: [ :aThird | aThird return: anError class name asString ]) ]
]

{ #category : 'waiting' }
GtLOperation >> waitForChildOperations [
	"A parent ends after its children: they were cancelled with it, their undo may wait. At most ten seconds, through my environment's one timed wait for ends."

	childOperations isEmpty ifTrue: [ ^ self ].
	environment waitForTheEndsOf: childOperations copy within: 10 seconds.
	(childOperations reject: [ :each | each isEndSettled ])
		ifNotEmpty: [ :theRunning | 
			problems
				add: 'ended before its children: '
						, (', ' join: (theRunning collect: [ :each | each id ])) ]
]

{ #category : 'running' }
GtLOperation >> waitForChildOperationsNotingAFailure [
	"A wait for my children that fails is one of my problems, with one text whichever way I end."

	[ self waitForChildOperations ]
		on: Error
		do: [ :anError | 
			self
				noteProblem: 'its wait for its children failed: ' , (self textOfError: anError).
			anError return: nil ]
]

{ #category : 'waiting' }
GtLOperation >> waitWithin: aDuration [
	"Blocks the calling process until my end is settled, as the class comment's end rules say, and answers my outcome; signals GtLWaitTimedOut after aDuration, and GtLWaitFailed at once when the wait can never end or the process must not block (reasonNotToWait)."

	self reasonNotToWait
		ifNotNil: [ :aReason | ^ GtLWaitFailed signal: aReason lastSeen: self ].
	(self isEndSettled
		or: [ environment waitForTheEndsOf: {self} within: aDuration ])
		ifFalse: [ ^ GtLWaitTimedOut
				signal: self label , ' did not end within ' , (GtLWaitFailed textOf: aDuration)
						, '; it is ' , self summary
				lastSeen: self ].
	^ self outcomeOr: [ :aText | nil ]
]

{ #category : 'ending' }
GtLOperation >> whenEnded: aBlock [
	"aBlock gets me once my end is settled, as the class comment's end rules say: at once in the caller when that happened already. Answers me."

	self endPromise then: [ :anOutcome | self runEndBlock: aBlock ]
]

{ #category : 'journal' }
GtLOperation >> writeStarted [
	"Asked by the runner in its mutex. A started line that cannot be written signals, and nothing of me is kept. Invariant: the begun mark and my started event are set by the journal right before the bytes, after its rotation, so a curtail after the mark always finds my started event and numbers my end 2. The subscribers are told after the runner's mutex (announceStarted). A read-only plan's line carries no epoch."

	| aData anEvent |
	aData := OrderedDictionary new
			at: 'plan' put: plan asRecord;
			at: 'cause' put: causeId;
			at: 'parent' put: parentId;
			at: 'requester' put: self requesterRecord;
			at: 'image' put: environment imageRecord;
			at: 'priority' put: environment scheduler priority;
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
