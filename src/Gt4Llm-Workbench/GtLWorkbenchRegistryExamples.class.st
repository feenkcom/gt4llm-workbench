"
I am the examples of the operation registry: each workbench has one registry of kinds, declared by pragma; a kind owns its states, its conditions, its builder and its arguments, and the status, the gates, the toolbar and the queue all read that registry.
"
Class {
	#name : 'GtLWorkbenchRegistryExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'examples' }
GtLWorkbenchRegistryExamples >> aClientKindIsGatedOfferedAndRuns [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-4 a kind added to the workbench''s registry is gated by the status, offered by the toolbar and runs, because all of them read that one registry'>
	| aWorkSession anOperation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkSession workbench registry add: self snapshotKind.
	self assert: (aWorkSession status allows: #snapshotDaemon).
	self
		assert: (aWorkSession toolbarActions anySatisfy: [ :each | each key = #snapshotDaemon ]).
	anOperation := aWorkSession submitOperation: #snapshotDaemon.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: anOperation steps first message equals: 'snapshot of session-0001'.
	self
		assert: (GtLOperationRegistry default kindAt: #snapshotDaemon ifAbsent: [ nil ]) isNil.
	^ anOperation
]

{ #category : 'examples - client kind' }
GtLWorkbenchRegistryExamples >> aClientKindLoadedAfterTheWorkbenchExistsIsOffered [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-4 a kind that a client package adds after the workbench exists is gated, offered and run by that workbench without building a new one, and is gone once the client removes it'>
	| aWorkSession aRegistry anOperation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aRegistry := aWorkSession workbench registry.
	self assert: (aRegistry kindAt: #daemonSnapshot ifAbsent: [ nil ]) isNil.
	self assert: (aRegistry kindAt: #create) == (aRegistry kindAt: #create).
	[ GtLOperationKind class
		compileSilently: self clientKindSource
		classified: 'examples - client kind'.
	self assert: (aWorkSession status allows: #daemonSnapshot).
	self
		assert: (aWorkSession toolbarActions anySatisfy: [ :each | each key = #daemonSnapshot ]).
	anOperation := aWorkSession submitOperation: #daemonSnapshot.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: anOperation steps first message equals: 'snapshot of session-0001' ]
		ensure: [ GtLOperationKind class removeSelectorSilently: self clientKindSelector ].
	self assert: (aRegistry kindAt: #daemonSnapshot ifAbsent: [ nil ]) isNil.
	self assert: (aWorkSession status allows: #daemonSnapshot) not.
	^ anOperation
]

{ #category : 'examples - client layout' }
GtLWorkbenchRegistryExamples >> aClientLayoutIsTheLayoutTheManagerStartsWith [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-2.1 agent-workbench/request-16.1 a client package that adds a class-side layout method with a higher <gtLWorkbenchLayout: n> chooses the layout of the workbench the image starts (GtLWorkbench default), without core edits; once the client removes it, the default layout is back. Without a folder chosen in the image or named by GTL_WORKBENCH_ROOT, the client layout decides the root too'>
	| aLayout anEnablement |
	anEnablement := GtLWorkbenchEnablement new
			environmentVariables: Dictionary new;
			yourself.
	self
		assert: GtLWorkbenchLayout current root
		equals: GtLWorkbenchLayout default root.
	[ GtLWorkbenchLayout class
		compileSilently: 'exampleClientLayout
	<gtLWorkbenchLayout: 10>
	^ (self root: FileSystem memory root / ''client'')
		sessionsFolderName: ''client_sessions'';
		yourself'
		classified: 'examples - client layout'.
	aLayout := (GtLWorkbenchActivation
			useEnablement: anEnablement
			during: [ GtLWorkbench newDefault ]) layout.
	self assert: aLayout sessionsFolderName equals: 'client_sessions'.
	self assert: aLayout root basename equals: 'client' ]
		ensure: [ GtLWorkbenchLayout class removeSelectorSilently: #exampleClientLayout ].
	self
		assert: anEnablement workbenchLayout root
		equals: GtLWorkbenchLayout default root.
	^ aLayout
]

{ #category : 'examples - client profile' }
GtLWorkbenchRegistryExamples >> aClientProfileLoadedAfterTheWorkbenchExistsIsOffered [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-2.1 a profile that a client package adds after the workbench exists is offered by that workbench without building a new one, stays the same object while it is offered, and is gone once the client removes it'>
	| aWorkbench theCount aProfile |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	theCount := aWorkbench profiles size.
	self assert: aWorkbench profiles first == aWorkbench profiles first.
	[ GtLWorkbenchProfile class
		compileSilently: 'exampleClientProfile
	<gtLWorkbenchProfile: 70>
	^ self
		name: ''Client: image with a daemon''
		description: ''A client profile loaded late''
		template: (self imageTemplateFrom: (GtLReleaseImageSource tag: self defaultReleaseTag))'
		classified: 'examples - client profile'.
	aProfile := aWorkbench profileNamed: 'Client: image with a daemon'.
	self assert: aWorkbench profiles size equals: theCount + 1.
	self
		assert: (aWorkbench profileNamed: 'Client: image with a daemon') == aProfile.
	self assert: aWorkbench profiles last == aProfile ]
		ensure: [ GtLWorkbenchProfile class removeSelectorSilently: #exampleClientProfile ].
	self assert: aWorkbench profiles size equals: theCount.
	self
		assert: (aWorkbench profiles
				noneSatisfy: [ :each | each name = 'Client: image with a daemon' ]).
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchRegistryExamples >> aConditionRefusesWithItsReason [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-4 agent-workbench/client-7.2 a kind''s conditions are objects that answer the refusal reason; the status only evaluates them, with no branch on the kind; a refusal by state says which states the kind needs and the state now, and the gate shows state labels, not keys'>
	| aWorkSession aStatus aKind |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aStatus := aWorkSession status.
	aKind := aWorkSession workbench registry kindAt: #launchAgent.
	self
		assert: (aKind conditions collect: [ :each | each label ]) asArray
		equals: #('the work session has an agent' 'no agent run is alive').
	self assert: (aKind refusalReasonIn: aStatus) equals: 'an agent run is alive'.
	self
		assert: (aStatus refusalReasonFor: #launchAgent)
		equals: 'an agent run is alive'.
	self assert: (aStatus refusalReasonFor: #stopAgent) isNil.
	self
		assert: (aStatus refusalReasonFor: #startImage)
		equals: 'Start image needs Stopped or Image down, agent alive (now ' , aStatus label
				, ')'.
	self
		assert: aKind gateText
		equals: 'Running or Running (adopted); needs the work session has an agent, no agent run is alive'.
	^ aStatus
]

{ #category : 'examples - client kind' }
GtLWorkbenchRegistryExamples >> clientKindSelector [
	^ #daemonSnapshotOfTheExampleClient
]

{ #category : 'examples - client kind' }
GtLWorkbenchRegistryExamples >> clientKindSource [
	"The kind a client package would add as a class-side extension of GtLOperationKind."

	^ self clientKindSelector
		, '
	<gtLWorkbenchOperationKind: 990>
	^ (self key: #daemonSnapshot label: ''Snapshot daemon'' states: #(#running))
		needs: GtLOperationCondition needsLiveAgentRun;
		builder: [ :anOperation :aWorkSession :theArguments |
			anOperation
				addStep: ''Snapshot the daemon''
				do: [ :aStep | aStep decided: ''snapshot of '' , aWorkSession name ] ];
		beToolbarAction;
		yourself'
]

{ #category : 'examples' }
GtLWorkbenchRegistryExamples >> everyKindIncludingCreateBuildsItsStepsThroughTheRegistry [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-4 every kind of the registry, Create too, builds its steps through a step builder of its family; the work session keeps no step builder; an operation''s kind is the registry''s kind object and its kindKey the Symbol'>
	| aRequest aPreview aRegistry anOperation |
	aRequest := GtLWorkbenchExamples new request.
	aRegistry := aRequest workbench registry.
	self assert: (aRegistry kinds allSatisfy: [ :each | each hasBuilder ]).
	aPreview := aRequest preview.
	self assert: aPreview kindKey equals: #create.
	self assert: aPreview kind == (aRegistry kindAt: #create).
	self assert: aPreview label equals: 'Create'.
	self assert: aPreview steps first label equals: 'Check the requested ports'.
	anOperation := aRequest workbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: anOperation kind == (aRegistry kindAt: #create).
	self
		assert: (GtLWorkSession selectors
				noneSatisfy: [ :each | 
					(each includesSubstring: 'StepsTo:')
						or: [ (each includesSubstring: 'StepTo:') or: [ each beginsWith: 'createOperation' ] ] ]).
	self
		assert: (#(#GtLImageStartStepBuilder #GtLImageStopStepBuilder #GtLImageWorldsStepBuilder #GtLServiceChangeStepBuilder #GtLAgentStartStepBuilder #GtLAgentStopStepBuilder #GtLProblemInspectionStepBuilder #GtLWorkSessionCreationStepBuilder #GtLImageRefreshStepBuilder)
				allSatisfy: [ :each | (self class environment at: each) inheritsFrom: GtLOperationStepBuilder ]).
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchRegistryExamples >> gatesOnlyForImplementedOperations [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-4 agent-workbench/client-4.4 one operation registry: the state table, the gates and the toolbar offer only operations that exist; each gated kind has a builder object; Worlds are registry kinds now'>
	| aRegistry theKeys |
	aRegistry := GtLOperationRegistry default.
	theKeys := aRegistry kinds collect: [ :each | each key ].
	GtLWorkSessionState all
		do: [ :aState | 
			self
				assert: ((aState allowedOperationsIn: aRegistry)
						allSatisfy: [ :each | theKeys includes: each ]) ].
	self
		assert: ((GtLWorkSessionState stopped allowedOperationsIn: aRegistry)
				includes: #refreshImage).
	self assert: (theKeys includes: #sendChanges) not.
	self
		assert: ((GtLWorkSessionState running allowedOperationsIn: aRegistry)
				includesAll: #(#openWorld #closeWorlds)).
	self assert: (aRegistry gatedKinds allSatisfy: [ :each | each hasBuilder ]).
	^ aRegistry
]

{ #category : 'examples' }
GtLWorkbenchRegistryExamples >> kindsWithArgumentsHaveDefaultArguments [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-4 a kind that takes arguments declares them with defaults, and its builder gets them'>
	| aRegistry aWorkSession theKeys |
	aRegistry := GtLOperationRegistry default.
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	theKeys := (aRegistry kinds select: [ :each | each takesArguments ])
			collect: [ :each | each key ].
	self
		assert: theKeys asArray
		equals: #(#launchAgent #resumeAgent #continueFromStopped #answerPermission #applyGatheredChanges #syncChanges #changeCodeSync).
	self
		assert: ((aRegistry kindAt: #launchAgent) defaultArgumentsFor: aWorkSession) isContinuation
				not.
	self
		assert: ((aRegistry kindAt: #resumeAgent) defaultArgumentsFor: aWorkSession) isContinuation.
	self
		assert: ((aRegistry kindAt: #continueFromStopped) defaultArgumentsFor: aWorkSession)
				isContinuation.
	self
		assert: ((aRegistry kindAt: #applyGatheredChanges) defaultArgumentsFor: aWorkSession)
				isNil.
	self
		assert: ((aRegistry kindAt: #answerPermission) defaultArgumentsFor: aWorkSession) isNil.
	self
		assert: ((aRegistry kindAt: #syncChanges) defaultArgumentsFor: aWorkSession) printString
		equals: 'all my changes'.
	^ aRegistry
]

{ #category : 'examples' }
GtLWorkbenchRegistryExamples >> operationLabelsAreTheRegistryLabels [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-4 (: an operation, its summary and its toolbar button use the label of its kind in the workbench''s registry (Shut down, Start MCP server, New conversation, Continue the conversation)'>
	| aWorkSession |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkSession workbench registry kinds
		do: [ :aKind | 
			self
				assert: (GtLWorkSessionOperation kindKey: aKind key workSession: aWorkSession) label
				equals: aKind label ].
	self
		assert: (aWorkSession toolbarActions detect: [ :each | each key = #shutdown ]) label
		equals: 'Shut down'.
	self assert: aWorkSession shutdown summary equals: 'Shut down done'.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchRegistryExamples >> registryKindsAreDeclaredByPragma [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-4 the kinds are declared by the pragma gtLWorkbenchOperationKind: so a client package adds a kind as a class-side extension method'>
	| aRegistry thePragmas |
	aRegistry := GtLOperationRegistry default.
	thePragmas := Pragma
			allNamed: #gtLWorkbenchOperationKind:
			in: GtLOperationKind class.
	self assert: aRegistry kinds size equals: thePragmas size.
	self
		assert: (aRegistry kinds collect: [ :each | each key ]) asSet size
		equals: thePragmas size.
	self assert: aRegistry kinds first key equals: #create.
	self assert: (aRegistry kindAt: #cancel ifAbsent: [ nil ]) isNil.
	^ aRegistry
]

{ #category : 'examples' }
GtLWorkbenchRegistryExamples >> snapshotKind [
	^ (GtLOperationKind
		key: #snapshotDaemon
		label: 'Snapshot daemon'
		states: #(#running))
		needs: GtLOperationCondition needsLiveAgentRun;
		builder: [ :anOperation :aWorkSession :theArguments | 
			anOperation
				addStep: 'Snapshot the daemon'
				do: [ :aStep | aStep decided: 'snapshot of ' , aWorkSession name ] ];
		beToolbarAction;
		yourself
]
