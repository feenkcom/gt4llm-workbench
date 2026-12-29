"
I am the admission of the runner: the rules an operation must pass before it runs, asked in one fixed order.

A submit ({{gtMethod:GtLOperationRunner>>#submitOperation:confirmed:}}) goes:
1. the operation prepares ({{gtMethod:GtLOperation>>#prepareToSubmit}}); one whose steps could not be planned ends failed unless an unlocked rule refuses it first ({{gtMethod:GtLOperation>>#endFailedUnadmitted:}}), and is never journaled;
2. one attempt ({{gtClass:GtLAdmissionAttempt}}) asks the unlocked rules outside the runner's mutex, where slow facts may be read ({{gtMethod:GtLOperationAdmission>>#askUnlockedRulesOf:}});
3. inside the mutex it asks the locked rules, cheap and atomic with the admission ({{gtMethod:GtLOperationAdmission>>#askLockedRulesOf:}}), and the started line is journaled ({{gtMethod:GtLOperationRunner>>#admit:}});
4. after the mutex a refused operation ends ({{gtMethod:GtLOperation>>#endRefusalJournaled:}}) and an admitted one is scheduled.

The order is in {{gtMethod:GtLOperationAdmission>>#coreRules}}. {{gtMethod:GtLOperationAdmission>>#askedOrder}} and my Rules view ({{gtMethod:GtLOperationAdmission>>#gtRulesFor:}}) list each rule with its phase. A client's rules ({{gtMethod:GtLOperationAdmission>>#addRules:ofClient:}}, the workbench's in {{gtMethod:GtLWorkbench>>#admissionRules}}) go after busy and before plan refusal, so a busy target answers ""busy with …"" before any rule judges the plan. The first rule that refuses gives the reason; a rule whose facts cannot be read refuses with that reason.

Four rules answer one question, is the plan stale ({{gtMethod:GtLOperationAdmission class>>#stalePlanRuleNames}}, the Answers column of the Rules view): basis, unlocked, where the facts the plan was made from are read again; then, locked and atomic with the admission, tenure (made before this image restarted or took the lease again), epoch (another operation of the target ran since) and facts generation (a fact changed while the plan was judged). Each refuses with ""the plan is stale: …; show the plan again"".

One confirmation rule decides for every caller ({{gtMethod:GtLOperationAdmission>>#confirmationRefusalOf:}}): a plan that needs a confirmation ({{gtMethod:GtLPlan>>#needsConfirmation}}) runs when its submitter confirmed its digest, or when the planner of its kind allows it without one. A preview ({{gtMethod:GtLOperationAdmission>>#previewOf:}}) asks the unlocked rules except the confirmation, so a plan shown says why it would be refused.
"
Class {
	#name : 'GtLOperationAdmission',
	#superclass : 'Object',
	#instVars : [
		'runner',
		'rules'
	],
	#category : 'Gt4Llm-Operations-Running',
	#package : 'Gt4Llm-Operations',
	#tag : 'Running'
}

{ #category : 'rule names' }
GtLOperationAdmission class >> alreadySubmittedRuleName [
	^ 'already submitted'
]

{ #category : 'rule names' }
GtLOperationAdmission class >> busyRuleName [
	^ 'busy'
]

{ #category : 'rule names' }
GtLOperationAdmission class >> confirmationRuleName [
	^ 'confirmation'
]

{ #category : 'rule names' }
GtLOperationAdmission class >> planRefusalRuleName [
	^ 'plan refusal'
]

{ #category : 'instance creation' }
GtLOperationAdmission class >> runner: aRunner [
	^ self new setRunner: aRunner
]

{ #category : 'accessing' }
GtLOperationAdmission class >> stalePlanRuleNames [
	"The four rules that answer one question, is the plan stale, each from its own record of what changed: basis (a fact the plan was made from), tenure (the lease or the VM session), epoch (another operation of the target), facts generation (a fact while the plan was judged). Each refuses with 'the plan is stale: …; show the plan again'."

	^ #('basis' 'tenure' 'epoch' 'facts generation')
]

{ #category : 'rule names' }
GtLOperationAdmission class >> targetRuleName [
	^ 'target'
]

{ #category : 'rules' }
GtLOperationAdmission >> addRules: theRules ofClient: aName [
	"A client's unlocked rules, in their order, at the place the class comment's rule order gives them."

	| theOthers anIndex |
	theRules do: [ :each | each client: aName ].
	theOthers := rules reject: [ :each | theRules includes: each ].
	anIndex := theOthers
			findFirst: [ :each | each name = self class planRefusalRuleName ].
	rules := (theOthers first: anIndex - 1) asOrderedCollection
			, theRules asOrderedCollection , (theOthers allButFirst: anIndex - 1)
]

{ #category : 'rules - unlocked' }
GtLOperationAdmission >> alreadySubmittedRefusalOf: anAttempt [
	"A plan admitted already (also one read back from a journal), or an operation judged before (refused, or ended): the runner answers a refused record of its own for it."

	(runner operationAt: anAttempt plan id)
		ifNotNil: [ :anAdmitted | ^ 'already submitted: ' , anAdmitted summary ].
	anAttempt operation isPending
		ifFalse: [ ^ 'already submitted: ' , anAttempt operation summary ].
	^ nil
]

{ #category : 'private' }
GtLOperationAdmission >> ask: theRules of: anAttempt asked: aPhase [
	"The first of theRules that judges the operation and refuses anAttempt gives it its reason; a rule whose facts cannot be read refuses with why."

	theRules
		do: [ :each | 
			((each judges: anAttempt operation)
				ifTrue: [ [ each refusalOf: anAttempt ]
						on: Error
						do: [ :anError | anError return: 'its facts could not be read: ' , anError messageText ] ])
				ifNotNil: [ :aReason | 
					anAttempt
						refuse: aReason
						by: each
						asked: aPhase.
					^ anAttempt ] ].
	^ anAttempt
]

{ #category : 'judging' }
GtLOperationAdmission >> askLockedRulesOf: anAttempt [
	"In the runner's mutex: the locked rules read only slots and cached facts, take no other lock and wait for no process."

	^ self
		ask: (rules select: [ :each | each isAskedLocked ])
		of: anAttempt
		asked: #locked
]

{ #category : 'judging' }
GtLOperationAdmission >> askUnlockedRulesOf: anAttempt [
	"Outside the runner's mutex, in my order: the first unlocked rule that refuses gives anAttempt its reason. Answers anAttempt."

	^ self
		ask: (rules select: [ :each | each isAskedUnlocked ])
		of: anAttempt
		asked: #unlocked
]

{ #category : 'accessing' }
GtLOperationAdmission >> askedOrder [
	"Each rule with the phase it is asked in (#unlocked, then #locked), in the order the runner asks them: a rule asked in both phases is twice in it."

	^ ((rules select: [ :each | each isAskedUnlocked ])
		collect: [ :each | each -> #unlocked ]) asArray
		, ((rules select: [ :each | each isAskedLocked ])
				collect: [ :each | each -> #locked ]) asArray
]

{ #category : 'rules - unlocked' }
GtLOperationAdmission >> basisRefusalOf: anAttempt [
	^ (anAttempt facts differencesFrom: anAttempt plan basis)
		ifEmpty: [ nil ]
		ifNotEmpty: [ :theDifferences | 'the plan is stale: ' , ('; ' join: theDifferences) , '; show the plan again' ]
]

{ #category : 'rules - unlocked' }
GtLOperationAdmission >> busyRefusalOf: anAttempt [
	anAttempt plan isReadOnly ifTrue: [ ^ nil ].
	^ (runner holderOf: anAttempt target id)
		ifNotNil: [ :aHolder | 'busy with ' , aHolder label ]
]

{ #category : 'rules - unlocked' }
GtLOperationAdmission >> confirmationRefusalOf: anAttempt [
	"The one confirmation rule: a plan that is destructive or loses work (GtLPlan>>#needsConfirmation) runs when its submitter confirmed this very plan (its digest), or when its planner allows it without a confirmation."

	anAttempt plan needsConfirmation ifFalse: [ ^ nil ].
	anAttempt isConfirmed ifTrue: [ ^ nil ].
	^ self refusalWithoutConfirmationOf: anAttempt operation
]

{ #category : 'rules' }
GtLOperationAdmission >> coreRules [
	"The core's rules in their order. The unlocked ones are asked first, then the locked ones; already submitted and busy are asked in both phases."

	^ OrderedCollection new
		add: (GtLAdmissionRule
				named: self class targetRuleName
				phase: #unlocked
				question: 'Does this image have the target, and could its journals be read back, so the operations they started are known (a plan runs at most once, also after a restart)?'
				check: [ :anAttempt | self targetRefusalOf: anAttempt ]);
		add: (GtLAdmissionRule
				named: self class alreadySubmittedRuleName
				phase: #both
				question: 'Was this plan, or this very operation, submitted before? Asked again first in the runner''s mutex, for two submitters of one plan.'
				check: [ :anAttempt | self alreadySubmittedRefusalOf: anAttempt ]);
		add: (GtLAdmissionRule
				named: self class busyRuleName
				phase: #both
				question: 'Does another operation hold the target? A read-only plan is never busy. Asked before the rules that judge the plan, and again in the runner''s mutex, atomic with the admission.'
				check: [ :anAttempt | self busyRefusalOf: anAttempt ]);
		add: (GtLAdmissionRule
				named: self class planRefusalRuleName
				phase: #unlocked
				question: 'Was the plan refused when it was made, or does its planner refuse its request now, from fresh facts?'
				check: [ :anAttempt | self planRefusalOf: anAttempt ]);
		add: (GtLAdmissionRule
				named: 'repair rule'
				phase: #unlocked
				question: 'For a repair (Undo, Plan again, Retry, Accept as is): may its operation still be repaired?'
				check: [ :anAttempt | self repairRefusalOf: anAttempt ]);
		add: (GtLAdmissionRule
				named: 'basis'
				phase: #unlocked
				question: 'Did a fact the plan was made from change since?'
				check: [ :anAttempt | self basisRefusalOf: anAttempt ]);
		add: (GtLAdmissionRule
				named: self class confirmationRuleName
				phase: #unlocked
				question: 'Does the plan need a confirmation (destructive, or a step loses work), and did its submitter confirm this very plan (its digest)? Its planner may allow it without one.'
				check: [ :anAttempt | self confirmationRefusalOf: anAttempt ]);
		add: (GtLAdmissionRule
				named: 'lease'
				phase: #locked
				question: 'Does this image hold the lease, as last noted, so it may run operations?'
				check: [ :anAttempt | self leaseRefusalOf: anAttempt ]);
		add: (GtLAdmissionRule
				named: 'restored'
				phase: #locked
				question: 'Are the journals of the target read back since the lease holder last changed?'
				check: [ :anAttempt | self restoredRefusalOf: anAttempt ]);
		add: (GtLAdmissionRule
				named: 'running elsewhere'
				phase: #locked
				question: 'Does an operation of the target run in another image, or can that not be told yet?'
				check: [ :anAttempt | self runningElsewhereRefusalOf: anAttempt ]);
		add: (GtLAdmissionRule
				named: 'tenure'
				phase: #locked
				question: 'Was the plan made in the current lease tenure (not before a restart, nor before another image held the lease)?'
				check: [ :anAttempt | self tenureRefusalOf: anAttempt ]);
		add: (GtLAdmissionRule
				named: 'epoch'
				phase: #locked
				question: 'Did another operation of the target run since the plan was made?'
				check: [ :anAttempt | self epochRefusalOf: anAttempt ]);
		add: (GtLAdmissionRule
				named: 'facts generation'
				phase: #locked
				question: 'Did a fact of the target change while the plan was judged?'
				check: [ :anAttempt | self factsGenerationRefusalOf: anAttempt ]);
		add: (GtLAdmissionRule
				named: 'running limit'
				phase: #locked
				question: 'Is there a place in the running limit the plan counts in?'
				check: [ :anAttempt | self runningLimitRefusalOf: anAttempt ]);
		yourself
]

{ #category : 'rules - locked' }
GtLOperationAdmission >> epochRefusalOf: anAttempt [
	| aPlan aTarget |
	aPlan := anAttempt plan.
	aPlan isReadOnly ifTrue: [ ^ nil ].
	aTarget := anAttempt target.
	^ aPlan epoch < aTarget knownEpoch
		ifTrue: [ 'the plan is stale: ' , aTarget epochNote
				, ' ran after it was shown; show the plan again' ]
		ifFalse: [ nil ]
]

{ #category : 'rules - locked' }
GtLOperationAdmission >> factsGenerationRefusalOf: anAttempt [
	| aGeneration aTarget |
	anAttempt plan isReadOnly ifTrue: [ ^ nil ].
	aGeneration := anAttempt factsGeneration.
	aTarget := anAttempt target.
	^ (aGeneration notNil and: [ aGeneration ~= aTarget factsGeneration ])
		ifTrue: [ 'the plan is stale: ' , (aTarget factsChangedSince: aGeneration)
				, ' changed while it was judged; show the plan again' ]
		ifFalse: [ nil ]
]

{ #category : 'views' }
GtLOperationAdmission >> gtRulesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Rules';
		priority: 10;
		question: 'Which rules does an operation pass before it runs, in which order, when is each asked, which of them say that the plan is stale, and who added it?';
		items: [ rules asArray ];
		column: '#'
			text: [ :each | (rules indexOf: each) printString ]
			width: 30;
		column: 'Rule'
			text: [ :each | each name ]
			width: 140;
		column: 'Asked'
			text: [ :each | each askedText ]
			width: 150;
		column: 'Answers'
			text: [ :each | (self isStalePlanRule: each) ifTrue: [ 'is the plan stale?' ] ifFalse: [ '' ] ]
			width: 120;
		column: 'From'
			text: [ :each | each fromText ]
			width: 80;
		column: 'Question' text: [ :each | each question ]
]

{ #category : 'testing' }
GtLOperationAdmission >> isAlreadySubmitted: anAttempt [
	"Whether the rule already submitted refused anAttempt."

	^ anAttempt refusingRule notNil
		and: [ anAttempt refusingRule name = self class alreadySubmittedRuleName ]
]

{ #category : 'testing' }
GtLOperationAdmission >> isStalePlanRule: aRule [
	^ self class stalePlanRuleNames includes: aRule name
]

{ #category : 'rules - locked' }
GtLOperationAdmission >> leaseRefusalOf: anAttempt [
	| anEnvironment |
	anEnvironment := runner environment.
	^ anEnvironment holdsLease
		ifTrue: [ nil ]
		ifFalse: [ 'only the lease holder runs operations, and '
				, anEnvironment lease holderVmSession , ' holds the lease' ]
]

{ #category : 'rules - unlocked' }
GtLOperationAdmission >> planRefusalOf: anAttempt [
	| aPlan aPlanner |
	aPlan := anAttempt plan.
	aPlan refusal ifNotNil: [ :aRefusal | ^ aRefusal ].
	aPlanner := (self plannerOf: aPlan)
			ifNil: [ ^ 'no planner reads the kind ' , aPlan kindKey printString , ' in this image' ].
	^ aPlanner refusalOf: aPlan request from: anAttempt facts
]

{ #category : 'private' }
GtLOperationAdmission >> plannerOf: aPlan [
	^ aPlan planner ifNil: [ runner environment plannerAt: aPlan kindKey ]
]

{ #category : 'judging' }
GtLOperationAdmission >> previewOf: anOperation [
	"What a plan shown before it runs is refused by now: an attempt asked the unlocked rules except the confirmation (Run confirms the plan shown). Not refused, Run would get to the runner's mutex."

	^ self
		ask: (rules
				select: [ :each | each isAskedUnlocked and: [ each name ~= self class confirmationRuleName ] ])
		of: (GtLAdmissionAttempt operation: anOperation confirmed: nil)
		asked: #unlocked
]

{ #category : 'judging' }
GtLOperationAdmission >> refusalWithoutConfirmationOf: anOperation [
	"Why anOperation may not run unless a person confirms its plan, or nil: as the planner of its kind says (GtLPlanner>>#refusalWithoutConfirmationOf:), else as its plan says (GtLPlan>>#refusalWithoutConfirmation)."

	^ ((runner environment plannerAt: anOperation plan kindKey)
		ifNil: [ anOperation plan planner ])
		ifNil: [ anOperation plan refusalWithoutConfirmation ]
		ifNotNil: [ :aPlanner | aPlanner refusalWithoutConfirmationOf: anOperation ]
]

{ #category : 'rules' }
GtLOperationAdmission >> remove: aRule [
	rules := rules copyWithout: aRule
]

{ #category : 'rules - unlocked' }
GtLOperationAdmission >> repairRefusalOf: anAttempt [
	"The one repair rule (GtLOperationRunner>>#repairRefusalOf:on:), and for a repair that does not run the pending undo, that the operation owns no process that still runs."

	| aPlan |
	aPlan := anAttempt plan.
	aPlan repairs ifNil: [ ^ nil ].
	(runner repairRefusalOf: aPlan repairs on: anAttempt target)
		ifNotNil: [ :aRefusal | ^ aRefusal ].
	aPlan runsUndo ifTrue: [ ^ nil ].
	^ runner ownedProcessRefusalOf: aPlan repairs on: anAttempt target
]

{ #category : 'rules - locked' }
GtLOperationAdmission >> restoredRefusalOf: anAttempt [
	^ anAttempt target isRestored
		ifTrue: [ nil ]
		ifFalse: [ 'the journals of ' , anAttempt target id
				, ' are read again, since the lease holder changed: show the plan again' ]
]

{ #category : 'accessing' }
GtLOperationAdmission >> ruleNamed: aName [
	^ rules detect: [ :each | each name = aName ] ifNone: [ nil ]
]

{ #category : 'accessing' }
GtLOperationAdmission >> rules [
	^ rules asArray
]

{ #category : 'rules - locked' }
GtLOperationAdmission >> runningElsewhereRefusalOf: anAttempt [
	^ anAttempt target runningElsewhere
		ifNotNil: [ :anOther | 
			'cannot tell whether ' , anOther label , ' still runs in another image ('
				, anOther id , '): the lease holder is not known yet' ]
]

{ #category : 'rules - locked' }
GtLOperationAdmission >> runningLimitRefusalOf: anAttempt [
	| aPlan |
	aPlan := anAttempt plan.
	aPlan isReadOnly ifTrue: [ ^ nil ].
	^ aPlan runningLimitName
		ifNotNil: [ :aName | 
			(runner environment runningLimitAt: aName)
				ifNil: [ 'no running limit ' , aName printString , ' in this image' ]
				ifNotNil: [ :aRunningLimit | aRunningLimit refusalFor: aPlan ] ]
]

{ #category : 'initialization' }
GtLOperationAdmission >> setRunner: aRunner [
	runner := aRunner.
	rules := self coreRules
]

{ #category : 'rules - unlocked' }
GtLOperationAdmission >> targetRefusalOf: anAttempt [
	"An operation whose target this image does not have is refused before it is made into an attempt (GtLOperationRunner>>#submit:confirmed:requester:cause:parent:), by this rule."

	^ anAttempt target
		ifNil: [ 'there is no target ' , anAttempt plan targetId printString
				, ' in this image: it was removed (as a deleted work session is), or never made here' ]
		ifNotNil: [ :aTarget | aTarget ensureRestored ]
]

{ #category : 'rules - locked' }
GtLOperationAdmission >> tenureRefusalOf: anAttempt [
	anAttempt plan isReadOnly ifTrue: [ ^ nil ].
	^ (runner environment ids isOfMyTenure: anAttempt plan id)
		ifTrue: [ nil ]
		ifFalse: [ 'the plan is stale: since it was made, this image restarted or took the lease again (another image may have held it meanwhile); show the plan again' ]
]
