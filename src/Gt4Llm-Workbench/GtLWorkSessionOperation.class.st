"
I am one run of an operation kind on a work session, such as one Stop image: its plan, its steps, its trace and how it ended.

Every change a person or a script asks of a work session is one of me, so the user sees what will be done before it runs and what was done after; only the settings of the agent's next run and what the monitor observes are written without one. I am an operation of the core ({{gtClass:GtLOperation}}): typed actions, each checked before it runs with its undo journaled first, and a state that follows my events, so a live operation and one read back from the journal show the same.

The rules a caller relies on:
- {{gtMethod:GtLWorkSession>>#newOperation:with:}} makes me; my kind's planner ({{gtClass:GtLWorkSessionPlanner}}) plans my steps once ({{gtMethod:GtLWorkSessionOperation>>#buildSteps}}), and a planner that fails ends me failed before the admission.
- I am submitted once, through the work session's submissions ({{gtClass:GtLWorkSessionSubmissions}}), to the runner, whose admission ({{gtClass:GtLOperationAdmission}}) admits or refuses me; my kind's states are one of its rules ({{gtMethod:GtLWorkSessionOperation>>#kindStateRefusalIn:}}).
- A plan shown first already says why it would be refused ({{gtMethod:GtLWorkSessionOperation>>#previewRefusal}}): every rule that needs no lock, except the confirmation, is asked when it is made and again when what those rules read changed. Run confirms it with its digest, and every rule judges it again.
- I own the processes my steps start ({{gtClass:GtLOwnedProcesses}}); one that survives me is a note of the work session until it is gone.
- {{gtMethod:GtLWorkSessionOperation>>#outcome}} says how I ended. When I did not end done I offer Undo, Plan again and Accept as is ({{gtMethod:GtLWorkSessionOperation>>#repair:}}), each an operation of its own.

My views say it in the workbench's terms: Plan (my kind's description, a summary and the numbered steps a person reads before running me, {{gtMethod:GtLWorkSessionOperation>>#gtPlanFor:}}), Plan details (the table of the steps with their markers), Basis (the facts my plan read), Steps, Outcome, Trace and Failure, then the core's. While I did not end done the Outcome comes before the Plan ({{gtMethod:GtLWorkSessionOperation>>#gtOutcomeFor:}}), and when I failed or was abandoned the Failure comes first ({{gtMethod:GtLWorkSessionOperation>>#gtFailureFor:}}).
"
Class {
	#name : 'GtLWorkSessionOperation',
	#superclass : 'GtLOperation',
	#instVars : [
		'kindKey',
		'workSession',
		'planner',
		'arguments',
		'failureContext',
		'facts',
		'buildProblem',
		'previewAttempt',
		'previewKey'
	],
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'gt-extensions' }
GtLWorkSessionOperation class >> addRepairItemsTo: aColumnedList [
	"The menu of an operation's row in a list of operations, on a row that did not end done: its repairs (GtLWorkSessionOperation>>#repairOrWhyNot:), each shown with its plan in the next pane, or why it has none. The repair is asked for by this menu (GtLOperationRequester)."

	| aRepairItem |
	aRepairItem := [ :aKey | 
		[ :anElement :anOperation | 
		anElement phlow
			spawnObject: (GtLOperationRequester
					value: self repairMenuRequester
					during: [ anOperation repairOrWhyNot: aKey ]) ] ].
	^ aColumnedList
		contextItemLabel: 'Undo…'
			action: (aRepairItem value: #undo)
			showIf: [ :anOperation | anOperation isDone not ];
		contextItemLabel: 'Plan again…'
			action: (aRepairItem value: #planAgain)
			showIf: [ :anOperation | anOperation isDone not ];
		contextItemLabel: 'Accept as is…'
			action: (aRepairItem value: #acceptAsIs)
			showIf: [ :anOperation | anOperation isDone not ]
]

{ #category : 'instance creation' }
GtLWorkSessionOperation class >> kindKey: aSymbol workSession: aWorkSession [
	^ self new setKindKey: aSymbol workSession: aWorkSession
]

{ #category : 'instance creation' }
GtLWorkSessionOperation class >> kindKey: aSymbol workSession: aWorkSession planner: aPlanner arguments: theArguments [
	"An operation of the kind aSymbol that aPlanner, a GtLWorkSessionPlanner, plans for theArguments once, from my facts (buildSteps)."

	^ (self kindKey: aSymbol workSession: aWorkSession)
		setPlanner: aPlanner arguments: theArguments;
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

{ #category : 'instance creation' }
GtLWorkSessionOperation class >> plan: aPlan workSession: aWorkSession [
	"An operation of aWorkSession that runs aPlan, planned outside of its kinds' planners (a repair: Undo, Plan again, Accept as is): my steps are its plan steps, and its submissions admits me as every operation of it."

	^ self new setPlan: aPlan workSession: aWorkSession
]

{ #category : 'gt-extensions' }
GtLWorkSessionOperation class >> repairActionRequester [
	"Who asked for a repair taken from the actions of an operation."

	^ 'operation actions'
]

{ #category : 'gt-extensions' }
GtLWorkSessionOperation class >> repairMenuRequester [
	"Who asked for a repair taken from the menu of an operation's row."

	^ 'operations menu'
]

{ #category : 'building' }
GtLWorkSessionOperation >> addPlanStepsAddedBy: aBlock [
	"The plan steps aBlock adds to my plan, as a planner adds them."

	| aCount |
	aCount := plan steps size.
	aBlock value.
	^ (plan steps allButFirst: aCount) asArray
]

{ #category : 'building' }
GtLWorkSessionOperation >> addStepsOf: aPlanner for: aRequest [
	"How the typed planner of my kind plans (GtLOperationKind>>#planner:): from my facts into my plan, as the runner's planners do (GtLPlanner>>#planFor:on:), and its steps join mine; my plan keeps its journaled request from now, so the digest of the plan shown is the digest of the plan submitted; the facts it read are my plan's basis, and it is my plan's planner, which the runner asks again at my admission. A read-only planner (its class's isReadOnly, the one declaration) makes my plan read-only. A target whose journals cannot be read back (GtLOperationTarget>>#ensureRestored) or the planner's refusal (refusalOf:from:) refuses my plan, so the preview says why; the kind's states stay my work session's gate."

	| theSteps |
	plan planner: aPlanner.
	plan request isEmpty ifTrue: [ plan request: self journaledRequest ].
	(self target ensureRestored
		ifNil: [ aPlanner refusalOf: aRequest from: self facts ])
		ifNotNil: [ :aRefusal | 
			plan refusal: aRefusal.
			plan basis: self facts basis.
			^ #() ].
	aPlanner class isReadOnly ifTrue: [ plan beReadOnly ].
	theSteps := self
			addPlanStepsAddedBy: [ aPlanner
					addStepsTo: plan
					for: aRequest
					from: self facts ].
	plan basis: self facts basis.
	^ theSteps
]

{ #category : 'announcing' }
GtLWorkSessionOperation >> announceChange [
	super announceChange.
	workSession ifNotNil: [ workSession announceAspect: #operation ]
]

{ #category : 'printing' }
GtLWorkSessionOperation >> basicSummary [
	self outcome ifNotNil: [ :anOutcome | ^ anOutcome summaryOf: self label ].
	self planRefusal
		ifNotNil: [ :aRefusal | ^ self label , ' refused: ' , aRefusal ].
	self previewRefusal
		ifNotNil: [ :aRefusal | ^ self label , ' would be refused: ' , aRefusal ].
	self isRunningElsewhere
		ifTrue: [ ^ self label
				, ' running in the workbench image that holds the lease (VM session '
				, (self writer ifNil: [ '?' ]) , ')' ].
	^ self label , ' ' , self state
		, (self currentStep ifNil: [ '' ] ifNotNil: [ :aStep | ': ' , aStep label ])
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> buildProblem [
	"Why my steps could not be planned before my submit, or nil."

	^ buildProblem
]

{ #category : 'planning' }
GtLWorkSessionOperation >> buildSteps [
	"My planner plans once: before my admission (prepareToSubmit), or for a plan shown before I am submitted. A plan shown is judged by what ran on its work session since (its epoch) and by the facts its steps were planned from (its basis), and the admission's unlocked rules are asked once for it now (judgePreview)."

	| aPlanner |
	planner ifNil: [ ^ self ].
	aPlanner := planner.
	planner := nil.
	self isPending ifTrue: [ plan epoch: self target epoch ].
	self addStepsOf: aPlanner for: arguments.
	self judgePreview
]

{ #category : 'building' }
GtLWorkSessionOperation >> buildStepsToSubmit [
	"As buildSteps, before the runner admits me (prepareToSubmit), once: a planner that fails leaves my plan without steps and its failure in buildProblem, with its stack for Debug."

	| aPlanner anEndActionCount |
	planner ifNil: [ ^ self ].
	aPlanner := planner.
	planner := nil.
	anEndActionCount := endActions size.
	[ self addStepsOf: aPlanner for: arguments ]
		on: Error
		do: [ :anError | 
			facts := nil.
			plan setSteps: OrderedCollection new.
			[ endActions size > anEndActionCount ] whileTrue: [ endActions removeLast ].
			self noteFailure: anError.
			buildProblem := self textOfError: anError.
			anError return: nil ]
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> canDebugFailure [
	^ failureContext notNil
]

{ #category : 'running' }
GtLWorkSessionOperation >> cancel [
	"Sends TERM to the trees of my owned processes at once, without waiting (GtLOwnedProcesses>>#termAll): the operation's own process stops them for good when it ends. A second cancel does nothing, so a subscriber that cancels on the change it announces never re-enters; an operation read back runs in no process of this image and is not cancelled here."

	(readBack or: [ self isEnded or: [ cancelRequested ] ]) ifTrue: [ ^ self ].
	super cancel.
	self announceChange
]

{ #category : 'gt-extensions' }
GtLWorkSessionOperation >> checkNowOf: aStep [
	"The check of aStep's typed action asked again now (GtLStepRun>>#checkNow), or nil for a step whose action has no check of its own: the Steps view's Check now."

	aStep planStep action hasCheck ifFalse: [ ^ nil ].
	^ (GtLStepRun operation: self planStep: aStep planStep) checkNow
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> currentStep [
	^ self stepRuns detect: [ :each | each isRunning ] ifNone: [ nil ]
]

{ #category : 'running' }
GtLWorkSessionOperation >> debugFailure [
	(OupsDebugRequest newForContext: failureContext)
		label: (self reason ifNil: [ self label , ' failed' ]);
		submit
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> endReason [
	self isRefused ifTrue: [ ^ self refusalReason ].
	self isInterrupted ifTrue: [ ^ self reason ifNil: [ self interruptedReason ] ].
	^ self reason
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> endStep [
	"The step an operation that failed, was interrupted, was abandoned or was cancelled ended at: the step an abandoned operation was cut at reads interrupted."

	| aState |
	aState := self state.
	aState = #abandoned ifTrue: [ aState := #interrupted ].
	(#(#failed #interrupted #cancelled) includes: aState) ifFalse: [ ^ nil ].
	^ self stepRuns detect: [ :each | each state = aState ] ifNone: [ nil ]

]

{ #category : 'running' }
GtLWorkSessionOperation >> endWith: aState reason: aReason [
	"A done operation whose commit point was skipped says why it did not act there, as a Stop of an image that was not running says that nothing was saved."

	| aReasonOrNil |
	aReasonOrNil := aReason.
	(aState = #done and: [ aReason isNil ])
		ifTrue: [ aReasonOrNil := self skippedCommitPointReason ].
	super endWith: aState reason: aReasonOrNil
]

{ #category : 'testing' }
GtLWorkSessionOperation >> endedWithoutDoingIt [
	"Failed, or abandoned (my process was terminated, or this image stopped me): to the user both ended without doing what was asked, with a reason to read."

	^ #(#failed #abandoned) includes: self state
]

{ #category : 'building' }
GtLWorkSessionOperation >> facts [
	"The facts of my target that my planner plans from, read once: those it read, with their values, become my plan's basis, so a plan shown before a value of another operation changed (the lifecycle hooks, a setup result, a port) is refused as stale with its name."

	^ facts ifNil: [ facts := self target facts ]
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> failedStep [
	^ self stepRuns detect: [ :each | each state = #failed ] ifNone: [ nil ]
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> failureContext [
	^ failureContext
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> failureRows [
	"Rows of the Failure view: what, its text, and the object a click opens (a frame opens its method)."

	| theRows |
	theRows := OrderedCollection new.
	self endedWithoutDoingIt ifFalse: [ ^ theRows ].
	self failedStep
		ifNotNil: [ :aStep | 
			theRows
				add: {'Failed step'.
						aStep label , ': ' , (aStep message ifNil: [ self reason ifNil: [ '' ] ]).
						aStep}.
			aStep intent
				ifNotNil: [ :anIntent | 
					theRows
						add: {'Its intent'.
								anIntent.
								aStep} ] ].
	theRows
		add: {'Reason'.
				self reason ifNil: [ '' ].
				self outcome}.
	self failureStack
		ifEmpty: [ theRows
				add: {'Stack'.
						'not kept: the failure was outside a step, or the step kept none'.
						self} ]
		ifNotEmpty: [ :theFrames | 
			theFrames
				withIndexDo: [ :aFrame :anIndex | 
					theRows
						add: {anIndex = 1 ifTrue: [ 'Stack' ] ifFalse: [ '' ].
								aFrame.
								(self methodOfFrame: aFrame) ifNil: [ aFrame ]} ] ].
	^ theRows
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> failureStack [
	"The first frames of my failure, as the failed step's end line kept them (also read back), else as the core noted them for a failure outside a step (live only)."

	^ (self failedStep ifNil: [ #() ] ifNotNil: [ :aStep | aStep stack ])
		ifEmpty: [ failureStack ifNil: [ #() ] ]
]

{ #category : 'running' }
GtLWorkSessionOperation >> finishEnded [
	super finishEnded.
	self announceChange
]

{ #category : 'failure' }
GtLWorkSessionOperation >> forgetFailureContext [
	"The context of a failure holds its whole stack and every object on it; it is kept only while the submissions keep the operation."

	failureContext := nil
]

{ #category : 'actions' }
GtLWorkSessionOperation >> gtAcceptAsIsActionFor: anAction [
	<gtAction>
	^ self
		repairAction: anAction
		label: 'Accept as is…'
		key: #acceptAsIs
		priority: 22
]

{ #category : 'views' }
GtLWorkSessionOperation >> gtBasisFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Basis';
		priority: 9;
		question: 'Which facts were my steps planned from, with which values? A change of one of them makes a plan shown before it stale.';
		items: [ plan basis associations asSortedCollection: [ :a :b | a key <= b key ] ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 140;
		column: 'Value' text: [ :each | GtLCanonicalJson lineOf: each value ]
]

{ #category : 'gt-extensions' }
GtLWorkSessionOperation >> gtCancelActionFor: anAction [
	<gtAction>
	(readBack or: [ self isEnded or: [ self isPlan ] ])
		ifTrue: [ ^ anAction noAction ].
	^ anAction button
		icon: BrGlamorousVectorIcons cancel;
		label: 'Cancel';
		action: [ self cancel ]
]

{ #category : 'views' }
GtLWorkSessionOperation >> gtFailureFor: aView [
	<gtView>
	| aList |
	aList := aView columnedList
			title: 'Failure';
			priority: (self endedWithoutDoingIt ifTrue: [ 5 ] ifFalse: [ 13 ]);
			question: 'Which step failed, why, and where in the code (its first frames)?';
			items: [ self endedWithoutDoingIt
					ifTrue: [ self failureRows ]
					ifFalse: [ {{'Failure'.
								'none: ' , self summary.
								self}} ] ];
			column: 'What'
				text: [ :each | each first ]
				width: 90;
			column: 'Detail' text: [ :each | each second ];
			send: [ :each | each third ];
			updateWhen: GtLWorkSessionChanged in: [ self workSessionAnnouncer ].
	self canDebugFailure
		ifTrue: [ aList
				actionButtonIcon: BrGlamorousVectorIcons debug
				tooltip: 'Debug the failure on a copy of its stack'
				action: [ :aButton | self debugFailure ] ].
	^ aList
]

{ #category : 'views' }
GtLWorkSessionOperation >> gtOutcomeFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Outcome';
		priority: ((self isDone not and: [ self outcome notNil or: [ self planRefusal notNil ] ])
				ifTrue: [ 7 ]
				ifFalse: [ 11 ]);
		question: 'How did this operation end, why, and at which step?';
		items: [ self outcomeRows ];
		column: 'What'
			text: [ :each | each key ]
			width: 80;
		column: 'Value' text: [ :each | each value ifNil: [ '' ] ];
		updateWhen: GtLWorkSessionChanged in: [ self workSessionAnnouncer ]
]

{ #category : 'actions' }
GtLWorkSessionOperation >> gtPlanAgainActionFor: anAction [
	<gtAction>
	^ self
		repairAction: anAction
		label: 'Plan again…'
		key: #planAgain
		priority: 21
]

{ #category : 'views' }
GtLWorkSessionOperation >> gtPlanDetailsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Plan details';
		priority: 8.5;
		question: 'What will this operation do, with what, which steps only check, after which step is it no longer undone by stopping it, and which steps does the host refuse?';
		items: [ self stepRuns ];
		column: '#'
			text: [ :each :anIndex | anIndex printString ]
			width: 40;
		column: 'Step'
			text: [ :each | each label ]
			width: 170;
		column: 'Marker'
			text: [ :each | 
				(self hostRefusalOf: each)
					ifNotNil: [ 'refused by the host' asRopedText
							foreground: BrGlamorousColors failureBackgroundColor darker ]
					ifNil: [ each isCommitPoint
							ifTrue: [ each markerText asRopedText bold ]
							ifFalse: [ each markerText ] ] ]
			width: 160;
		column: 'Intent'
			text: [ :each | (self hostRefusalOf: each) ifNil: [ each intent ifNil: [ '' ] ] ];
		column: 'Holds' text: [ :each | self heldTextOf: each ];
		updateWhen: GtLWorkSessionChanged in: [ self workSessionAnnouncer ]
]

{ #category : 'views' }
GtLWorkSessionOperation >> gtPlanFor: aView [
	<gtView>
	^ aView explicit
		title: 'Plan';
		priority: 8;
		question: 'What does this operation do, and what are its steps, in the words a person reads before running it?';
		stencil: [ BrVerticalPane new
				hMatchParent;
				vFitContent;
				padding: (BlInsets all: 10);
				cellSpacing: 8;
				addChildren: self newPlanDescriptionElements;
				addChild: (GtLPlanStepsElement new operation: self);
				asScrollableElement ]
]

{ #category : 'actions' }
GtLWorkSessionOperation >> gtRunPlanActionFor: anAction [
	"A Create plan runs through its GtLWorkSessionCreatePlan: the workbench must add the new session, which no work session's submissions do. A plan refused already has nothing to run: its Outcome view says why. Run confirms the plan shown: it submits me with its digest."

	<gtAction>
	(self isPlan and: [ kindKey ~= #create and: [ self previewRefusal isNil ] ])
		ifFalse: [ ^ anAction noAction ].
	^ anAction button
		icon: BrGlamorousVectorIcons play;
		label: 'Run';
		tooltip: 'Run this plan: submit the operation shown, as it is';
		id: #'run-plan';
		priority: 1;
		action: [ :aButton | 
			workSession submissions submit: self confirmed: plan digest.
			aButton phlow fireToolUpdateWish ]
]

{ #category : 'views' }
GtLWorkSessionOperation >> gtSummaryFor: aView [
	"The core's Summary (who asked, the target, the journal, the problems), after my Outcome, Plan, Steps, Trace and Failure, which say how I ended in the workbench's terms."

	<gtView>
	^ (super gtSummaryFor: aView) priority: 15
]

{ #category : 'views' }
GtLWorkSessionOperation >> gtTraceFor: aView [
	<gtView>
	^ aView columnedTree
		title: 'Trace';
		priority: 12;
		question: 'What did each step do, when, for how long, with which commands, files, waits, remote calls and decisions?';
		items: [ self stepRuns ];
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
		updateWhen: GtLWorkSessionChanged in: [ self workSessionAnnouncer ]
]

{ #category : 'actions' }
GtLWorkSessionOperation >> gtUndoActionFor: anAction [
	<gtAction>
	^ self
		repairAction: anAction
		label: 'Undo…'
		key: #undo
		priority: 20
]

{ #category : 'gt-extensions' }
GtLWorkSessionOperation >> heldTextOf: aStep [
	"What the plan holds for aStep: the parameters of its typed action, as the action shows each (GtLAction>>#heldTextAt:), such as the prompt a launch sends, so the plan confirmed shows what will be done with."

	| anAction |
	anAction := aStep planStep action.
	^ String
		streamContents: [ :aStream | 
			(anAction values keys asSortedCollection: [ :a :b | a asString <= b asString ])
				do: [ :aKey | 
					aStream
						nextPutAll: aKey asString;
						nextPutAll: ': ';
						nextPutAll: (anAction heldTextAt: aKey) ]
				separatedBy: [ aStream nextPutAll: '; ' ] ]
]

{ #category : 'gt-extensions' }
GtLWorkSessionOperation >> hostRefusalOf: aStep [
	"Why the host cannot run aStep's action, or nil (GtLAction>>#refusalOn:)."

	environment ifNil: [ ^ nil ].
	^ aStep planStep
		ifNotNil: [ :aPlanStep | aPlanStep action refusalOn: environment host ]
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> interruptedReason [
	"Why an operation read back has no end: the workbench image that ran it stopped, or lost the lease, before it ended."

	^ 'its journal has no end for it: the workbench image that ran it (VM session '
		, (self writer ifNil: [ '?' ]) , ') stopped or lost the lease before it ended'
]

{ #category : 'testing' }
GtLWorkSessionOperation >> isCancelled [
	^ self state = #cancelled
]

{ #category : 'testing' }
GtLWorkSessionOperation >> isFailed [
	^ self state = #failed
]

{ #category : 'testing' }
GtLWorkSessionOperation >> isPlan [
	"Planned to be shown and never submitted: Run submits me."

	^ self isPending and: [ planner isNil and: [ workSession submissions isNew: self ] ]
]

{ #category : 'repairs' }
GtLWorkSessionOperation >> isRepairable [
	"Whether a person may repair me: I ended without being done (failed, cancelled or abandoned) or was read back interrupted, I am no repair myself, and no repair of mine ended done. The runner's repair rule judges each repair again when it is planned and when it is submitted."

	^ workSession notNil
		and: [ (self isEnded or: [ self isInterrupted ])
				and: [ (#(#done #refused) includes: self state) not
						and: [ self isRepair not and: [ self repairedBy isNil ] ] ] ]
]

{ #category : 'testing' }
GtLWorkSessionOperation >> isRunningElsewhere [
	^ self state = #runningElsewhere
]

{ #category : 'journal' }
GtLWorkSessionOperation >> journaledRequest [
	"What my plan's request keeps for the journals: my work session's name; for Create and Delete, which journal in the workbench target's journal, also its title and how its last operation ended, since its own journal goes with its folder."

	| aRequest |
	aRequest := OrderedDictionary new.
	workSession ifNil: [ ^ aRequest ].
	aRequest at: 'workSession' put: workSession name.
	plan journalsInParent
		ifTrue: [ aRequest
				at: 'title' put: workSession title;
				at: 'lastOutcome' put: (workSession lastOutcome ifNil: [ 'none' ]) ].
	^ GtLCanonicalJson canonical: aRequest
]

{ #category : 'plan' }
GtLWorkSessionOperation >> judgePreview [
	"Asks the admission's unlocked rules but the confirmation (GtLOperationAdmission>>#previewOf:) for my plan shown, and keeps what they found with what they read (previewKey). Answers the refusal, or nil."

	self isPlan ifFalse: [ ^ nil ].
	previewKey := self previewKey.
	previewAttempt := environment runner admission previewOf: self.
	^ previewAttempt refusal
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

{ #category : 'admission' }
GtLWorkSessionOperation >> kindStateRefusalIn: aStatus [
	"My kind's state gate in aStatus, the admission's rule kind state. A changing operation on a work session that another operation holds was refused by the rule busy before; a read-only kind is judged on the state under the busy operation. A repair that runs no kind of the registry (Undo, Accept as is) has no state gate: the repair rule judges it. A kind allowed in no state (Create) makes its work session: it passes while that work session is being created, and is refused on one that exists."

	(self isRepair and: [ self kind isNil ]) ifTrue: [ ^ nil ].
	(workSession isBeingCreated
		and: [ self kind notNil and: [ self kind stateKeys isEmpty ] ])
		ifTrue: [ ^ nil ].
	^ aStatus isBusy
		ifTrue: [ aStatus withoutBusyOperation refusalReasonFor: kindKey ]
		ifFalse: [ aStatus refusalReasonFor: kindKey ]
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> label [
	"My kind's label for my arguments (GtLOperationKind>>#labelOfArguments:): where a start starts the agent, where a change of run mode changes it to; for a repair, my plan's label, which names what it repairs (Undo Stop image, Plan again Stop image, Accept as is Stop image); for a kind the registry does not know, such as one in the journal of another version, my plan's label too, as the live operation shows it."

	(self isRepair and: [ plan label notNil ]) ifTrue: [ ^ plan label ].
	self kind ifNotNil: [ :aKind | ^ aKind labelOfArguments: arguments ].
	^ plan
		ifNil: [ self class labelFor: kindKey ]
		ifNotNil: [ :aPlan | aPlan label ifNil: [ self class labelFor: kindKey ] ]
]

{ #category : 'testing' }
GtLWorkSessionOperation >> leavesNoRow [
	"A create that failed, was abandoned or was cancelled before it wrote anything leaves no row: a rescan would not find it either, and every action of such a row would fail."

	^ kindKey = #create
		and: [ (self endedWithoutDoingIt or: [ self isCancelled ]) and: [ workSession isPersisted not ] ]
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> lossTexts [
	"What my plan loses, one text per loss (GtLPlan>>#losses): what a person confirms."

	plan ifNil: [ ^ #() ].
	^ plan losses collect: [ :each | each text ]
]

{ #category : 'private' }
GtLWorkSessionOperation >> methodOfFrame: aText [
	"The method a frame line of failureStack names, so the Failure view opens it; nil when the line names no method of this image."

	^ [ | aRest aClassText aSelector aClass anIndex |
	aRest := (aText beginsWith: '[] in ')
			ifTrue: [ aText allButFirst: 6 ]
			ifFalse: [ aText ].
	anIndex := aRest indexOfSubCollection: '>>'.
	aClassText := aRest first: anIndex - 1.
	aSelector := aRest allButFirst: anIndex + 1.
	(aSelector indexOfSubCollection: ' line ') > 0
		ifTrue: [ aSelector := aSelector first: (aSelector indexOfSubCollection: ' line ') - 1 ].
	(aClassText includes: $()
		ifTrue: [ aClassText := aClassText
					copyFrom: (aClassText indexOf: $() + 1
					to: (aClassText indexOf: $)) - 1 ].
	aClass := (aClassText endsWith: ' class')
			ifTrue: [ (Smalltalk globals at: (aClassText allButLast: 6) asSymbol) class ]
			ifFalse: [ Smalltalk globals at: aClassText asSymbol ].
	aClass compiledMethodAt: aSelector asSymbol ifAbsent: [ nil ] ]
		on: Error
		do: [ :anError | nil ]
]

{ #category : 'views' }
GtLWorkSessionOperation >> newPlanDescriptionElements [
	"The kind's description and my plan's summary line in grey, as the preview of a menu item shows them, above the steps of my Plan view."

	^ {self kind ifNotNil: [ :aKind | aKind description asRopedText ].
		self planSummaryText asRopedText foreground: GtLTextStyles hintColor}
		select: [ :each | each notNil ]
		thenCollect: [ :each | 
			BrEditor new
				aptitude: BrGlamorousRegularEditorAptitude new;
				beReadOnlyWithoutSelection;
				hMatchParent;
				vFitContent;
				text: each ]
]

{ #category : 'running' }
GtLWorkSessionOperation >> noteFailure: anError [
	super noteFailure: anError.
	self recordFailure: anError
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> outcome [
	"How I ended, or why I have no end (read back interrupted); nil while I am pending or running, here or in the workbench image that holds the lease."

	(self isEnded or: [ self isInterrupted ]) ifFalse: [ ^ nil ].
	^ GtLOperationOutcome
		kind: self state
		reason: self endReason
		step: (self endStep ifNotNil: [ :aStep | aStep label ])
]

{ #category : 'gt-extensions' }
GtLWorkSessionOperation >> outcomeRows [
	"Rows of the Outcome view, with a row for each problem my end noted (a hook that failed or did not look again, an end action that failed). A plan pane builds its tabs once, before Run, so a pending or running operation answers a row that says so, and a plan that is refused already says only that, with its reason. An operation read back interrupted says why it has no end, and after which step it stopped when no step of it was cut."

	self previewRefusal
		ifNotNil: [ :aRefusal | self isPending ifTrue: [ ^ {'Refused' -> aRefusal} ] ].
	^ self outcome
		ifNil: [ {'Kind' -> ('not ended yet: ' , self summary)} ]
		ifNotNil: [ :anOutcome | 
			{'Kind' -> anOutcome kind.
				'Reason' -> anOutcome reason.
				'Step' -> (anOutcome step ifNil: [ self stoppedAfterText ])}
				, (problems collect: [ :each | 'Problem' -> each ]) asArray ]
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> planRefusal [
	"Why my plan is refused already, before it is submitted, or nil."

	^ plan ifNotNil: [ :aPlan | aPlan refusal ]
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> planSummaryText [
	"My plan in one line, as a preview says it: how many steps, after which step a stop no longer undoes what I did (my first commit point, numbered as the Plan view numbers it), and whether a person confirms the plan when running it."

	| aStepCount aCommitIndex |
	aStepCount := self steps size.
	aCommitIndex := self steps findFirst: [ :each | each isCommitPoint ].
	^ String
		streamContents: [ :aStream | 
			aStream
				print: aStepCount;
				nextPutAll: (aStepCount = 1 ifTrue: [ ' step' ] ifFalse: [ ' steps' ]).
			aCommitIndex > 0
				ifTrue: [ aStream
						nextPutAll: '; after step ';
						print: aCommitIndex;
						nextPutAll: ' it is not undone' ].
			(plan notNil and: [ plan needsConfirmation ])
				ifTrue: [ aStream nextPutAll: '; you confirm this plan when you run it' ] ]
]

{ #category : 'running' }
GtLWorkSessionOperation >> prepareToSubmit [
	"Before the admission (GtLOperationRunner>>#submitOperation:confirmed:): my plan names my work session, so the workbench target's journal tells whose Create or Delete it holds, and my planner plans my steps once, so my started line journals the whole plan. Answers why they could not be planned, or nil; then I end failed, or refused when an unlocked rule refuses me first, and never run nor journal."

	plan request isEmpty ifTrue: [ plan request: self journaledRequest ].
	self buildStepsToSubmit.
	^ buildProblem
]

{ #category : 'plan' }
GtLWorkSessionOperation >> previewAttempt [
	"What the admission found for my plan shown (judgePreview), judged again once what its unlocked rules read changed (previewKey), so my summary, my print and my views run no rule while an announcement of my work session changes nothing they read; nil when I am no plan shown."

	(previewAttempt notNil
		and: [ self isPlan and: [ previewKey ~= self previewKey ] ])
		ifTrue: [ self judgePreview ].
	^ previewAttempt
]

{ #category : 'preview' }
GtLWorkSessionOperation >> previewKey [
	"What the unlocked rules judge my plan shown from, without a read of a file or a process: my target's facts generation and epoch, the operation that holds it, my work session's descriptor, deletion and probe failure, and the lease state the workbench last noted (an admission or the lease monitor reads lease.lock) and whether it is being deactivated."

	| aTarget aLease |
	workSession ifNil: [ ^ nil ].
	aTarget := self target.
	aLease := workSession workbench lease.
	^ {aTarget factsGeneration.
		aTarget knownEpoch.
		environment runner holderOf: aTarget id.
		workSession descriptorFile stamp.
		workSession isBeingDeleted.
		workSession probeLedger failure.
		aLease state.
		aLease isBeingWithdrawn}
]

{ #category : 'plan' }
GtLWorkSessionOperation >> previewRefusal [
	"Why the plan shown of mine (isPlan) would be refused, before Run is pressed: my plan's refusal, or what the admission found (previewAttempt); nil once I was submitted."

	self planRefusal ifNotNil: [ :aRefusal | ^ aRefusal ].
	self isPlan ifFalse: [ ^ nil ].
	^ self previewAttempt ifNotNil: [ :anAttempt | anAttempt refusal ]
]

{ #category : 'printing' }
GtLWorkSessionOperation >> printOn: aStream [
	aStream nextPutAll: self summary
]

{ #category : 'restoring' }
GtLWorkSessionOperation >> readBackTarget: aTarget [
	"The work session's target that reads me back gives me its work session."

	super readBackTarget: aTarget.
	(readBack and: [ aTarget isKindOf: GtLWorkSessionOperationTarget ]) ifTrue: [ workSession := aTarget workSession ]
]

{ #category : 'private' }
GtLWorkSessionOperation >> reasonNotToWait [
	"The core's reasons (GtLOperation>>#reasonNotToWait), after the two of a work session: an operation that runs in the workbench image that holds the lease, and one never submitted."

	self isRunningElsewhere
		ifTrue: [ ^ self label
				, ' runs in the workbench image that holds the lease: it never ends in this image' ].
	(self isPending and: [ (workSession submissions history identityIncludes: self) not ])
		ifTrue: [ ^ self label , ' was never submitted: run its plan, or submit it, first' ].
	^ super reasonNotToWait
]

{ #category : 'running' }
GtLWorkSessionOperation >> recordFailure: anError [
	"A copy of the stack of anError, for Debug while the submissions keep me (forgetFailureContext); what the failure was is my events' (reason, failureStack)."

	failureContext := anError signalerContext ifNotNil: [ :aContext | aContext copyStack ]
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> refusalReason [
	self isRefused ifFalse: [ ^ nil ].
	^ self reason
]

{ #category : 'refusing' }
GtLWorkSessionOperation >> refuse: aReason by: aRuleOrNil asked: aPhase [
	"Also asked by the runner inside its mutex: the end is not settled here (endRefusalJournaled: settles it, after the mutex)."

	self isPending ifFalse: [ ^ self ].
	super
		refuse: aReason
		by: aRuleOrNil
		asked: aPhase
]

{ #category : 'repairs' }
GtLWorkSessionOperation >> repair: aKey [
	"My repair aKey (#undo, #planAgain or #acceptAsIs), as an operation of my work session that is not submitted yet: its Plan and Outcome views show what it would do or why it is refused, and Run submits it."

	aKey = #undo ifTrue: [ ^ workSession newUndoOf: self ].
	aKey = #planAgain ifTrue: [ ^ workSession newPlanAgainOf: self ].
	aKey = #acceptAsIs ifTrue: [ ^ workSession newAcceptAsIsOf: self ].
	^ self error: 'no repair ' , aKey printString
]

{ #category : 'actions' }
GtLWorkSessionOperation >> repairAction: anAction label: aString key: aKey priority: aNumber [
	"A repair of mine, shown with its plan in the next pane, where Run submits it (gtRunPlanActionFor:). The repair is asked for by my actions (GtLOperationRequester)."

	self isRepairable ifFalse: [ ^ anAction noAction ].
	^ anAction button
		label: aString;
		tooltip: 'Show the plan of this repair; Run submits it';
		id: ('repair-' , aKey) asSymbol;
		priority: aNumber;
		action: [ :aButton | 
			aButton phlow
				spawnObject: (GtLOperationRequester
						value: self class repairActionRequester
						during: [ self repair: aKey ]) ]
]

{ #category : 'repairs' }
GtLWorkSessionOperation >> repairOrWhyNot: aKey [
	"My repair aKey to show (repair:), or why I have none."

	self isRepairable
		ifFalse: [ ^ self label , ' has no repair: '
				, (self isRepair
						ifTrue: [ 'it is a repair' ]
						ifFalse: [ self repairedBy
								ifNil: [ 'it is ' , self state ]
								ifNotNil: [ :aRepair | 'it was repaired by ' , aRepair label ] ]) ].
	^ self repair: aKey
]

{ #category : 'repairs' }
GtLWorkSessionOperation >> repairText [
	"What a list of operations adds to my summary: 'repairs' and the operation I repair, when I am a repair; 'repaired by' and my repair that ended done, when there is one; nil otherwise."

	self isRepair
		ifTrue: [ ^ 'repairs '
				, (self repairedOperation
						ifNil: [ plan repairs ]
						ifNotNil: [ :anOperation | anOperation labelWithStart ]) ].
	^ self repairedBy
		ifNotNil: [ :aRepair | 'repaired by ' , aRepair labelWithStart ]
]

{ #category : 'repairs' }
GtLWorkSessionOperation >> repairedOperation [
	"The operation I repair, when I am a repair: from the runner's ledger, else from my work session's journals; nil when neither has it."

	| anId |
	anId := plan repairs ifNil: [ ^ nil ].
	(environment
		ifNotNil: [ :anEnvironment | anEnvironment runner operationAt: anId ])
		ifNotNil: [ :anOperation | ^ anOperation ].
	workSession ifNil: [ ^ nil ].
	^ workSession operationTarget operations
		detect: [ :each | each id = anId ]
		ifNone: [ nil ]
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> rowSummary [
	"My summary in the Operations views: with what I repair, or what repaired me (repairText)."

	^ self repairText
		ifNil: [ self summary ]
		ifNotNil: [ :aText | self summary , '; ' , aText ]
]

{ #category : 'running' }
GtLWorkSessionOperation >> runSteps [
	"My steps were planned before my admission (prepareToSubmit); an operation run without that runs none and fails."

	planner
		ifNotNil: [ ^ self
				endWith: #failed
				reason: 'its steps were not built: it runs only once prepared to submit (prepareToSubmit)' ].
	self announceChange.
	cancelRequested
		ifTrue: [ ^ self endWith: #cancelled reason: 'cancelled before it started' ].
	^ super runSteps
]

{ #category : 'initialization' }
GtLWorkSessionOperation >> setKindKey: aSymbol workSession: aWorkSession [
	"My id (my plan's) is the next id of the environment (GtLOperationIds>>#next), so it names the lease tenure the plan was made in, and the runner refuses it as stale after a restart or after another image held the lease. My kind gives my plan its label, journal and running limit (GtLOperationRegistry>>#describe:)."

	| aTarget |
	kindKey := aSymbol.
	workSession := aWorkSession.
	aTarget := aWorkSession operationTarget.
	self
		setPlan: (aWorkSession workbench registry
				describe: (GtLPlan new
						id: aTarget environment ids next;
						kindKey: aSymbol;
						label: (self class labelFor: aSymbol);
						targetId: aTarget id;
						journalsInParent: false;
						host: aTarget environment host;
						yourself))
		target: aTarget
		environment: aTarget environment
]

{ #category : 'initialization' }
GtLWorkSessionOperation >> setPlan: aPlan workSession: aWorkSession [
	| aTarget |
	kindKey := aPlan kindKey asSymbol.
	workSession := aWorkSession.
	aTarget := aWorkSession operationTarget.
	self
		setPlan: aPlan
		target: aTarget
		environment: aTarget environment
]

{ #category : 'initialization' }
GtLWorkSessionOperation >> setPlanner: aPlanner arguments: theArguments [
	planner := aPlanner.
	arguments := theArguments
]

{ #category : 'restoring' }
GtLWorkSessionOperation >> setReadBack: theEvents id: anId [
	"Read back from the core's lines of a journal: my steps, times and failure are my events' (stepRuns), as they are for a live operation. My work session is my target's (readBackTarget:)."

	super setReadBack: theEvents id: anId.
	plan ifNil: [ ^ self ].
	kindKey := plan kindKey ifNotNil: [ :aKey | aKey asSymbol ]
]

{ #category : 'running' }
GtLWorkSessionOperation >> skippedCommitPointReason [
	"Why my commit point did not act, when its check found it done already, as its action says it (GtLAction>>#skippedReasonFrom:); nil otherwise."

	^ self stepRuns
		detect: [ :each | each planStep isCommitPoint and: [ each state = #skipped ] ]
		ifFound: [ :aRun | aRun planStep action skippedReasonFrom: aRun message ]
		ifNone: [ nil ]
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> stateOfStep: aPlanStep [
	"The workbench's states of a step: a step being checked runs, and one that did not run is pending, or cancelled once I was."

	| aState |
	aState := super stateOfStep: aPlanStep.
	aState = #checking ifTrue: [ ^ #running ].
	aState = #notRun
		ifTrue: [ ^ self isCancelled ifTrue: [ #cancelled ] ifFalse: [ #pending ] ].
	^ aState
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> steps [
	"My steps as my events tell them (GtLStepRun), live or read back."

	^ self stepRuns
]

{ #category : 'processes' }
GtLWorkSessionOperation >> stopOwnedProcesses [
	"The core's stop of what I still own at my end (GtLOwnedProcesses>>#stopRemaining); then my work session forgets an image process that ended."

	ownedProcesses processes isEmpty ifTrue: [ ^ self ].
	super stopOwnedProcesses.
	workSession ownedProcessesStoppedBy: self
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> stoppedAfterText [
	"For an operation read back interrupted between two steps: after which step it stopped, or that it stopped before its first; nil for any other."

	| theRan |
	self isInterrupted ifFalse: [ ^ nil ].
	theRan := self steps
			reject: [ :each | #(#pending #notRun) includes: each state ].
	^ theRan
		ifEmpty: [ 'before its first step' ]
		ifNotEmpty: [ 'after ' , theRan last label ]
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> summary [
	"The one line of my state or outcome, followed by the problems of my end (an owned process that could not be stopped, an end action that failed)."

	^ self problems
		inject: self basicSummary
		into: [ :aSummary :aProblem | aSummary , '; ' , aProblem ]
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> workSession [
	^ workSession
]

{ #category : 'views' }
GtLWorkSessionOperation >> workSessionAnnouncer [
	"Where my views hear that my work session changed. A copy that a journal reading keeps while this image runs the live operation has no work session, and its views do not update."

	^ workSession
		ifNil: [ Announcer new ]
		ifNotNil: [ :aWorkSession | aWorkSession announcer ]
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> writer [
	"The VM session of the image whose started line journaled me, when I was read back; nil for an operation of this workbench image."

	readBack ifFalse: [ ^ nil ].
	^ self imageRecord ifNotNil: [ :aRecord | aRecord at: 'vmSession' ifAbsent: [ nil ] ]
]
