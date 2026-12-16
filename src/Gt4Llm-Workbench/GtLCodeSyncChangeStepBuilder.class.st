"
I build the steps of Change workbench code for a stopped work session: a guard asks the chosen code sync, with what the manager knows of the image's code, the question validation asks at Create (GtLCodeSync>>problemsWith:), then the descriptor is written with it. The next start runs with it.
"
Class {
	#name : 'GtLCodeSyncChangeStepBuilder',
	#superclass : 'GtLOperationStepBuilder',
	#instVars : [
		'codeSync'
	],
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'instance creation' }
GtLCodeSyncChangeStepBuilder class >> workSession: aWorkSession codeSync: aCodeSync [
	^ (self workSession: aWorkSession)
		setCodeSync: aCodeSync;
		yourself
]

{ #category : 'building' }
GtLCodeSyncChangeStepBuilder >> addStepsTo: anOperation [
	(anOperation
		addStep: 'Check the workbench code'
		do: [ :aStep | 
			codeSync ifNil: [ self error: 'no workbench code chosen' ].
			(codeSync problemsWith: workSession sessionImageCode)
				ifNotEmpty: [ :theProblems | self error: theProblems first ].
			aStep message: (codeSync outcomeFor: workSession sessionImageCode) ])
		beGuard: 'refuses what Create would refuse for the image''s code as the manager knows it; nothing is changed yet'.
	(anOperation
		addStep: 'Write session.json'
		do: [ :aStep | 
			workSession changeCodeSyncTo: codeSync.
			aStep message: codeSync label ])
		intent: 'writes the code sync into the descriptor; the next start runs with it'
]

{ #category : 'accessing' }
GtLCodeSyncChangeStepBuilder >> label [
	^ 'Workbench code change'
]

{ #category : 'initialization' }
GtLCodeSyncChangeStepBuilder >> setCodeSync: aCodeSync [
	codeSync := aCodeSync
]
