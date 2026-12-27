"
I am Stop all of a workbench: the one behaviour behind every way to ask for it.

Those ways are the workbench's Stop all action, {{gtMethod:GtLWorkbench>>#stopAllBlocking}} in a script, the quit policy and the workbench tools.

Before I run, my Plan view says what I would do to each live work session (busy, or with a live image or agent) and which of them would lose work. {{gtMethod:GtLStopAll>>#run}} submits one operation on the workbench target ({{gtClass:GtLStopAllPlanner}}): it cancels the operations in flight, shuts down each live work session as a child operation, makes a second pass for those that came alive meanwhile, and lists what is left; my Left running view shows it. An operation that holds the workbench target (Delete unused, a change of a setting) is cancelled first, and every wait is bounded by the timeouts of the settings.

I am never refused: while another Stop all runs, I follow it and its end is mine. A caller that cannot confirm, such as the workbench agent, makes me without confirmation ({{gtMethod:GtLStopAll>>#beWithoutConfirmation}}): a work session whose shutdown needs confirmation (it would lose work) is then left running, with the reason. Run in the background, my operation records who asked as the caller names it ({{gtMethod:GtLStopAll>>#runInBackgroundRequestedBy:}}), since the background process does not see the caller's requester.
"
Class {
	#name : 'GtLStopAll',
	#superclass : 'Object',
	#instVars : [
		'workbench',
		'operation',
		'left',
		'state',
		'isConfirmed'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLStopAll class >> liveWorkSessionsOf: aWorkbench [
	"Busy, or with a live image or agent: what Stop all stops."

	^ aWorkbench workSessions
		select: [ :each | each queue current notNil or: [ each status allows: #shutdown ] ]
]

{ #category : 'instance creation' }
GtLStopAll class >> workbench: aWorkbench [
	^ self new setWorkbench: aWorkbench
]

{ #category : 'initialization' }
GtLStopAll >> beWithoutConfirmation [
	"For a caller that cannot confirm, such as the workbench agent: a work session whose shutdown needs confirmation is left running, with the refusal saying what it would lose."

	isConfirmed := false
]

{ #category : 'running' }
GtLStopAll >> cancelWorkbenchOperationInFlight [
	"An operation that holds the workbench target (Delete unused, a change of a setting) would refuse Stop all as busy: it is cancelled first, and waited for, at most the Stop all timeout."

	workbench workbenchOperationInFlight
		ifNotNil: [ :anOperation | 
			anOperation cancel.
			workbench environment waiter
				waitUntil: [ anOperation isEnded ]
				timeout: workbench settings stopAllTimeout ]
]

{ #category : 'running' }
GtLStopAll >> endAfter: anOperation [
	| aWaiter |
	aWaiter := workbench environment waiter.
	(aWaiter
		waitUntil: [ anOperation isEnded ]
		timeout: (self timeoutOf: anOperation plan))
		ifFalse: [ anOperation cancel.
			aWaiter
				waitUntil: [ anOperation isEnded ]
				timeout: workbench settings stopAllTimeout + workbench settings probeTimeout ].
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
		question: 'Which work sessions will Stop all shut down, which running operations will it cancel, and which of them lose work?';
		items: [ self liveWorkSessions ];
		column: 'Work session'
			text: [ :each | each title ]
			width: 180;
		column: 'Now'
			text: [ :each | each status printString ]
			width: 240;
		column: 'Stop all' text: [ :each | self planTextFor: each ]
]

{ #category : 'actions' }
GtLStopAll >> gtRunActionFor: anAction [
	<gtAction>
	self isPlan ifFalse: [ ^ anAction noAction ].
	^ anAction button
		icon: BrGlamorousVectorIcons play;
		label: 'Run';
		tooltip: 'Stop all as the plan shows: cancel the running operations, then shut down every live work session';
		id: #'run-stop-all';
		priority: 1;
		action: [ :aButton | 
			self runInBackground.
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
	theIds := (anOperation outputs
			at: anOperation plan steps size
			ifAbsent: [ nil ])
			ifNotNil: [ :theOutputs | theOutputs at: 'left' ifAbsent: [ nil ] ].
	theIds ifNil: [ ^ self liveWorkSessions ].
	^ workbench workSessions select: [ :each | theIds includes: each id ]
]

{ #category : 'accessing' }
GtLStopAll >> liveWorkSessions [
	^ self class liveWorkSessionsOf: workbench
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

	aWorkSession queue current
		ifNotNil: [ :anOperation | ^ 'cancels ' , anOperation label , ', then shuts it down' ].
	^ (self shutdownPlanOf: aWorkSession)
		in: [ :aPlan | 
			(aPlan losesWork ifTrue: [ 'loses work: ' ] ifFalse: [ '' ])
				, (', ' join: (aPlan steps collect: [ :each | each label ])) ]
]

{ #category : 'accessing' }
GtLStopAll >> refusalWithoutConfirmationOf: aWorkSession [
	isConfirmed ifTrue: [ ^ nil ].
	aWorkSession queue current ifNotNil: [ ^ nil ].
	^ (self shutdownPlanOf: aWorkSession) refusalWithoutConfirmation
]

{ #category : 'accessing' }
GtLStopAll >> request [
	^ Dictionary new
		at: 'confirmsChildren' put: isConfirmed;
		yourself
]

{ #category : 'running' }
GtLStopAll >> run [
	"Answers me once my operation ended. Stop all is never refused: while another Stop all runs, on the workbench target or beside an operation that holds it, I wait for that one. When it left work sessions running, such as those whose Shut down needed a confirmation it could not give, and I am confirmed, I then run my own pass (runOwnPass), so the quit stops what the workbench agent's Stop all left; otherwise I answer what it left. Each wait of my operation's steps is bounded, so its end comes within timeoutOf:; should it not, it is cancelled, and I wait for its end. An operation that failed (an error, not a refusal or a Shut down that could not run) is an error of the caller too: the quit policy shows it."

	| anOther |
	state := #running.
	anOther := workbench stopAllInFlight.
	anOther
		ifNotNil: [ self follow: anOther.
			(isConfirmed and: [ left notEmpty ]) ifFalse: [ ^ self ] ].
	^ self runOwnPass
]

{ #category : 'running' }
GtLStopAll >> runInBackground [
	"Its waits are bounded by the settings and never block the UI; a failure is noted in the monitor's errors."

	self runInBackgroundRequestedBy: 'actions menu'
]

{ #category : 'running' }
GtLStopAll >> runInBackgroundRequestedBy: aRequester [
	"As runInBackground; its operation records aRequester as who asked, since the background process does not see the caller's GtLOperationRequester."

	| aBlock aProcess |
	aBlock := [ [ GtLOperationRequester value: aRequester during: [ self run ] ]
			on: Error
			do: [ :anError | 
				state := #ended.
				workbench monitor noteError: 'Stop all: ' , anError messageText asString ] ].
	state := #running.
	aProcess := workbench environment scheduler
			newProcessFor: aBlock
			named: 'GtL Stop all'
			priority: workbench settings backgroundPriority.
	aProcess ifNil: [ aBlock value ] ifNotNil: [ aProcess resume ]
]

{ #category : 'running' }
GtLStopAll >> runOwnPass [
	"My operation on the workbench target. Should another Stop all have taken it meanwhile, I follow that one."

	| anOther |
	self cancelWorkbenchOperationInFlight.
	operation := workbench submitWorkbenchPlan: self plan.
	operation isRefused
		ifTrue: [ anOther := workbench stopAllInFlight.
			anOther ifNotNil: [ ^ self follow: anOther ] ].
	^ self endAfter: operation
]

{ #category : 'initialization' }
GtLStopAll >> setWorkbench: aWorkbench [
	workbench := aWorkbench.
	left := #().
	isConfirmed := true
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
