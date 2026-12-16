"
I admit one mutating operation of a work session at a time. I check the gate when an operation is submitted and answer refused operations with their reason; Cancel and Probe are not queued.
"
Class {
	#name : 'GtLOperationQueue',
	#superclass : 'Object',
	#instVars : [
		'workSession',
		'current',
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

	^ admittedCount ifNil: [ admittedCount := self admittedOperations size ]
]

{ #category : 'accessing' }
GtLOperationQueue >> admittedOperations [
	^ history reject: [ :each | each isRefused ]
]

{ #category : 'accessing' }
GtLOperationQueue >> current [
	^ current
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

{ #category : 'running' }
GtLOperationQueue >> operationEnded: anOperation [
	mutex critical: [ current == anOperation ifTrue: [ current := nil ] ]
]

{ #category : 'private' }
GtLOperationQueue >> refusalReasonFor: anOperation gate: aRefusalReasonBlock [
	| aWorkbench |
	workSession isBeingDeleted ifTrue: [ ^ workSession deletedReason ].
	current ifNotNil: [ ^ 'busy with ' , current label ].
	(self stalenessOf: anOperation) ifNotNil: [ :aReason | ^ aReason ].
	aWorkbench := workSession workbench.
	^ (aWorkbench admissionRefusalReasonFor: anOperation)
		ifNil: [ aRefusalReasonBlock value
				ifNil: [ aWorkbench capacityRefusalFor: anOperation ] ]
]

{ #category : 'private' }
GtLOperationQueue >> refuse: anOperation because: aReason [
	anOperation refuse: aReason.
	anOperation journalRefused.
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

{ #category : 'private' }
GtLOperationQueue >> stalenessOf: anOperation [
	"A plan is built from the facts the operations admitted before it left; one admitted since may have changed them."

	anOperation plannedAfter ifNil: [ ^ nil ].
	self admittedCount = anOperation plannedAfter ifTrue: [ ^ nil ].
	^ 'the plan is stale: ' , self admittedOperations last label
		, ' ran after it was shown; show the plan again'
]

{ #category : 'submitting' }
GtLOperationQueue >> submit: anOperation [
	^ self
		submit: anOperation
		gate: [ workSession status refusalReasonFor: anOperation kindKey ]
]

{ #category : 'submitting' }
GtLOperationQueue >> submit: anOperation gate: aRefusalReasonBlock [
	"Admission, under the queue's mutex: a new operation only (a resubmission is refused as a record of its own), one at a time, a plan that no later operation outdated, a manager that holds the lease, the gate, then the capacity (an image start reserves its place here)."

	| anAdmitted aReason aCount |
	mutex
		critical: [ aCount := self admittedCount.
			(self isNew: anOperation)
				ifTrue: [ anAdmitted := anOperation.
					aReason := self refusalReasonFor: anOperation gate: aRefusalReasonBlock ]
				ifFalse: [ anAdmitted := self resubmissionOf: anOperation.
					aReason := 'already submitted: ' , anOperation summary ].
			history add: anAdmitted.
			aReason
				ifNil: [ admittedCount := aCount + 1.
					current := anAdmitted ].
			self forgetOldOperations ].
	aReason ifNotNil: [ ^ self refuse: anAdmitted because: aReason ].
	workSession announceAspect: #status.
	workSession workbench environment scheduler schedule: anAdmitted.
	^ anAdmitted
]
