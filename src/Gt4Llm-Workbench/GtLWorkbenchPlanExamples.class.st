"
I am the examples of plans read before they run: every kind's steps say what they do, guards and commit points are marked, and what a preview or a confirmation showed is the operation that runs.
"
Class {
	#name : 'GtLWorkbenchPlanExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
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
	self assert: (aPreview steps at: 2) isCommitPoint.
	self
		assert: ((aPreview steps at: 2) planText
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
		assert: ((aPlan steps detect: #isCommitPoint) intent includesSubstring: 'journal closes').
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
	<gtLRequirement: 'agent-workbench/rule-14 every step of Stop image, Kill image, Shut down, Stop agent, Start MCP server, Gather and Sync changes has an intent; after the agent stopped, so has every step of a launch (New conversation, Continue the conversation)'>
	| aWorkSession |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self
		assert: (self
				stepsWithoutIntentOf: #(#stopImage #killImage #shutdown #stopAgent #startMcpServer #gatherChanges #syncChanges)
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
		assert: (aWorkSession environment processRunner processesOfKind: #image) notEmpty.
	^ aPlan
]

{ #category : 'support' }
GtLWorkbenchPlanExamples >> planOf: aKey in: aWorkSession [
	^ (aWorkSession actions detect: [ :each | each key = aKey ]) plan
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
