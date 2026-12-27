"
I am what one operation will do: a list of typed steps, made by a planner, shown, then run as I am.

A {{gtClass:GtLPlanner}} makes me from a request and the facts of a target ({{gtMethod:GtLPlanner>>#planFor:on:}}), and planning changes nothing. My steps ({{gtClass:GtLPlanStep}}) hold actions ({{gtClass:GtLAction}}), which are data: the plan shown is the plan that runs, my record ({{gtMethod:GtLPlan>>#asRecord}}) is journaled with my operation, and a plan read back is the same plan. I am submitted to the runner ({{gtMethod:GtLOperationRunner>>#submit:}}), which makes and runs my {{gtClass:GtLOperation}} at most once: my id ({{gtMethod:GtLPlan>>#id}}) is unique across restarts, and a plan submitted again is refused as already submitted.

The runner refuses me as stale, and says why, when:
- an operation was admitted or ended on my target since my epoch ({{gtMethod:GtLPlan>>#epoch}}), the count of those operations when I was made;
- a fact of my basis ({{gtMethod:GtLPlan>>#basis}}), the facts my planner read with their values ({{gtClass:GtLFacts}}), reads differently now; the refusal names the fact.

A plan that loses work or is destructive runs only when the caller confirms my digest, which says what I do without my id ({{gtMethod:GtLPlan>>#needsConfirmation}}, {{gtMethod:GtLPlan>>#digest}}). An action whose host intent the host has not built refuses me when it is added ({{gtMethod:GtLPlan>>#add:}}) to a plan that has a host, as every plan a planner makes has, so the preview says why before anything runs. A read-only plan ({{gtMethod:GtLPlan>>#beReadOnly}}) holds no resource of its target and counts in no epoch, so it makes no other plan stale. A repair names the operation it repairs ({{gtMethod:GtLPlan>>#repairs}}).
"
Class {
	#name : 'GtLPlan',
	#superclass : 'Object',
	#instVars : [
		'id',
		'kindKey',
		'label',
		'targetId',
		'request',
		'basis',
		'epoch',
		'steps',
		'refusal',
		'counts',
		'repairs',
		'destructive',
		'journalsInParent',
		'planner',
		'runsEveryStep',
		'readOnly',
		'host'
	],
	#category : 'Gt4Llm-Operations-Plans',
	#package : 'Gt4Llm-Operations',
	#tag : 'Plans'
}

{ #category : 'instance creation' }
GtLPlan class >> fromRecord: aDictionary [
	^ self new
		id: (aDictionary at: 'id');
		kindKey: (aDictionary at: 'kind');
		label: (aDictionary at: 'label');
		targetId: (aDictionary at: 'target');
		request: (aDictionary at: 'request');
		basis: (aDictionary at: 'basis');
		epoch: (aDictionary at: 'epoch');
		refusal: (aDictionary at: 'refusal');
		counts: (aDictionary at: 'counts' ifAbsent: [ nil ]);
		repairs: (aDictionary at: 'repairs' ifAbsent: [ nil ]);
		destructive: (aDictionary at: 'destructive' ifAbsent: [ false ]);
		journalsInParent: (aDictionary at: 'journal' ifAbsent: [ nil ]) = 'parent';
		runsEveryStep: (aDictionary at: 'everyStep' ifAbsent: [ false ]);
		readOnly: (aDictionary at: 'readOnly' ifAbsent: [ false ]);
		setSteps: ((aDictionary at: 'steps') collect: [ :each | GtLPlanStep fromRecord: each ])
				asOrderedCollection;
		yourself
]

{ #category : 'adding' }
GtLPlan >> add: anAction [
	"Adds anAction as my next step. An output reference names an earlier step of this plan: a value that crosses operations is a fact (persisted by the operation that made it, read into the basis of the next plan), never a reference. When my host has not built the intent the action needs, I am refused with the host's reason (the first such), so the preview says why before anything runs."

	| aStep |
	aStep := GtLPlanStep index: self steps size + 1 action: anAction.
	anAction referencedSteps
		do: [ :each | 
			each < aStep index
				ifFalse: [ ^ self
						error: 'step ' , aStep index printString , ' reads the output of step '
								, each printString
								, ': an output reference names an earlier step of the same plan' ] ].
	self steps add: aStep.
	(refusal isNil and: [ host notNil ])
		ifTrue: [ refusal := anAction refusalOn: host ].
	^ aStep
]

{ #category : 'converting' }
GtLPlan >> asRecord [
	"A read-only plan says so; any other has no readOnly key, so its record is as it was before read-only plans."

	| aRecord |
	aRecord := OrderedDictionary new
			at: 'id' put: id;
			at: 'kind' put: kindKey;
			at: 'label' put: label;
			at: 'target' put: targetId;
			at: 'request' put: request;
			at: 'basis' put: basis;
			at: 'epoch' put: epoch;
			at: 'refusal' put: refusal;
			at: 'counts' put: counts;
			at: 'repairs' put: repairs;
			at: 'destructive' put: self isDestructive;
			at: 'journal'
				put: (self journalsInParent ifTrue: [ 'parent' ] ifFalse: [ 'target' ]);
			at: 'everyStep' put: self runsEveryStep;
			at: 'steps' put: (self steps collect: [ :each | each asRecord ]) asArray;
			yourself.
	self isReadOnly ifTrue: [ aRecord at: 'readOnly' put: true ].
	^ GtLJson canonical: aRecord
]

{ #category : 'accessing' }
GtLPlan >> basis [
	^ basis ifNil: [ Dictionary new ]
]

{ #category : 'accessing' }
GtLPlan >> basis: aDictionary [
	basis := aDictionary
]

{ #category : 'accessing' }
GtLPlan >> beDestructive [
	destructive := true
]

{ #category : 'accessing' }
GtLPlan >> beReadOnly [
	"A read-only plan (Debug, Open folder) is admitted without my target's resources and without the epoch rule, counts in no epoch, and its lines carry no epoch: it never makes another plan stale and is never stale."

	readOnly := true
]

{ #category : 'accessing' }
GtLPlan >> counts [
	"The name of the capacity I take a place of while I run (an image start counts in 'runningImages'), or nil."

	^ counts
]

{ #category : 'accessing' }
GtLPlan >> counts: aCapacityName [
	counts := aCapacityName
]

{ #category : 'accessing' }
GtLPlan >> destructive: aBoolean [
	destructive := aBoolean
]

{ #category : 'accessing' }
GtLPlan >> digest [
	"What I do, without my id: the user confirms this digest."

	| aRecord |
	aRecord := self asRecord.
	aRecord removeKey: 'id'.
	^ GtLJson digestOf: aRecord
]

{ #category : 'accessing' }
GtLPlan >> epoch [
	^ epoch
]

{ #category : 'accessing' }
GtLPlan >> epoch: anInteger [
	epoch := anInteger
]

{ #category : 'views' }
GtLPlan >> gtBasisFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Basis';
		question: 'Which facts did the planner read, with which values, so that a change of one makes the plan stale?';
		priority: 20;
		items: [ self basis associations asSortedCollection: [ :a :b | a key <= b key ] ];
		column: 'Fact read by the planner' text: [ :each | each key ];
		column: 'Value when planned' text: [ :each | GtLOperation displayTextOf: each value ]
]

{ #category : 'views' }
GtLPlan >> gtRecordFor: aView [
	<gtView>
	^ aView textEditor
		title: 'Record';
		question: 'What is persisted of this plan?';
		priority: 30;
		text: [ STONJSON toStringPretty: self asRecord ]
]

{ #category : 'views' }
GtLPlan >> gtStepsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Steps';
		question: 'Which steps will this plan run, in which role, and which of them loses work?';
		priority: 10;
		items: [ self steps ];
		column: '#' text: [ :each | each index ] width: 30;
		column: 'Step' text: [ :each | each label ];
		column: 'Role' text: [ :each | each role ] width: 100;
		column: 'Type' text: [ :each | each action asRecord at: 'type' ] width: 160;
		column: 'Loses' text: [ :each | each losesWork ifNil: [ '' ] ];
		send: [ :each | each action ]
]

{ #category : 'accessing' }
GtLPlan >> host [
	"The host my planner planned for (GtLPlanner>>#planFor:on:), which refuses a step whose intent it has not built (add:); nil for a plan read back or made by hand."

	^ host
]

{ #category : 'accessing' }
GtLPlan >> host: aHost [
	host := aHost
]

{ #category : 'accessing' }
GtLPlan >> id [
	^ id
]

{ #category : 'accessing' }
GtLPlan >> id: aString [
	id := aString
]

{ #category : 'accessing' }
GtLPlan >> isDestructive [
	^ destructive ifNil: [ false ]
]

{ #category : 'testing' }
GtLPlan >> isReadOnly [
	^ readOnly == true
]

{ #category : 'testing' }
GtLPlan >> isSerialisable [
	^ self steps allSatisfy: [ :each | each action isSerialisable ]
]

{ #category : 'accessing' }
GtLPlan >> journalsInParent [
	"Whether my operation journals in the target's parent journal: a plan that creates or deletes the target's folder (Create, Delete, the trash sweep), whose own journal cannot hold its lines."

	^ journalsInParent ifNil: [ false ]
]

{ #category : 'accessing' }
GtLPlan >> journalsInParent: aBoolean [
	journalsInParent := aBoolean
]

{ #category : 'accessing' }
GtLPlan >> kindKey [
	^ kindKey
]

{ #category : 'accessing' }
GtLPlan >> kindKey: aString [
	kindKey := aString
]

{ #category : 'accessing' }
GtLPlan >> label [
	^ label
]

{ #category : 'accessing' }
GtLPlan >> label: aString [
	label := aString
]

{ #category : 'accessing' }
GtLPlan >> labels [
	^ (self steps collect: [ :each | each label ]) asArray
]

{ #category : 'testing' }
GtLPlan >> needsConfirmation [
	"Rule 22: a step that loses work, or a destructive kind (Kill, Delete, Delete with the agent folder)."

	^ self isDestructive or: [ self steps anySatisfy: [ :each | each losesWork notNil ] ]
]

{ #category : 'accessing' }
GtLPlan >> planner [
	^ planner
]

{ #category : 'accessing' }
GtLPlan >> planner: aPlanner [
	planner := aPlanner
]

{ #category : 'printing' }
GtLPlan >> printOn: aStream [
	aStream nextPutAll: 'Plan '; nextPutAll: (label ifNil: [ '?' ]); nextPutAll: ' ('; nextPutAll: (id ifNil: [ '?' ]); nextPut: $)
]

{ #category : 'accessing' }
GtLPlan >> readOnly: aBoolean [
	readOnly := aBoolean
]

{ #category : 'testing' }
GtLPlan >> recordsUndo [
	"An Undo records no undo of its own: its steps are undos, and an undo of an undo would re-apply the change."

	^ self runsUndo not
]

{ #category : 'accessing' }
GtLPlan >> refusal [
	^ refusal
]

{ #category : 'accessing' }
GtLPlan >> refusal: aStringOrNil [
	refusal := aStringOrNil
]

{ #category : 'accessing' }
GtLPlan >> refusalWithoutConfirmation [
	"For a caller that cannot confirm, such as an agent through MCP: why the plan needs a confirmation, or nil."

	| theLosing |
	self needsConfirmation ifFalse: [ ^ nil ].
	theLosing := self steps select: [ :each | each losesWork notNil ].
	theLosing ifEmpty: [ ^ label , ' needs a confirmation: it is destructive' ].
	^ label , ' needs a confirmation: '
		, ('; ' join: (theLosing collect: [ :each | each label , ' ' , each losesWork ]))
]

{ #category : 'accessing' }
GtLPlan >> repairs [
	"The id of the operation I repair (Undo, Plan again, Retry, Accept as is), or nil: always an operation that is not a repair itself. Once I ended done, it is repaired."

	^ repairs
]

{ #category : 'accessing' }
GtLPlan >> repairs: anOperationId [
	repairs := anOperationId
]

{ #category : 'accessing' }
GtLPlan >> request [
	^ request ifNil: [ Dictionary new ]
]

{ #category : 'accessing' }
GtLPlan >> request: aDictionary [
	request := aDictionary
]

{ #category : 'accessing' }
GtLPlan >> runsEveryStep [
	"An Undo runs every undo step, whatever an earlier one did, and fails when one of them failed (what failed stays pending)."

	^ runsEveryStep ifNil: [ false ]
]

{ #category : 'accessing' }
GtLPlan >> runsEveryStep: aBoolean [
	runsEveryStep := aBoolean
]

{ #category : 'testing' }
GtLPlan >> runsUndo [
	"Whether my steps run recorded undos (an Undo's steps each name the undo they run)."

	^ self steps anySatisfy: [ :each | each undoes notNil ]
]

{ #category : 'private' }
GtLPlan >> setSteps: aCollection [
	steps := aCollection
]

{ #category : 'accessing' }
GtLPlan >> steps [
	^ steps ifNil: [ steps := OrderedCollection new ]
]

{ #category : 'accessing' }
GtLPlan >> targetId [
	^ targetId
]

{ #category : 'accessing' }
GtLPlan >> targetId: aString [
	targetId := aString
]

{ #category : 'accessing' }
GtLPlan >> types [
	^ (self steps collect: [ :each | each action asRecord at: 'type' ]) asArray
]
