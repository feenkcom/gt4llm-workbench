"
I am the operations submitted on one work session, and the gate they pass before the workbench's runner admits them.

A work session runs one changing operation at a time. {{gtMethod:GtLOperationQueue>>#submit:}} plans the operation's steps first, so its started line journals the whole plan, then asks my gate in this order: a deleted work session, another operation that holds the work session (""busy with …""), the workbench's own admission (the lease, {{gtClass:GtLWorkbenchLease}}: only one workbench image may change a root; a workbench being disabled), then the kind's gate of states and conditions. The runner ({{gtClass:GtLOperationRunner}}) then checks again inside its mutex: one operation per work session, a stale plan, the capacity of running images. A refused operation answers its reason, and a refusal never sticks: the same kind can be asked again once the reason is gone.

What I am given is confirmed by its caller; a caller that cannot confirm (an MCP tool, a script without a person) goes through {{gtMethod:GtLWorkSession>>#submitWithoutConfirmation:}}, which refuses a plan that deletes or loses work. An operation submitted twice is refused the second time. Cancel and probes do not go through me. My Operations view lists my history, the latest operations first ({{gtMethod:GtLOperationQueue>>#gtOperationsFor:}}).
"
Class {
	#name : 'GtLOperationQueue',
	#superclass : 'Object',
	#instVars : [
		'workSession',
		'history',
		'mutex',
		'admittedCount',
		'historyLimit'
	],
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'instance creation' }
GtLOperationQueue class >> workSession: aWorkSession [
	^ self new setWorkSession: aWorkSession
]

{ #category : 'accessing' }
GtLOperationQueue >> admittedCount [
	"How many operations were admitted since the queue began; the history keeps only the last ones."

	^ admittedCount ifNil: [ 0 ]
]

{ #category : 'accessing' }
GtLOperationQueue >> current [
	"The operation that holds my work session, as the runner of the workbench admitted it, from its admission until its end is released."

	^ workSession workbench operationEnvironment runner holderOf: workSession operationTarget id
]

{ #category : 'submitting' }
GtLOperationQueue >> curtailedSubmitOf: anOperation [
	"Its submitter was terminated before the runner admitted it (in the gate), or the runner rolled it back: it is refused, so no operation stays pending in my history and a wait for it ends. An admitted one is the runner's to end (GtLOperationRunner>>#curtailedSubmitOf:). Runs while a terminated process unwinds: an error here is dropped."

	[ (anOperation isPending
		and: [ (anOperation environment runner operationAt: anOperation id) isNil ])
		ifTrue: [ workSession id ifNil: [ anOperation target unregister ].
			self
				refuse: anOperation
				because: 'the submitting process was terminated before the operation was admitted' ] ]
		on: Error
		do: [ :anError | anError return: nil ]

]

{ #category : 'private' }
GtLOperationQueue >> forgetOldOperations [
	"Only operations that ended are forgotten, the oldest first; a forgotten one lets go of the stack of its failure."

	[ history size > self historyLimit and: [ history first isEnded ] ]
		whileTrue: [ history removeFirst forgetFailureContext ]
]

{ #category : 'gt-extensions' }
GtLOperationQueue >> gtOperationsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Operations';
		priority: 10;
		question: 'Which operations were submitted to this work session and how did each end?';
		items: [ history reversed ];
		column: 'Operation'
			text: [ :each | each label ]
			width: 140;
		column: 'State'
			text: [ :each | each state ]
			width: 80;
		column: 'Summary' text: [ :each | each summary ]
]

{ #category : 'accessing' }
GtLOperationQueue >> history [
	^ history
]

{ #category : 'accessing' }
GtLOperationQueue >> historyLimit [
	^ historyLimit ifNil: [ 100 ]
]

{ #category : 'accessing' }
GtLOperationQueue >> historyLimit: aNumber [
	historyLimit := aNumber
]

{ #category : 'testing' }
GtLOperationQueue >> isNew: anOperation [
	^ anOperation isPending and: [ (history identityIncludes: anOperation) not ]
]

{ #category : 'accessing' }
GtLOperationQueue >> lastOperation [
	^ history ifEmpty: [ nil ] ifNotEmpty: [ history last ]
]

{ #category : 'private' }
GtLOperationQueue >> refusalReasonFor: anOperation gate: aRefusalReasonBlock [
	"My gate, asked before the runner (submit:gate:), in this order: a deleted work session, busy (another operation holds my work session), the workbench's admission (the lease, the quit policy), then aRefusalReasonBlock (the kind's state gate). The runner checks again in its mutex that no other operation holds my work session, that the plan is not stale and that the capacity has a place. A read-only plan is never busy."

	| aWorkbench |
	workSession isBeingDeleted ifTrue: [ ^ workSession deletedReason ].
	anOperation isReadOnly
		ifFalse: [ self current
				ifNotNil: [ :aCurrent | aCurrent == anOperation ifFalse: [ ^ 'busy with ' , aCurrent label ] ].
			anOperation planEpochAtSubmit ].
	aWorkbench := workSession workbench.
	^ (aWorkbench admissionRefusalReasonFor: anOperation)
		ifNil: [ aRefusalReasonBlock value ]
]

{ #category : 'private' }
GtLOperationQueue >> refuse: anOperation because: aReason [
	"A refusal of my own, without the runner: a resubmission, or one by my gate."

	anOperation refuse: aReason.
	anOperation
		journalRefusal;
		announceRefused;
		tellEndObservers.
	workSession announceAspect: #operation.
	^ anOperation
]

{ #category : 'private' }
GtLOperationQueue >> resubmissionOf: anOperation [
	^ (GtLWorkSessionOperation
		kindKey: anOperation kindKey
		workSession: workSession)
		requestedBy: GtLOperationRequester value;
		yourself
]

{ #category : 'initialization' }
GtLOperationQueue >> setWorkSession: aWorkSession [
	workSession := aWorkSession.
	history := OrderedCollection new.
	admittedCount := 0.
	mutex := Mutex new
]

{ #category : 'submitting' }
GtLOperationQueue >> submit: anOperation [
	^ self
		submit: anOperation
		gate: [ anOperation gateRefusalIn: workSession status ]
]

{ #category : 'submitting' }
GtLOperationQueue >> submit: anOperation gate: aRefusalReasonBlock [
	"Confirmed by its own plan: a caller of my work session's API confirms what it submits; one that cannot confirm submits through submitWithoutConfirmation:, which refuses a plan that needs a confirmation first."

	^ self
		submit: anOperation
		gate: aRefusalReasonBlock
		confirmedBy: [ anOperation plan digest ]
]

{ #category : 'submitting' }
GtLOperationQueue >> submit: anOperation gate: aRefusalReasonBlock confirmedBy: aDigestBlock [
	"A new operation only: a resubmission is refused as a record of its own. The operation's steps are planned first (prepareToSubmit), so its started line has its whole plan. Then my gate (refusalReasonFor:gate:, with aRefusalReasonBlock last) unless its plan is refused already or its target cannot be restored, which the runner says; then the runner of the workbench admits the operation or refuses it, under its curtail guard and in its lock order: its planner's refusal and, in its mutex, one operation at a time, a plan that no later operation outdated, a workbench image that holds the lease, and the capacity (an image start reserves its place there). The target of a work session that Create still makes is in the operation environment from its submit, unless it is refused, and leaves it with its row when the Create leaves none, also when an image start stopped it. A submitter terminated before the runner admitted the operation (in the gate) leaves it refused (curtailedSubmitOf:). The runner confirms the plan with the digest aDigestBlock answers once the steps are planned (nil: not confirmed). Answers the operation."

	| isNew aResubmission aGateRefusal |
	mutex
		critical: [ isNew := self isNew: anOperation.
			isNew
				ifTrue: [ history add: anOperation ]
				ifFalse: [ history add: (aResubmission := self resubmissionOf: anOperation) ].
			self forgetOldOperations ].
	isNew
		ifFalse: [ ^ self
				refuse: aResubmission
				because: 'already submitted: ' , anOperation summary ].
	[ workSession id ifNil: [ anOperation target register ].
	anOperation prepareToSubmit.
	(anOperation plan refusal isNil
		and: [ anOperation target ensureRestored isNil ])
		ifTrue: [ aGateRefusal := [ self refusalReasonFor: anOperation gate: aRefusalReasonBlock ]
					on: Error
					do: [ :anError | anError return: 'its facts could not be read: ' , anError messageText ] ].
	aGateRefusal
		ifNil: [ anOperation environment runner
				submitOperation: anOperation
				confirmed: aDigestBlock value ]
		ifNotNil: [ :aReason | self refuse: anOperation because: aReason ] ]
		ifCurtailed: [ self curtailedSubmitOf: anOperation ].
	anOperation isRefused
		ifTrue: [ workSession id ifNil: [ anOperation target unregister ].
			workSession announceAspect: #operation.
			^ anOperation ].
	workSession isPersisted
		ifFalse: [ anOperation whenEnded: [ :anEnded | workSession forgetTheRowLeftBy: anEnded ] ].
	mutex critical: [ admittedCount := (admittedCount ifNil: [ 0 ]) + 1 ].
	workSession announceAspect: #status.
	^ anOperation
]
