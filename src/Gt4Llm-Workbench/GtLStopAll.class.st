"
I am Stop all of a workbench: the one object behind every way to ask for it (the workbench's Stop all action, {{gtMethod:GtLWorkbench>>#stopAllBlocking}} in a script, the quit policy and the workbench MCP tools).

Before I run, my Plan view says what I would do to each live work session (busy, or with a live image or agent) and what each would lose ({{gtClass:GtLLoss}}). {{gtMethod:GtLStopAll>>#run}} submits one operation on the workbench target ({{gtClass:GtLStopAllPlanner}}): it cancels the operations in flight, shuts down each live work session as a child operation, makes a second pass for those that came alive meanwhile, and lists what is left (my Left running view). Stop all is never refused by another Stop all: I wait for the one that runs, and, when I was made for a person or the quit policy, then run my own pass over what it left.

Who confirms the losses:
- a person confirms the plan shown ({{gtMethod:GtLStopAll>>#confirm:}}); my pass and each Shut down then run only when they lose no more than that plan showed ({{gtMethod:GtLWorkSession>>#submitChild:of:losingAtMost:}}), else they are refused, naming the difference, and my Plan view offers Run again ({{gtMethod:GtLStopAll>>#refuse:losing:}});
- the quit policy confirms its own plan, only at a quit whose settings stop the work sessions ({{gtMethod:GtLStopAll>>#beConfirmedByTheQuitPolicy}});
- a caller that cannot confirm (a script, the workbench agent) makes me without confirmation ({{gtMethod:GtLStopAll>>#beWithoutConfirmation}}): a work session whose Shut down would lose work is left running, with the reason.

Run in the background, my operation records who asked as the caller names it ({{gtMethod:GtLStopAll>>#runInBackgroundRequestedBy:}}), since the background process does not see the caller's requester.
"
Class {
	#name : 'GtLStopAll',
	#superclass : 'Object',
	#instVars : [
		'workbench',
		'operation',
		'left',
		'state',
		'confirmation',
		'shownPlan',
		'confirmedLosses'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLStopAll class >> liveWorkSessionsOf: aWorkbench [
	"Busy, or with a live image or agent: what Stop all stops."

	^ aWorkbench workSessions
		select: [ :each | each submissions current notNil or: [ each status allows: #shutdown ] ]
]

{ #category : 'instance creation' }
GtLStopAll class >> workbench: aWorkbench [
	^ self new setWorkbench: aWorkbench
]

{ #category : 'initialization' }
GtLStopAll >> beConfirmedByTheQuitPolicy [
	"Only for the quit (GtLWorkbenchActivation>>#applyQuitPolicy, its one sender): the person's standing choice in the settings confirms the shutdowns of the quit, so I confirm the plan I run with its own digest. Refused unless the settings stop the work sessions at the quit, so no script confirms a loss this way that the person did not choose. A work session that came alive while I ran (my second pass) and would lose work is still left running."

	workbench settings shouldStopWorkSessionsAtQuit
		ifFalse: [ ^ self
				error: 'Stop all is confirmed by the quit policy only when the settings stop the work sessions at the quit' ].
	confirmation := #quitPolicy
]

{ #category : 'initialization' }
GtLStopAll >> beWithoutConfirmation [
	"For a caller that cannot confirm, such as a script or the workbench agent: my plan shows no loss, so it needs no confirmation, and a work session whose Shut down would lose work is left running, with the refusal saying what it would lose."

	confirmation := #none
]

{ #category : 'running' }
GtLStopAll >> cancelWorkbenchOperationInFlight [
	"An operation that holds the workbench target (Delete unused, a change of a setting) would refuse Stop all as busy: it is cancelled first, and waited for, at most the Stop all timeout."

	workbench workbenchOperationInFlight
		ifNotNil: [ :anOperation | 
			anOperation cancel.
			workbench operationEnvironment
				waitForTheEndsOf: {anOperation}
				within: workbench settings stopAllTimeout ]
]

{ #category : 'running' }
GtLStopAll >> confirm: aPlan [
	"The plan a person was shown and confirmed (the Run of my Plan view): my run admits the plan it makes then when that plan loses no more than aPlan (GtLPlan>>#losses), as each child is admitted under its parent (GtLWorkSession>>#submitChild:of:losingAtMost:)."

	confirmedLosses := aPlan losses
]

{ #category : 'running' }
GtLStopAll >> endAfter: anOperation [
	"Through the one timed wait for ends (GtLOperationEnvironment>>#waitForTheEndsOf:within:), which the quit policy also asks in the process that quits the image."

	| anEnvironment |
	anEnvironment := workbench operationEnvironment.
	(anEnvironment
		waitForTheEndsOf: {anOperation}
		within: (self timeoutOf: anOperation plan))
		ifFalse: [ anOperation cancel.
			anEnvironment
				waitForTheEndsOf: {anOperation}
				within: workbench settings stopAllTimeout + workbench settings probeTimeout ].
	left := self leftAfter: anOperation.
	state := #ended.
	anOperation state = #failed ifTrue: [ ^ self error: anOperation summary ].
	^ self
]

{ #category : 'running' }
GtLStopAll >> follow: anOperation [
	"Another Stop all runs: its end is mine."

	operation := anOperation.
	^ self endAfter: anOperation
]

{ #category : 'views' }
GtLStopAll >> gtLeftFor: aView [
	<gtView>
	state = #ended ifFalse: [ ^ aView empty ].
	^ aView columnedList
		title: 'Left running';
		priority: 6;
		question: 'Which work sessions are still busy or alive after Stop all ran?';
		items: [ left ];
		column: 'Work session'
			text: [ :each | each title ]
			width: 180;
		column: 'Now' text: [ :each | each status printString ]
]

{ #category : 'views' }
GtLStopAll >> gtPlanFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Plan';
		priority: 5;
		question: 'Which work sessions will Stop all shut down, which running operations will it cancel, and what would each lose?';
		items: [ self shownShutdownSteps ];
		column: 'Work session'
			text: [ :each | each action at: #title ]
			width: 180;
		column: 'Stop all'
			text: [ :each | each intent ]
			width: 280;
		column: 'Loses' text: [ :each | each losesWork ifNil: [ 'nothing' ] ]
]

{ #category : 'views' }
GtLStopAll >> gtRefusalFor: aView [
	<gtView>
	(self isPlan and: [ operation notNil and: [ operation isRefused ] ])
		ifFalse: [ ^ aView empty ].
	^ aView textEditor
		title: 'Refused';
		priority: 4;
		text: [ operation reason ]
]

{ #category : 'actions' }
GtLStopAll >> gtRunActionFor: anAction [
	"Run updates the pane at once (I run) and again once my background run answered, so a refused Stop all shows its refusal and offers Run again. The second update goes through the inspector that shows me: the update at the click rebuilds the toolbar, and its button with it."

	<gtAction>
	self isPlan ifFalse: [ ^ anAction noAction ].
	^ anAction button
		icon: BrGlamorousVectorIcons play;
		label: 'Run';
		tooltip: 'Stop all as the plan shows: cancel the running operations, then shut down every live work session';
		id: #'run-stop-all';
		priority: 1;
		action: [ :aButton | 
			| aTool |
			aTool := aButton
					allParentsDetect: [ :each | each isKindOf: GtInspector ]
					ifFound: [ :each | each ]
					ifNone: [ aButton ].
			(self
				confirm: self shownPlan;
				runInBackground)
				then: [ :aValue | self updateTool: aTool ]
				otherwise: [ :anError | self updateTool: aTool ].
			aButton phlow fireToolUpdateWish ]
]

{ #category : 'views' }
GtLStopAll >> gtStepsFor: aView [
	<gtView>
	operation ifNil: [ ^ aView empty ].
	^ aView forward
		title: 'Steps';
		priority: 7;
		object: [ operation ];
		view: #gtStepsFor:
]

{ #category : 'testing' }
GtLStopAll >> isPlan [
	^ state isNil
]

{ #category : 'accessing' }
GtLStopAll >> left [
	"The work sessions still busy, or with a live image or agent, after the run."

	^ left
]

{ #category : 'running' }
GtLStopAll >> leftAfter: anOperation [
	"What the last step found still busy or alive; when the operation did not get there (refused, cancelled, not ended in time), what is live now."

	| theIds |
	theIds := (anOperation outputsOfStep: anOperation plan steps size)
			at: 'left'
			ifAbsent: [ nil ].
	theIds ifNil: [ ^ self liveWorkSessions ].
	^ workbench workSessions select: [ :each | theIds includes: each id ]
]

{ #category : 'accessing' }
GtLStopAll >> liveWorkSessions [
	^ self class liveWorkSessionsOf: workbench
]

{ #category : 'accessing' }
GtLStopAll >> lossesOf: aWorkSession [
	"What the Shut down of aWorkSession would lose now (GtLPlan>>#losses), also of a busy one, whose Shut down runs once its operation was cancelled."

	^ (self shutdownPlanOf: aWorkSession) plan losses
]

{ #category : 'accessing' }
GtLStopAll >> operation [
	"The operation on the workbench target my run submitted (GtLStopAllPlanner), or nil before it."

	^ operation
]

{ #category : 'accessing' }
GtLStopAll >> operations [
	"The child operations my run submitted, as the runner knows them: the Shut down of each work session it covered."

	operation ifNil: [ ^ #() ].
	^ workbench childOperationsOf: operation
]

{ #category : 'accessing' }
GtLStopAll >> plan [
	"The plan Stop all runs now: on the workbench target, or beside the operation that still holds it after its cancel (GtLWorkbench>>#stopAllTarget)."

	^ (workbench workbenchPlannerAt: #stopAll)
		planFor: self request
		on: workbench stopAllTarget
]

{ #category : 'accessing' }
GtLStopAll >> planTextFor: aWorkSession [
	"What the run does to one work session, from the plan its Shut down would run now."

	aWorkSession submissions current
		ifNotNil: [ :anOperation | ^ 'cancels ' , anOperation label , ', then shuts it down' ].
	^ (self shutdownPlanOf: aWorkSession)
		in: [ :anOperation | 
			(anOperation plan losesWork ifTrue: [ 'loses work: ' ] ifFalse: [ '' ])
				, (', ' join: (anOperation steps collect: [ :each | each label ])) ]
]

{ #category : 'printing' }
GtLStopAll >> printOn: aStream [
	aStream nextPutAll: 'Stop all, '.
	aStream nextPutAll: (state ifNil: [ 'a plan' ] ifNotNil: [ state asString ])
]

{ #category : 'accessing' }
GtLStopAll >> refusalWithoutConfirmationOf: aWorkSession [
	"Why the Shut down of aWorkSession is refused when I cannot confirm, or nil."

	confirmation = #none ifFalse: [ ^ nil ].
	aWorkSession submissions current ifNotNil: [ ^ nil ].
	^ (self shutdownPlanOf: aWorkSession)
		in: [ :anOperation | 
			anOperation environment runner admission
				refusalWithoutConfirmationOf: anOperation ]
]

{ #category : 'running' }
GtLStopAll >> refuse: aPlan losing: theUnshown [
	"A person's Stop all whose plan of now loses more than the plan confirmed: refused before its submit by the rule confirmation, journaled, and shown again as a plan, so the person sees what it would lose now and may Run it."

	operation := (workbench operationEnvironment targetAt: aPlan targetId)
			newOperationFor: aPlan.
	operation
		requestedBy: GtLOperationRequester value;
		endRefused: 'Stop all needs a confirmation: it would now lose '
					, ('; ' join: (theUnshown collect: [ :each | each text ]))
					, ', which the plan confirmed did not show'
			by: (operation admissionRuleNamed: GtLOperationAdmission confirmationRuleName)
			journaled: true.
	left := self liveWorkSessions.
	shownPlan := nil.
	confirmedLosses := nil.
	state := nil.
	^ self
]

{ #category : 'accessing' }
GtLStopAll >> request [
	"Made for a person (from the UI, or at quit), my plan shows what each Shut down would lose."

	^ Dictionary new
		at: 'showsLosses' put: confirmation ~= #none;
		yourself
]

{ #category : 'running' }
GtLStopAll >> run [
	"Answers me once my operation ended. Stop all is never refused by another Stop all: while one runs, on the workbench target or beside an operation that holds it, I wait for that one. When it left work sessions running, such as those whose Shut down needed a confirmation it could not give, and I am made for a person or the quit policy, I then run my own pass (runOwnPass), so the quit stops what the workbench agent's Stop all left; otherwise I answer what it left. Each wait of my operation's steps is bounded, so its end comes within timeoutOf:; should it not, it is cancelled, and I wait for its end. An operation that failed (an error, not a refusal or a Shut down that could not run) is an error of the caller too: the quit policy shows it."

	| anOther |
	state := #running.
	anOther := workbench stopAllInFlight.
	anOther
		ifNotNil: [ self follow: anOther.
			(confirmation ~= #none and: [ left notEmpty ]) ifFalse: [ ^ self ] ].
	^ self runOwnPass
]

{ #category : 'running' }
GtLStopAll >> runInBackground [
	"Its waits are bounded by the settings and never block the UI; a failure is noted in the monitor's errors. Answers the promise of my run."

	^ self runInBackgroundRequestedBy: 'actions menu'
]

{ #category : 'running' }
GtLStopAll >> runInBackgroundRequestedBy: aRequester [
	"As runInBackground, as background work of the workbench (GtLWorkbench>>#inBackground:named:noting:then:); its operation records aRequester as who asked, since the background process does not see the caller's GtLOperationRequester. An error ends me and is one of the monitor's errors. Answers the promise of my run."

	state := #running.
	^ workbench
		inBackground: [ [ GtLOperationRequester value: aRequester during: [ self run ] ]
				on: Error
				do: [ :anError | 
					state := #ended.
					anError pass ] ]
		named: 'GtL Stop all'
		noting: 'Stop all: '
		then: [ :aValue | aValue ]
]

{ #category : 'running' }
GtLStopAll >> runOwnPass [
	"My operation on the workbench target. A plan that loses work runs only confirmed: made for a person, when it loses no more than the plan that person confirmed (confirm:), else it is refused by the rule confirmation, naming what it would lose beyond it, and my Plan view shows the plan of now with Run again; for the quit policy, with its own digest; for a caller that cannot confirm, not at all. Should another Stop all have taken the target meanwhile, I follow that one."

	| aPlan anOther theUnshown |
	self cancelWorkbenchOperationInFlight.
	aPlan := self plan.
	theUnshown := (confirmation = #person and: [ confirmedLosses notNil ])
			ifTrue: [ aPlan losses reject: [ :each | confirmedLosses includes: each ] ]
			ifFalse: [ #() ].
	theUnshown ifNotEmpty: [ ^ self refuse: aPlan losing: theUnshown ].
	operation := workbench
			submitWorkbenchPlan: aPlan
			confirmed: ((confirmation = #quitPolicy
					or: [ confirmation = #person and: [ confirmedLosses notNil ] ])
					ifTrue: [ aPlan digest ]
					ifFalse: [ nil ]).
	operation isRefused
		ifTrue: [ anOther := workbench stopAllInFlight.
			anOther ifNotNil: [ ^ self follow: anOther ] ].
	^ self endAfter: operation
]

{ #category : 'initialization' }
GtLStopAll >> setWorkbench: aWorkbench [
	workbench := aWorkbench.
	left := #().
	confirmation := #person
]

{ #category : 'accessing' }
GtLStopAll >> shownPlan [
	"The plan my Plan view shows, made once: the Run of the view confirms its digest."

	^ shownPlan ifNil: [ shownPlan := self plan ]
]

{ #category : 'accessing' }
GtLStopAll >> shownShutdownSteps [
	"The steps of my plan shown that shut down one work session each: between the cancel of what is in flight and the second pass (GtLStopAllPlanner>>#addStepsTo:for:from:)."

	^ (self shownPlan steps allButFirst: 1) allButLast: 2
]

{ #category : 'accessing' }
GtLStopAll >> shutdownPlanOf: aWorkSession [
	^ (GtLWorkSessionMenuItem
		kind: (workbench registry kindAt: #shutdown)
		workSession: aWorkSession) plan
]

{ #category : 'running' }
GtLStopAll >> timeoutOf: aPlan [
	"The waits of my steps are bounded by the settings, and none waits for each work session in turn: the cancel of what is in flight, the Shut downs of the first pass together, those of the second pass together; the probes wait at most the probe timeout. So it holds for any number of work sessions, busy or not."

	^ workbench settings stopAllTimeout * 5 + (workbench settings probeTimeout * 4)
]

{ #category : 'private' }
GtLStopAll >> updateTool: anElement [
	"In the UI process, whichever process my run answered in."

	BlTaskAction
		enqueueElement: anElement
		action: [ anElement phlow fireToolUpdateWish ]
]
