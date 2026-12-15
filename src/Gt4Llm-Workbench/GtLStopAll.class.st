"
I am Stop all of a workbench, the one behaviour behind every entry point (the quit policy, the UI, the MCP tool): I cancel the operations in flight, shut down every work session with a live image or agent (a second pass covers those whose cancelled operation ended late), and answer what is left: the work sessions still busy or alive on fresh facts. Every wait is bounded by a timeout of the settings; the monitor probes in its own processes.
"
Class {
	#name : 'GtLStopAll',
	#superclass : 'Object',
	#instVars : [
		'workbench',
		'operations',
		'left',
		'state',
		'isConfirmed'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLStopAll class >> workbench: aWorkbench [
	^ self new setWorkbench: aWorkbench
]

{ #category : 'initialization' }
GtLStopAll >> beWithoutConfirmation [
	"For a caller that cannot confirm, such as the manager agent: a work session whose shutdown needs confirmation is left running, with the refusal saying what it would lose."

	isConfirmed := false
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

{ #category : 'testing' }
GtLStopAll >> isPlan [
	^ state isNil
]

{ #category : 'accessing' }
GtLStopAll >> left [
	"The work sessions still busy, or with a live image or agent, after the run."

	^ left
]

{ #category : 'accessing' }
GtLStopAll >> liveWorkSessions [
	^ workbench workSessions
		select: [ :each | each queue current notNil or: [ each status allows: #shutdown ] ]
]

{ #category : 'accessing' }
GtLStopAll >> operations [
	^ operations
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

{ #category : 'running' }
GtLStopAll >> probe [
	workbench monitor probeAllInBackground.
	workbench environment waiter
		waitUntil: [ workbench monitor hasProbesInFlight not ]
		timeout: workbench settings probeTimeout
]

{ #category : 'accessing' }
GtLStopAll >> refusalWithoutConfirmationOf: aWorkSession [
	isConfirmed ifTrue: [ ^ nil ].
	aWorkSession queue current ifNotNil: [ ^ nil ].
	^ (self shutdownPlanOf: aWorkSession) refusalWithoutConfirmation
]

{ #category : 'running' }
GtLStopAll >> run [
	| theTargets |
	state := #running.
	theTargets := self liveWorkSessions.
	theTargets
		do: [ :each | each queue current ifNotNil: [ :anOperation | anOperation cancel ] ].
	2
		timesRepeat: [ self waitUntilIdle: theTargets.
			self probe.
			self shutDownIdleLiveWorkSessions ].
	self probe.
	left := self liveWorkSessions.
	state := #ended.
	^ self
]

{ #category : 'running' }
GtLStopAll >> runInBackground [
	"Its waits are bounded by the settings and never block the UI; a failure is noted in the monitor's errors."

	| aBlock aProcess |
	aBlock := [ [ GtLOperationRequester value: 'actions menu' during: [ self run ] ]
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

{ #category : 'initialization' }
GtLStopAll >> setWorkbench: aWorkbench [
	workbench := aWorkbench.
	operations := OrderedCollection new.
	left := #().
	isConfirmed := true
]

{ #category : 'running' }
GtLStopAll >> shutDownIdleLiveWorkSessions [
	| theOperations |
	theOperations := (workbench workSessions
			select: [ :each | 
				each queue current isNil
					and: [ (each status allows: #shutdown) and: [ (self wasRefused: each) not ] ] ])
			collect: [ :each | self shutdown: each ].
	operations addAll: theOperations.
	workbench environment waiter
		waitUntil: [ theOperations allSatisfy: [ :each | each isEnded ] ]
		timeout: workbench settings stopAllTimeout
]

{ #category : 'running' }
GtLStopAll >> shutdown: aWorkSession [
	^ isConfirmed
		ifTrue: [ aWorkSession shutdown ]
		ifFalse: [ aWorkSession shutdownWithoutConfirmation ]
]

{ #category : 'accessing' }
GtLStopAll >> shutdownPlanOf: aWorkSession [
	^ (GtLWorkSessionAction
		kind: (workbench registry kindAt: #shutdown)
		workSession: aWorkSession) plan
]

{ #category : 'running' }
GtLStopAll >> waitUntilIdle: theWorkSessions [
	workbench environment waiter
		waitUntil: [ theWorkSessions allSatisfy: [ :each | each queue current isNil ] ]
		timeout: workbench settings stopAllTimeout
]

{ #category : 'testing' }
GtLStopAll >> wasRefused: aWorkSession [
	^ operations
		anySatisfy: [ :each | each workSession == aWorkSession and: [ each isRefused ] ]
]
