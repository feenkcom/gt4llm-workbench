"
I am the operations submitted on one work session: their history, and the bookkeeping of a submit before and after the workbench's runner judges it.

A work session runs one changing operation at a time. {{gtMethod:GtLWorkSessionSubmissions>>#submit:confirmed:}} adds a new operation to my history and passes it, with the digest its caller confirmed (nil when no person did), to the runner ({{gtMethod:GtLOperationRunner>>#submitOperation:confirmed:}}), which prepares it and judges it in the order {{gtClass:GtLOperationAdmission}} gives. A refused operation answers its reason and names its rule, and a refusal never sticks: the same kind can be asked again once the reason is gone. A refused Create leaves no row. A refusal made before the submit, as a prompt to an image whose kind takes none, also names its rule ({{gtMethod:GtLWorkSessionSubmissions>>#refuse:because:by:}}).

An operation is submitted once: a second submit is answered by a refused record of its own (already submitted), and the first runs ({{gtMethod:GtLWorkSessionSubmissions>>#resubmissionOf:}}). A submitter terminated before its operation was admitted leaves it refused, never pending ({{gtMethod:GtLWorkSessionSubmissions>>#curtailedSubmitOf:}}). Cancel and probes do not go through me. My Operations view lists my history, the latest operations first ({{gtMethod:GtLWorkSessionSubmissions>>#gtOperationsFor:}}).
"
Class {
	#name : 'GtLWorkSessionSubmissions',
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
GtLWorkSessionSubmissions class >> workSession: aWorkSession [
	^ self new setWorkSession: aWorkSession
]

{ #category : 'accessing' }
GtLWorkSessionSubmissions >> admittedCount [
	"How many operations were admitted since the submissions began; the history keeps only the last ones."

	^ admittedCount ifNil: [ 0 ]
]

{ #category : 'accessing' }
GtLWorkSessionSubmissions >> current [
	"The operation that holds my work session, as the runner of the workbench admitted it, from its admission until its end is released."

	^ workSession workbench operationEnvironment runner holderOf: workSession operationTarget id
]

{ #category : 'submitting' }
GtLWorkSessionSubmissions >> curtailedSubmitOf: anOperation [
	"Its submitter was terminated before the runner admitted it (while the admission's unlocked rules were asked), or the runner rolled it back: it is refused by no rule, so no operation stays pending in my history and a wait for it ends. An admitted one is the runner's to end (GtLOperationRunner>>#curtailedSubmitOf:). Runs while a terminated process unwinds: an error here is dropped."

	[ (anOperation isPending
		and: [ (anOperation environment runner operationAt: anOperation id) isNil ])
		ifTrue: [ workSession id ifNil: [ anOperation target unregister ].
			self
				refuse: anOperation
				because: 'the submitting process was terminated before the operation was admitted'
				by: nil ] ] on: Error do: [ :anError | anError return: nil ]
]

{ #category : 'private' }
GtLWorkSessionSubmissions >> forgetOldOperations [
	"Only operations that ended are forgotten, the oldest first; a forgotten one lets go of the stack of its failure."

	[ history size > self historyLimit and: [ history first isEnded ] ]
		whileTrue: [ history removeFirst forgetFailureContext ]
]

{ #category : 'gt-extensions' }
GtLWorkSessionSubmissions >> gtOperationsFor: aView [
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
GtLWorkSessionSubmissions >> history [
	^ history
]

{ #category : 'accessing' }
GtLWorkSessionSubmissions >> historyLimit [
	^ historyLimit ifNil: [ 100 ]
]

{ #category : 'accessing' }
GtLWorkSessionSubmissions >> historyLimit: aNumber [
	historyLimit := aNumber
]

{ #category : 'testing' }
GtLWorkSessionSubmissions >> isNew: anOperation [
	^ anOperation isPending and: [ (history identityIncludes: anOperation) not ]
]

{ #category : 'accessing' }
GtLWorkSessionSubmissions >> lastOperation [
	^ history ifEmpty: [ nil ] ifNotEmpty: [ history last ]
]

{ #category : 'submitting' }
GtLWorkSessionSubmissions >> refuse: anOperation because: aReason by: aRuleOrNil [
	"A refusal decided before the runner, by the admission's rule it stands for: a caller's own reason (no agent to prompt: kind state), or, by no rule, a submitter terminated before the runner admitted the operation (curtailedSubmitOf:). It is journaled, told and kept in my history."

	self remember: anOperation.
	anOperation
		endRefused: aReason
		by: aRuleOrNil
		journaled: true.
	^ anOperation
]

{ #category : 'private' }
GtLWorkSessionSubmissions >> remember: anOperation [
	mutex
		critical: [ (history identityIncludes: anOperation)
				ifFalse: [ history add: anOperation.
					self forgetOldOperations ] ]
]

{ #category : 'submitting' }
GtLWorkSessionSubmissions >> resubmissionOf: anOperation [
	"anOperation was submitted through me before, or another submitter is submitting it now: the answer is a refused record of its own (GtLOperation>>#resubmissionRefusedBy:asked:), asked before the runner, which my history keeps."

	| aRecord |
	aRecord := anOperation
			resubmissionRefusedBy: 'already submitted: ' , anOperation summary
			asked: #beforeSubmit.
	self remember: aRecord.
	aRecord endRefusalJournaled: false.
	^ aRecord
]

{ #category : 'initialization' }
GtLWorkSessionSubmissions >> setWorkSession: aWorkSession [
	workSession := aWorkSession.
	history := OrderedCollection new.
	admittedCount := 0.
	mutex := Mutex new
]

{ #category : 'submitting' }
GtLWorkSessionSubmissions >> submit: anOperation confirmed: aDigestOrNil [
	"Passes anOperation to the runner of the workbench, which prepares it (its steps are planned once: GtLWorkSessionOperation>>#prepareToSubmit) and admits it or refuses it with its admission's rules in their order (GtLOperationAdmission, with the workbench's rules: GtLWorkbench>>#admissionRules); aDigestOrNil is the digest of the plan a person confirmed (GtLPlan>>#digest), nil when no person confirmed it. One submit of an operation wins: a second submit through me, also while the first still plans its steps, is refused at once by a refused record of its own (resubmissionOf:). An operation the runner judged before, not through me, is refused by the runner's record. My history keeps both. The target of a work session that Create makes enters the operation environment at its submit, unless it is not admitted, and leaves it with its row when the Create leaves none, also when an image start stopped it. A submitter terminated before the runner admitted the operation leaves it refused (curtailedSubmitOf:). Answers the operation, or the refused record."

	| aClaim anAnswer isRegisteredHere |
	aClaim := mutex
			critical: [ (history identityIncludes: anOperation)
					ifTrue: [ #submittedAlready ]
					ifFalse: [ anOperation isPending
							ifTrue: [ history add: anOperation.
								self forgetOldOperations.
								#new ]
							ifFalse: [ #judged ] ] ].
	aClaim = #submittedAlready ifTrue: [ ^ self resubmissionOf: anOperation ].
	isRegisteredHere := aClaim = #new and: [ anOperation target isRegistered not ].
	[ isRegisteredHere ifTrue: [ anOperation target register ].
	anAnswer := anOperation environment runner
			submitOperation: anOperation
			confirmed: aDigestOrNil ]
		ifCurtailed: [ self curtailedSubmitOf: anOperation ].
	anAnswer == anOperation
		ifFalse: [ self remember: anAnswer.
			^ anAnswer ].
	anOperation hasBegunStartedLine
		ifFalse: [ isRegisteredHere ifTrue: [ anOperation target unregister ].
			^ anOperation ].
	workSession isPersisted
		ifFalse: [ anOperation whenEnded: [ :anEnded | workSession forgetTheRowLeftBy: anEnded ] ].
	mutex critical: [ admittedCount := (admittedCount ifNil: [ 0 ]) + 1 ].
	workSession announceAspect: #status.
	^ anOperation
]
