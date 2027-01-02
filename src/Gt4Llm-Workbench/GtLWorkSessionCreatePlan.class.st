"
I am the Create of a work session request, made to be inspected before it runs.

I hold the Create operation built from the request, with its plan and steps, and the problems the request had when I was made.

A script or a user sees exactly what Create will do before it does it ({{gtMethod:GtLWorkSessionRequest>>#createPlan}} makes me): my Plan and Steps views show the operation's steps, my Spec view the spec the new work session will persist, and my Problems view what keeps it from running (the request's problems, a step the host refuses, a request changed since). {{gtMethod:GtLWorkSessionCreatePlan>>#run}} submits that very operation through the workbench, as the New session form's Create does, and the runner judges it as any other plan. When the request changed after I was made, Run refuses me as stale, and a second Run is refused. A request with problems refuses me at once with the reason Create gives ({{gtMethod:GtLWorkSessionCreatePlan>>#setRequest:operation:}}): I offer no Run, as launchWorkSession refuses such a request.
"
Class {
	#name : 'GtLWorkSessionCreatePlan',
	#superclass : 'Object',
	#instVars : [
		'request',
		'operation',
		'requestDigest',
		'problems'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLWorkSessionCreatePlan class >> request: aRequest [
	^ self new setRequest: aRequest operation: aRequest preview
]

{ #category : 'instance creation' }
GtLWorkSessionCreatePlan class >> request: aRequest operation: aCreateOperation [
	^ self new setRequest: aRequest operation: aCreateOperation
]

{ #category : 'actions' }
GtLWorkSessionCreatePlan >> gtInspectOperationActionFor: anAction [
	<gtAction>
	^ anAction button
		icon: BrGlamorousVectorIcons inspect;
		tooltip: 'Inspect the Create operation this plan runs';
		id: #'inspect-create-operation';
		priority: 2;
		action: [ :aButton | aButton phlow spawnObject: operation ]
]

{ #category : 'views' }
GtLWorkSessionCreatePlan >> gtPlanFor: aView [
	<gtView>
	^ aView forward
		title: 'Plan';
		priority: 10;
		question: 'Which steps will Create run, in which order, which only check, and after which one is a work session left behind?';
		object: [ operation ];
		view: #gtPlanFor:
]

{ #category : 'views' }
GtLWorkSessionCreatePlan >> gtProblemsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Problems';
		priority: 25;
		question: 'What kept this Create from running when the plan was built, and did the request change since?';
		items: [ self problems ];
		column: 'Source'
			text: [ :each | each source ]
			width: 180;
		column: 'Problem' text: [ :each | each text ]
]

{ #category : 'actions' }
GtLWorkSessionCreatePlan >> gtRunActionFor: anAction [
	<gtAction>
	operation isPlan ifFalse: [ ^ anAction noAction ].
	^ anAction button
		icon: BrGlamorousVectorIcons play;
		label: 'Run';
		tooltip: 'Create the work session: submit the operation shown, as it is, and open the work session';
		id: #'run-create-plan';
		priority: 1;
		action: [ :aButton | 
			| anOperation |
			anOperation := self run.
			aButton phlow
				spawnObject: (anOperation isRefused ifTrue: [ anOperation ] ifFalse: [ self workSession ]) ]
]

{ #category : 'views' }
GtLWorkSessionCreatePlan >> gtSpecFor: aView [
	<gtView>
	^ aView forward
		title: 'Spec';
		priority: 20;
		question: 'Which spec will the new work session persist?';
		object: [ self plannedSpec ];
		view: #gtJsonFor:
]

{ #category : 'views' }
GtLWorkSessionCreatePlan >> gtStepsFor: aView [
	<gtView>
	^ aView forward
		title: 'Steps';
		priority: 15;
		question: 'How far is each step of this Create, once it runs?';
		object: [ operation ];
		view: #gtStepsFor:
]

{ #category : 'testing' }
GtLWorkSessionCreatePlan >> isStale [
	"The form and the plan share one request: an edit after the plan was built changes what Create would make."

	^ request planDigest ~= requestDigest
]

{ #category : 'accessing' }
GtLWorkSessionCreatePlan >> operation [
	^ operation
]

{ #category : 'accessing' }
GtLWorkSessionCreatePlan >> plannedSpec [
	"The spec Run persists: the one of the operation's work session, not the request's spec now."

	^ operation workSession spec
]

{ #category : 'printing' }
GtLWorkSessionCreatePlan >> printOn: aStream [
	aStream
		nextPutAll: 'Create ';
		nextPutAll: ((request title ifNil: [ '' ]) ifEmpty: [ 'an untitled session' ]);
		nextPutAll: ' (';
		print: operation steps size;
		nextPutAll: ' steps, ';
		nextPutAll: (operation isPlan ifTrue: [ 'not run' ] ifFalse: [ operation summary ]);
		nextPutAll: ')'
]

{ #category : 'accessing' }
GtLWorkSessionCreatePlan >> problems [
	"The problems of the request when this plan was built, the host's refusal of the plan (a step whose intent the host has not built), and whether the request changed since."

	| theProblems |
	theProblems := problems.
	operation plan refusal
		ifNotNil: [ :aReason | theProblems := theProblems , {GtLRequestProblem source: 'Host' text: aReason} ].
	^ self isStale
		ifTrue: [ theProblems , {GtLRequestProblem source: 'Plan' text: self staleReason} ]
		ifFalse: [ theProblems ]
]

{ #category : 'accessing' }
GtLWorkSessionCreatePlan >> request [
	^ request
]

{ #category : 'running' }
GtLWorkSessionCreatePlan >> run [
	"Refused as stale when the request changed after the plan: Run submits only what the plan shows."

	self isStale
		ifTrue: [ operation
				endRefused: self staleReason
				by: (operation admissionRuleNamed: GtLOperationAdmission planRefusalRuleName)
				journaled: false.
			^ operation ].
	^ GtLOperationRequester
		value: 'create plan'
		during: [ request workbench create: request previewed: operation ]
]

{ #category : 'initialization' }
GtLWorkSessionCreatePlan >> setRequest: aRequest operation: aCreateOperation [
	"A request with problems (GtLWorkSessionRequest>>#validate) is refused at once, with the reason the Run would give (GtLWorkbench>>#create:previewed:): the plan shows its steps, offers no Run, and says Create refused, as launchWorkSession does."

	request := aRequest.
	operation := aCreateOperation.
	requestDigest := aRequest planDigest.
	problems := aRequest validate.
	(problems notEmpty and: [ operation isRefused not ])
		ifTrue: [ operation
				endRefused: ('; ' join: (problems collect: [ :each | each text ]))
				by: (operation admissionRuleNamed: GtLOperationAdmission planRefusalRuleName)
				journaled: false ]
]

{ #category : 'accessing' }
GtLWorkSessionCreatePlan >> staleReason [
	^ 'stale: the request changed after this plan was built; inspect a new Create plan'
]

{ #category : 'accessing' }
GtLWorkSessionCreatePlan >> workSession [
	"The work session Create makes; it exists, complete, before Run."

	^ operation workSession
]
