"
I am one run of an operation kind on a work session, such as one Stop image: its plan, its steps, its trace and how it ended.

Every change of a work session is one of me, so the user can see what will be done before it runs and what was done after. I am an operation of the operation core ({{gtClass:GtLOperation}}): my steps hold typed actions, each checked before it runs with its undo journaled first, and my state follows my events, so a live operation and one read back from the journal show the same.

- **Making and submitting.** {{gtMethod:GtLWorkSession>>#newOperation:with:}} makes me for a kind; my kind's planner ({{gtClass:GtLWorkSessionPlanner}}) plans my steps once from my facts ({{gtMethod:GtLWorkSessionOperation>>#buildSteps}}), before I am submitted or for a plan shown first. The work session's queue ({{gtClass:GtLOperationQueue}}) and the workbench's runner admit me, or refuse me with a reason.
- **Processes.** I own the processes my steps start until a commit point hands them over; when I fail or am cancelled I stop what I still own, so no image is left behind ({{gtMethod:GtLWorkSessionOperation>>#cancel}}).
- **The end.** {{gtMethod:GtLWorkSessionOperation>>#outcome}} says how I ended. Failed or abandoned, I ended without doing what was asked ({{gtMethod:GtLWorkSessionOperation>>#endedWithoutDoingIt}}). A script reacts with whenEnded:, which runs after the probe that follows my end so the work session's status shows my effect, or waits with waitWithin: in a process of its own (never the UI process).
- **Repairs.** One of me that did not end done offers Undo, Plan again and Accept as is ({{gtMethod:GtLWorkSessionOperation>>#isRepairable}}, {{gtMethod:GtLWorkSessionOperation>>#repair:}}); a repair is an operation of the same work session, one of me made from its plan ({{gtMethod:GtLWorkSessionOperation class>>#plan:workSession:}}), and passes the same queue. The user finds them as my actions and in the menu of my row in the Operations views of the work session and of the workbench ({{gtMethod:GtLWorkSessionOperation class>>#addRepairItemsTo:}}). Retry is not one of them: it is a kind of its own ({{gtClass:GtLRetryPlanner}}) that repairs the last Create of an incomplete work session.

My views say it in the workbench's terms: Outcome, Basis (the facts my plan read), Plan, Steps, Trace and Failure, then the core's.
"
Class {
	#name : 'GtLWorkSessionOperation',
	#superclass : 'GtLOperation',
	#instVars : [
		'kindKey',
		'workSession',
		'planner',
		'arguments',
		'result',
		'failureContext',
		'handedOver',
		'reactionFailures',
		'facts',
		'buildProblem'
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
	"An operation of aWorkSession that runs aPlan, planned outside of its kinds' planners (a repair: Undo, Plan again, Accept as is): my steps are its plan steps, and its queue admits me as every operation of it."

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
	"How the typed planner of my kind plans (GtLOperationKind>>#planner:): from my facts into my plan, as the runner's planners do (GtLPlanner>>#planFor:on:), and its steps join mine; the facts it read are my plan's basis, and it is my plan's planner, which the runner asks again at my admission. A read-only planner (its class's isReadOnly, the one declaration) makes my plan read-only. A target whose journals cannot be read back (GtLTarget>>#ensureRestored) or the planner's refusal (refusalOf:from:) refuses my plan, so the preview says why; the kind's states stay my work session's gate."

	| theSteps |
	plan planner: aPlanner.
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

{ #category : 'accessing' }
GtLWorkSessionOperation >> basicSummary [
	self outcome ifNotNil: [ :anOutcome | ^ anOutcome summaryOf: self label ].
	self planRefusal
		ifNotNil: [ :aRefusal | ^ self label , ' refused: ' , aRefusal ].
	self isRunningElsewhere
		ifTrue: [ ^ self label , ' running in the workbench image that holds the lease (VM session '
				, (self writer ifNil: [ '?' ]) , ')' ].
	^ self label , ' ' , self state
		, (self currentStep ifNil: [ '' ] ifNotNil: [ :aStep | ': ' , aStep label ])
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> buildProblem [
	"Why my steps could not be built the last time they were asked for, or nil: a later submit builds them again."

	^ buildProblem
]

{ #category : 'building' }
GtLWorkSessionOperation >> buildSteps [
	"My planner plans once: in my process when I run, or for a plan shown before I am submitted. A plan shown is judged by what ran on its work session since (its epoch) and by the facts its steps were planned from (its basis)."

	| aPlanner |
	planner ifNil: [ ^ self ].
	aPlanner := planner.
	planner := nil.
	self isPending ifTrue: [ plan epoch: self target epoch ].
	self addStepsOf: aPlanner for: arguments
]

{ #category : 'building' }
GtLWorkSessionOperation >> buildStepsToSubmit [
	"As buildSteps, before the runner admits me. A planner that fails here is asked again in my process, where it fails me as before."

	| aPlanner anEndActionCount |
	planner ifNil: [ ^ self ].
	aPlanner := planner.
	planner := nil.
	buildProblem := nil.
	anEndActionCount := endActions size.
	[ self addStepsOf: aPlanner for: arguments ]
		on: Error
		do: [ :anError | 
			facts := nil.
			plan setSteps: OrderedCollection new.
			[ endActions size > anEndActionCount ] whileTrue: [ endActions removeLast ].
			planner := aPlanner.
			buildProblem := anError messageText asString.
			anError return: nil ]
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> canDebugFailure [
	^ failureContext notNil
]

{ #category : 'running' }
GtLWorkSessionOperation >> cancel [
	"Sends TERM to the trees of my owned processes at once, without waiting (termOwnedProcesses): the operation's own process stops them for good when it ends. A second cancel does nothing, so a subscriber that cancels on the change it announces never re-enters; an operation read back runs in no process of this image and is not cancelled here."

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

{ #category : 'running' }
GtLWorkSessionOperation >> commitAt: anIndex [
	self handOverOwnedProcesses.
	super commitAt: anIndex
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
	(self endedWithoutDoingIt not and: [ result isString ]) ifTrue: [ ^ result ].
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
	"A cancel's reason is my result: what the user reads of a cancelled operation. A done operation whose commit point was skipped says why it did not act there, as a Stop of an image that was not running says that nothing was saved."

	| aReasonOrNil |
	aState = #cancelled ifTrue: [ result := aReason ].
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

{ #category : 'running' }
GtLWorkSessionOperation >> failureReasonOf: aPlanStep message: aMessage [
	"The reason of a failed step: the failure itself; the outcome names the step."

	^ aMessage
]

{ #category : 'running' }
GtLWorkSessionOperation >> failureReasonOfError: anError [
	^ anError messageText asString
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
	"The context of a failure holds its whole stack and every object on it; it is kept only while the queue keeps the operation."

	failureContext := nil
]

{ #category : 'admitting' }
GtLWorkSessionOperation >> gateRefusalIn: aStatus [
	"My kind's gate in aStatus. A repair that runs no kind of the registry (Undo, Accept as is) has no state gate: the runner's repair rule judges it."

	(self isRepair and: [ self kind isNil ]) ifTrue: [ ^ nil ].
	^ aStatus refusalReasonFor: kindKey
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
		column: 'Value' text: [ :each | GtLJson write: each value ]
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
			priority: (self endedWithoutDoingIt ifTrue: [ 5 ] ifFalse: [ 12 ]);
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
		priority: ((self outcome notNil or: [ self planRefusal notNil ])
				ifTrue: [ 7 ]
				ifFalse: [ 11 ]);
		question: 'How did this operation end, why, and at which step?';
		items: [ self outcomeRows ];
		column: 'What'
			text: [ :each | each key ]
			width: 80;
		column: 'Value' text: [ :each | each value ifNil: [ '' ] ];
		updateWhen: GtLWorkSessionChanged in: [ workSession announcer ]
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

{ #category : 'gt-extensions' }
GtLWorkSessionOperation >> gtPlanFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Plan';
		priority: 8;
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
		updateWhen: GtLWorkSessionChanged in: [ workSession announcer ]
]

{ #category : 'actions' }
GtLWorkSessionOperation >> gtRunPlanActionFor: anAction [
	"A Create plan runs through its GtLWorkSessionCreatePlan: the workbench must add the new session, which no work session's queue does. A plan refused already has nothing to run: its Outcome view says why."

	<gtAction>
	(self isPlan and: [ kindKey ~= #create and: [ self planRefusal isNil ] ]) ifFalse: [ ^ anAction noAction ].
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
		updateWhen: GtLWorkSessionChanged in: [ workSession announcer ]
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

{ #category : 'processes' }
GtLWorkSessionOperation >> handOver: aProcessIdentity [
	ownedProcesses remove: aProcessIdentity ifAbsent: [ nil ].
	self handedOver add: aProcessIdentity.
	^ aProcessIdentity
]

{ #category : 'processes' }
GtLWorkSessionOperation >> handOverOwnedProcesses [
	"The one definition of a commit point: once its step is done, the processes the operation started are no longer its own, so a later failure or cancel leaves them running."

	ownedProcesses copy do: [ :each | self handOver: each ]
]

{ #category : 'processes' }
GtLWorkSessionOperation >> handedOver [
	^ handedOver ifNil: [ handedOver := OrderedCollection new ]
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

	^ self isPending and: [ planner isNil and: [ workSession queue isNew: self ] ]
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
	"What my plan's request keeps for the journals: my work session's name (Create submits before it is named); for Create and Delete, which journal in the workbench target's journal, also its title and how its last operation ended, since its own journal goes with its folder."

	| aRequest |
	aRequest := OrderedDictionary new.
	workSession ifNil: [ ^ aRequest ].
	workSession name ifNotNil: [ :aName | aRequest at: 'workSession' put: aName ].
	plan journalsInParent
		ifTrue: [ aRequest
				at: 'title' put: workSession title;
				at: 'lastOutcome' put: (workSession lastOutcome ifNil: [ 'none' ]) ].
	^ GtLJson canonical: aRequest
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
	"My kind's label; for a repair, my plan's label, which names what it repairs (Undo Stop image, Plan again Stop image, Accept as is Stop image); for a kind the registry does not know, such as one in the journal of another version, my plan's label too, as the live operation shows it."

	(self isRepair and: [ plan label notNil ]) ifTrue: [ ^ plan label ].
	self kind ifNotNil: [ :aKind | ^ aKind label ].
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

{ #category : 'testing' }
GtLWorkSessionOperation >> losesWork [
	^ plan steps anySatisfy: [ :each | each losesWork notNil ]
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
GtLWorkSessionOperation >> noteFailure: anError [
	super noteFailure: anError.
	self recordFailure: anError
]

{ #category : 'running' }
GtLWorkSessionOperation >> noteRecoveryFailure: anError while: aString [
	self noteProblem: aString , ': ' , anError messageText asString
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

	self planRefusal
		ifNotNil: [ :aRefusal | self isPending ifTrue: [ ^ {'Refused' -> aRefusal} ] ].
	^ self outcome
		ifNil: [ {'Kind' -> ('not ended yet: ' , self summary)} ]
		ifNotNil: [ :anOutcome | 
			{'Kind' -> anOutcome kind.
				'Reason' -> anOutcome reason.
				'Step' -> (anOutcome step ifNil: [ self stoppedAfterText ])}
				, (problems collect: [ :each | 'Problem' -> each ]) asArray ]
]

{ #category : 'processes' }
GtLWorkSessionOperation >> own: aProcessIdentity [
	ownedProcesses add: aProcessIdentity.
	^ aProcessIdentity
]

{ #category : 'processes' }
GtLWorkSessionOperation >> own: aProcessIdentity from: aStep [
	"Owned until the commit point, with the core's process.stopTree undo, by identity; stopped at my end too unless I ended done (stopOwnedProcesses)."

	super own: aProcessIdentity from: aStep.
	^ aProcessIdentity
]

{ #category : 'admitting' }
GtLWorkSessionOperation >> planEpochAtSubmit [
	"A plan that was not shown is judged from the moment its gate found no other operation on the work session (GtLOperationQueue>>#refusalReasonFor:gate:): the end of the one before never makes it stale."

	plan epoch ifNil: [ plan epoch: self target knownEpoch ]

]

{ #category : 'accessing' }
GtLWorkSessionOperation >> planRefusal [
	"Why my plan is refused already, before it is submitted, or nil."

	^ plan ifNotNil: [ :aPlan | aPlan refusal ]
]

{ #category : 'running' }
GtLWorkSessionOperation >> prepareToSubmit [
	"Before the runner admits me (GtLOperationQueue>>#submit:gate:): my plan names my work session, so the workbench target's journal tells whose Create or Delete it holds, and my steps join my plan now, so my started line journals the whole plan."

	plan request isEmpty ifTrue: [ plan request: self journaledRequest ].
	self buildStepsToSubmit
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

{ #category : 'restoring' }
GtLWorkSessionOperation >> readBackTarget: aTarget [
	"The work session's target that reads me back gives me its work session."

	super readBackTarget: aTarget.
	(readBack and: [ aTarget isKindOf: GtLWorkSessionTarget ]) ifTrue: [ workSession := aTarget workSession ]
]

{ #category : 'private' }
GtLWorkSessionOperation >> reasonNotToWait [
	"The core's reasons (GtLOperation>>#reasonNotToWait), after the two of a work session: an operation that runs in the workbench image that holds the lease, and one never submitted."

	self isRunningElsewhere
		ifTrue: [ ^ self label
				, ' runs in the workbench image that holds the lease: it never ends in this image' ].
	(self isPending and: [ (workSession queue history identityIncludes: self) not ])
		ifTrue: [ ^ self label , ' was never submitted: run its plan, or submit it, first' ].
	^ super reasonNotToWait
]

{ #category : 'running' }
GtLWorkSessionOperation >> recordFailure: anError [
	"A copy of the stack of anError, for Debug while the queue keeps me (forgetFailureContext); what the failure was is my events' (reason, failureStack)."

	failureContext := anError signalerContext ifNotNil: [ :aContext | aContext copyStack ]
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> refusalReason [
	self isRefused ifFalse: [ ^ nil ].
	^ self reason
]

{ #category : 'running' }
GtLWorkSessionOperation >> refusalWithoutConfirmation [
	"Why a caller that cannot confirm may not run this plan, as the planner of my kind says (GtLWorkSessionPlanner>>#refusalWithoutConfirmationOf:): nil when it needs no confirmation."

	^ ((self kind ifNotNil: [ :aKind | aKind plannerClass ])
		ifNil: [ GtLWorkSessionPlanner ]) new refusalWithoutConfirmationOf: self
]

{ #category : 'running' }
GtLWorkSessionOperation >> refuse: aReason [
	"Also asked by the runner inside its mutex: nothing is told here (the runner tells after its mutex; refuseUnsubmitted: tells at once)."

	self isPending ifFalse: [ ^ self ].
	super refuse: aReason
]

{ #category : 'running' }
GtLWorkSessionOperation >> refuseUnsubmitted: aReason [
	"A plan that cannot be built or shown is refused without the runner, and its whenEnded: blocks run at once."

	self refuse: aReason.
	self tellEndObservers.
	self announceChange
]

{ #category : 'repairs' }
GtLWorkSessionOperation >> repair: aKey [
	"My repair aKey (#undo, #planAgain or #acceptAsIs), as an operation of my work session that is not submitted yet: its Plan and Outcome views show what it would do or why it is refused, and Run submits it."

	aKey = #undo ifTrue: [ ^ workSession undoOf: self ].
	aKey = #planAgain ifTrue: [ ^ workSession planAgainOf: self ].
	aKey = #acceptAsIs ifTrue: [ ^ workSession acceptAsIsOf: self ].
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
GtLWorkSessionOperation >> result [
	^ result
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> result: anObject [
	result := anObject
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> rowSummary [
	"My summary in the Operations views: with what I repair, or what repaired me (repairText)."

	^ self repairText
		ifNil: [ self summary ]
		ifNotNil: [ :aText | self summary , '; ' , aText ]
]

{ #category : 'running' }
GtLWorkSessionOperation >> runEndActions [
	"In my process, or in the process of my end when mine was terminated: the processes I still own are stopped unless I ended done, then the core's end actions run."

	self isDone ifFalse: [ self stopOwnedProcesses ].
	super runEndActions
]

{ #category : 'running' }
GtLWorkSessionOperation >> runSteps [
	"My steps are planned here, in my process, unless a plan was shown first."

	self announceChange.
	cancelRequested
		ifTrue: [ ^ self endWith: #cancelled reason: 'cancelled before it started' ].
	[ self buildSteps ]
		on: Error
		do: [ :anError | 
			(self isCancel: anError)
				ifTrue: [ ^ self endWith: #cancelled reason: anError messageText ].
			self noteFailure: anError.
			^ self endWith: #failed reason: (self failureReasonOfError: anError) ].
	^ super runSteps
]

{ #category : 'initialization' }
GtLWorkSessionOperation >> setKindKey: aSymbol workSession: aWorkSession [
	"My id (my plan's) is the VM session of the workbench image that made me and a random part, so two workbench images in a row never share one; it does not draw from the environment's id generator, which names work sessions. My kind gives my plan its label, journal and capacity (GtLOperationRegistry>>#describe:)."

	| aTarget |
	kindKey := aSymbol.
	workSession := aWorkSession.
	aTarget := aWorkSession operationTarget.
	self
		setPlan: (aWorkSession workbench registry
				describe: (GtLPlan new
						id: aWorkSession workbench operationVmSession asString , '-'
								, (UUID new asString36 first: 8);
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
GtLWorkSessionOperation >> state [
	"pending until my process runs me (also once admitted), running, done, failed, cancelled, refused, abandoned (my process was terminated); read back from a journal also interrupted, runningElsewhere or livenessUnknown."

	| aState |
	aState := super state.
	(aState = #running and: [ process isNil and: [ readBack not ] ]) ifTrue: [ ^ #pending ].
	^ aState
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
	"TERM, then KILL after the terminate timeout, by identity; an owned process that survives stays owned and is reported in the result."

	| anEnvironment |
	ownedProcesses ifEmpty: [ ^ self ].
	anEnvironment := workSession environment.
	ownedProcesses copy
		do: [ :each | 
			[ anEnvironment host processes
				terminate: each asProcessIdentity
				waiter: anEnvironment waiter
				timeout: workSession workbench settings terminateTimeout ]
				on: Error
				do: [ :anError | self noteRecoveryFailure: anError while: 'could not stop ' , each printString ].
			(anEnvironment host isAlive: each) ifFalse: [ ownedProcesses remove: each ] ].
	ownedProcesses
		ifNotEmpty: [ :theAlive | 
			result := 'owned processes still alive: '
					, (', ' join: (theAlive collect: [ :each | each printString ])) ].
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

{ #category : 'private' }
GtLWorkSessionOperation >> tell: anEndObserver [
	"A block that fails is noted, never re-signalled, whichever process tells it: the operation's, the probe's or the caller's."

	[ anEndObserver value: self ]
		on: Error
		do: [ :anError | self noteFailedReaction: anError ]
]

{ #category : 'processes' }
GtLWorkSessionOperation >> termOwnedProcesses [
	"Before the core's TERM to the trees of my owned processes, each tree is snapshotted, by identity, and its members are owned: a grandchild that ignores TERM is orphaned when its parent dies, and is still KILLed by identity when I end (stopOwnedProcesses). After an image start my owned processes belong to the earlier VM session and are not signalled."

	| theProcesses |
	keepsOwnedProcesses == true ifTrue: [ ^ self ].
	theProcesses := workSession environment host processes.
	ownedProcesses copy
		do: [ :each | 
			[ (theProcesses treeOf: each asProcessIdentity)
				do: [ :aMember | 
					(ownedProcesses
						anySatisfy: [ :anOwned | anOwned asProcessIdentity isSameProcessAs: aMember ])
						ifFalse: [ ownedProcesses add: aMember ] ] ]
				on: Error
				do: [ :anError | 
					self
						noteRecoveryFailure: anError
						while: 'cancel could not read the tree of ' , each printString ] ].
	super termOwnedProcesses
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> workSession [
	^ workSession
]

{ #category : 'accessing' }
GtLWorkSessionOperation >> writer [
	"The VM session of the image whose started line journaled me, when I was read back; nil for an operation of this workbench image."

	readBack ifFalse: [ ^ nil ].
	^ self imageRecord ifNotNil: [ :aRecord | aRecord at: 'vmSession' ifAbsent: [ nil ] ]
]
