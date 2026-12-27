"
I test that the plan of an operation can be read before it runs, and that the plan shown is the one that runs.

A menu, the form or a script shows a kind's plan (its Plan view) before Run. The examples plan the kinds of a work session of a memory workbench with fakes and cover:
- every step of every kind of a stopped and of a running work session says what it does, its intent ({{gtMethod:GtLWorkbenchPlanExamples>>#everyStepOfAStoppedSessionsKindsSaysWhatItDoes}})
- the plans of Start image, Stop image, Create and Delete mark their guard and commit point ({{gtMethod:GtLWorkbenchPlanExamples>>#startAndStopImageMarkTheirGuardAndCommitPoint}})
- the plan of Kill image says what is lost ({{gtMethod:GtLWorkbenchPlanExamples>>#killImagePlanSaysWhatIsLost}})
- the two Deletes say what each does with the agent folder ({{gtMethod:GtLWorkbenchPlanExamples>>#deletePlansSayWhatEachKindDoesWithTheAgentFolder}})
- what Create's preview or form showed is the operation that is submitted, not another one ({{gtMethod:GtLWorkbenchPlanExamples>>#createSubmitsThePreviewedOperation}})
- the Steps view's Check now asks the typed steps of composite kinds and of an added MCP server again ({{gtMethod:GtLWorkbenchPlanExamples>>#typedStepsOfTheCompositeKindsAnswerCheckNow}})

{{gtExample:GtLWorkbenchPlanExamples>>#killImagePlanSaysWhatIsLost|codeExpanded=false|previewExpanded=true|previewHeight=250}}
"
Class {
	#name : 'GtLWorkbenchPlanExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Operations',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Operations'
}

{ #category : 'examples' }
GtLWorkbenchPlanExamples >> createFormSubmitsWhatItPreviewed [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-5 agent-workbench/request-3.8 Create in the form submits the operation whose steps (with their intents) the form showed, asked by the create form'>
	| aWorkbench aScripterExamples aScripter aForm aPreviewed |
	aScripterExamples := GtLWorkbenchScripterExamples new.
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aScripter := aScripterExamples
			scripterOn: (GtInspectorTool forObject: aWorkbench newRequest)
			model: aWorkbench.
	aForm := aScripterExamples formIn: aScripter.
	aPreviewed := aForm previewed.
	self assert: aPreviewed notNil.
	self assert: (aPreviewed steps first planText includesSubstring: 'guard').
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Create';
				id: #create ].
	aScripter pulseUntilReady.
	self assert: aWorkbench workSessions size equals: 1.
	self assert: aWorkbench workSessions first queue lastOperation == aPreviewed.
	self assert: aPreviewed requestedBy equals: 'create form'.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchPlanExamples >> createPreviewMarksItsGuardAndCommitPoint [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 agent-workbench/client-14.2 the form preview of Create shows the port check as a guard and the folder creation as the commit point'>
	| aPreview |
	aPreview := GtLWorkbenchExamples new request preview.
	self assert: aPreview steps first label equals: 'Check the requested ports'.
	self assert: aPreview steps first isGuard.
	self assert: (aPreview steps at: 2) label equals: 'Choose the session name'.
	self assert: (aPreview steps at: 3) isCommitPoint.
	self
		assert: ((aPreview steps at: 3) planText
				beginsWith: 'Create session folder — commit point: ').
	^ aPreview
]

{ #category : 'examples' }
GtLWorkbenchPlanExamples >> createSubmitsThePreviewedOperation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-5 create:previewed: submits the operation the preview showed (its steps built once), not a new one'>
	| aRequest aPreview anOperation |
	aRequest := GtLWorkbenchExamples new request.
	aPreview := aRequest preview.
	anOperation := aRequest workbench create: aRequest previewed: aPreview.
	self assert: anOperation == aPreview.
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: (aRequest workbench workSessions collect: [ :each | each ]) asArray
		equals: {aPreview workSession}.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchPlanExamples >> deletePlanMarksItsGuardAndCommitPoint [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 the plan of Delete says which step only checks and after which step the work session is gone, before it runs'>
	| aPlan |
	aPlan := GtLWorkbenchActionsExamples new aPlanIsBuiltButNotSubmitted.
	self assert: aPlan steps first isGuard.
	self
		assert: (aPlan steps detect: #isCommitPoint) label
		equals: 'Move the folder to trash'.
	self
		assert: ((aPlan steps detect: #isCommitPoint) intent
				includesSubstring: 'its journal is never written again').
	self assert: (aPlan steps select: #isCommitPoint) size equals: 1.
	^ aPlan
]

{ #category : 'examples' }
GtLWorkbenchPlanExamples >> deletePlansSayWhatEachKindDoesWithTheAgentFolder [
	"The plan of Delete keeps the workbench's agent folder with its backups; the plan of Delete with agent folder deletes it. Each names the folder."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 the plan''s agent-folder intent names what this kind does for this folder'>
	| aWorkSession theIntents |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	theIntents := #(#delete #deleteWithAgentFolder)
			collect: [ :aKey | 
				((self planOf: aKey in: aWorkSession) steps
					detect: [ :each | each label = 'Agent folder' ]) planText ].
	self
		assert: (theIntents first
				includesSubstring: 'keeps the agent folder ' , aWorkSession agentFolder directory fullName).
	self
		assert: (theIntents last
				includesSubstring: 'deletes the agent folder ' , aWorkSession agentFolder directory fullName).
	^ theIntents
]

{ #category : 'examples' }
GtLWorkbenchPlanExamples >> everyStepOfARunningSessionsKindsSaysWhatItDoes [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 every step of Stop image, Stop without saving, Kill image, Shut down, Stop agent and Start MCP server has an intent; after the agent stopped, so has every step of a launch (New conversation, Continue the conversation)'>
	| aWorkSession |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self
		assert: (self
				stepsWithoutIntentOf: #(#stopImage #stopImageWithoutSaving #killImage #shutdown #stopAgent #startMcpServer)
				in: aWorkSession) asArray
		equals: #().
	self assert: aWorkSession stopAgent isDone.
	self
		assert: (self stepsWithoutIntentOf: #(#launchAgent #resumeAgent) in: aWorkSession)
				asArray
		equals: #().
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchPlanExamples >> everyStepOfAStoppedSessionsKindsSaysWhatItDoes [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 every step of Start image, Refresh image, Update image, Delete and Delete with agent folder has an intent, read before it runs'>
	| aWorkSession |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	self
		assert: (self
				stepsWithoutIntentOf: #(#startImage #refreshImage #updateImage #delete #deleteWithAgentFolder)
				in: aWorkSession) asArray
		equals: #().
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchPlanExamples >> killImagePlanSaysWhatIsLost [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 the plan of Kill image, shown before it runs, marks the kill as the commit point and says what is lost'>
	| aWorkSession aPlan |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aPlan := self planOf: #killImage in: aWorkSession.
	self assert: aPlan steps first isCommitPoint.
	self assert: (aPlan steps first intent includesSubstring: 'only changes Epicea had not written yet are lost').
	self
		assert: (aWorkSession environment host processes processesOfKind: #image) notEmpty.
	^ aPlan
]

{ #category : 'support' }
GtLWorkbenchPlanExamples >> planOf: aKey in: aWorkSession [
	^ (aWorkSession menuItems detect: [ :each | each key = aKey ]) plan
]

{ #category : 'examples' }
GtLWorkbenchPlanExamples >> planViewNumberColumnFitsTwoDigits [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-25 a plan of ten steps or more shows its step numbers whole in the Plan view; at width 30 the numbers 10 to 17 were cut to one digit and a bracket'>
	| aPlan aColumn |
	aPlan := GtLWorkbenchExamples new request preview.
	self assert: aPlan steps size >= 10.
	aColumn := (aPlan gtPlanFor: GtPhlowView empty) columns first.
	self assert: aColumn title asString equals: '#'.
	self assert: aColumn cellWidth width >= 40.
	^ aPlan
]

{ #category : 'examples' }
GtLWorkbenchPlanExamples >> startAndStopImageMarkTheirGuardAndCommitPoint [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 agent-workbench/rule-6 agent-workbench/rule-13 Start image checks first (guard) and is committed when its control channel is verified; Stop image is committed when the image saves itself and quits'>
	| aStart aStop |
	aStart := self
			planOf: #startImage
			in: GtLWorkbenchExamples new stoppedWorkSession.
	self assert: aStart steps first isGuard.
	self
		assert: ((aStart steps select: [ :each | each isCommitPoint ])
				collect: [ :each | each label ]) asArray
		equals: #('Connect control channel').
	aStop := self
			planOf: #stopImage
			in: GtLWorkbenchExamples new createdWorkSession.
	self
		assert: ((aStop steps select: [ :each | each isCommitPoint ])
				collect: [ :each | each label ]) asArray
		equals: #('Save and quit image').
	self
		assert: ((aStop steps detect: [ :each | each isCommitPoint ]) planText
				includesSubstring: 'saves itself').
	^ aStart
]

{ #category : 'support' }
GtLWorkbenchPlanExamples >> stepsWithoutIntentOf: theKeys in: aWorkSession [
	^ theKeys
		flatCollect: [ :aKey | 
			| aPlan |
			aPlan := self planOf: aKey in: aWorkSession.
			self
				assert: aPlan isRefused not
				description: [ aKey , ': ' , aPlan refusalReason asString ].
			(aPlan steps reject: [ :each | each intent notNil ])
				collect: [ :each | aKey , ': ' , each label ] ]
]

{ #category : 'examples' }
GtLWorkbenchPlanExamples >> typedStepsOfAnAddedMcpServerAnswerCheckNow [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.8 the Steps view asks the typed steps of another MCP server again now: the service is in the spec and bound, so adding and starting it would change nothing'>
	| aWorkSession anOperation theChecks |
	aWorkSession := GtLWorkbenchExamples new startedSecondMcpServer.
	anOperation := aWorkSession queue lastOperation.
	self assert: anOperation kindKey equals: #startMcpServer.
	theChecks := anOperation stepRuns
			collect: [ :each | each planStep action class jsonType -> (anOperation checkNowOf: each) ].
	self
		assert: (theChecks collect: [ :each | each key ]) asArray
		equals: #('image.checkCode' 'session.addMcpService' 'session.startAddedService').
	self assert: (theChecks allSatisfy: [ :each | each value notNil ]).
	self
		assert: (theChecks second value isSatisfied and: [ theChecks third value isSatisfied ]).
	self
		assert: theChecks third value reason
		equals: 'mcp-2 is bound on 8302 already'.
	^ theChecks
]

{ #category : 'examples' }
GtLWorkbenchPlanExamples >> typedStepsOfTheCompositeKindsAnswerCheckNow [
	"Create, Change agent image code and Shut down plan typed steps only; the Steps view asks again now the checks of those that have one. Once each operation ended done, the session is named and has its folder, session.json holds the new code policy, and no image is left to save."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 the Steps view asks the typed steps of the composite kinds again now'>
	| theChecks aCreate aChange aShutdown aStopped |
	theChecks := [ :anOperation | 
		self assert: anOperation isDone description: [ anOperation summary ].
		self
			assert: (anOperation stepRuns
					noneSatisfy: [ :each | each planStep action class = GtLBlockAction ]).
		(anOperation stepRuns select: [ :each | each planStep action hasCheck ])
			collect: [ :each | each planStep action class jsonType -> (anOperation checkNowOf: each) ] ].
	aCreate := theChecks
			value: (GtLWorkbenchExamples new createdWorkSession operations
					detect: [ :each | each kindKey = #create ]).
	self
		assert: ((aCreate first: 2) collect: [ :each | each key -> each value isSatisfied ])
				asArray
		equals: {'session.chooseName' -> true.
				'session.createFolder' -> true}.
	aStopped := (GtLWorkbenchCodePolicyExamples new createWith: #own imageCode: nil)
			workSession.
	aChange := theChecks
			value: (aStopped submitOperation: #changeCodePolicy with: GtLNewerCodePolicy new).
	self
		assert: (aChange collect: [ :each | each key -> each value isSatisfied ]) asArray
		equals: {'session.changeCodePolicy' -> true}.
	aShutdown := theChecks
			value: (GtLWorkbenchExamples new createdWorkSession submitOperation: #shutdown).
	self
		assert: (aShutdown collect: [ :each | each key ]) asArray
		equals: #('agent.stop' 'image.saveAndQuit' 'image.waitForExit').
	self
		assert: (aShutdown detect: [ :each | each key = 'image.saveAndQuit' ]) value isSatisfied.
	^ {aCreate.
		aChange.
		aShutdown}
]
