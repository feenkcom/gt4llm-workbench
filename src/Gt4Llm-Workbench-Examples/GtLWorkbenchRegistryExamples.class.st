"
I test the operation registry: the one list of operation kinds that the status, the gates, the menus, the toolbar and the submissions all read.

Kinds are class-side methods of {{gtClass:GtLOperationKind}} with the pragma {{gtPragma:gtLWorkbenchOperationKind:}}, collected by {{gtClass:GtLOperationRegistry}}; each kind owns its states, its conditions, its typed planner and its default arguments. The examples run on a created work session of a memory workbench and cover:
- the kinds are declared by the pragma ({{gtMethod:GtLWorkbenchRegistryExamples>>#registryKindsAreDeclaredByPragma}})
- every kind, Create too, plans through its own typed planner ({{gtMethod:GtLWorkbenchRegistryExamples>>#everyKindIncludingCreateBuildsItsStepsThroughTheRegistry}})
- only implemented kinds are gated, a condition refuses with its reason, and the labels of operations are the registry's ({{gtMethod:GtLWorkbenchRegistryExamples>>#aConditionRefusesWithItsReason}})
- a kind that takes arguments has defaults, and the kinds that replace the image are flagged ({{gtMethod:GtLWorkbenchRegistryExamples>>#theKindsThatReplaceTheImageAreFlaggedInTheRegistry}})
- a client's kind, added to one registry, is gated, offered and run, and gone once removed ({{gtMethod:GtLWorkbenchRegistryExamples>>#aClientKindIsGatedOfferedAndRuns}})
- a client's kind or profile compiled as a class-side method after the workbench exists is offered, a client's layout is the one the workbench image starts with, and the examples remove the methods they compile ({{gtMethod:GtLWorkbenchRegistryExamples>>#aClientKindLoadedAfterTheWorkbenchExistsIsOffered}})

{{gtExample:GtLWorkbenchRegistryExamples>>#aConditionRefusesWithItsReason|codeExpanded=false|previewExpanded=true|previewHeight=250}}
"
Class {
	#name : 'GtLWorkbenchRegistryExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Operations',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Operations'
}

{ #category : 'examples' }
GtLWorkbenchRegistryExamples >> aClientKindIsGatedOfferedAndRuns [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-4 a kind added to the workbench''s registry is gated by the status, offered by the header and runs, because all of them read that one registry'>
	| aWorkSession anOperation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkSession workbench registry add: self snapshotKind.
	self assert: (aWorkSession status allows: #snapshotDaemon).
	self
		assert: (aWorkSession headerMenuItems anySatisfy: [ :each | each key = #snapshotDaemon ]).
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
	self assert: (aRegistry kindAt: #snapshotDaemon ifAbsent: [ nil ]) isNil.
	self assert: (aRegistry kindAt: #create) == (aRegistry kindAt: #create).
	[ GtLOperationKind class
		compileSilently: self clientKindSource
		classified: 'examples - client kind'.
	self assert: (aWorkSession status allows: #snapshotDaemon).
	self
		assert: (aWorkSession headerMenuItems anySatisfy: [ :each | each key = #snapshotDaemon ]).
	anOperation := aWorkSession submitOperation: #snapshotDaemon.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: anOperation steps first message equals: 'snapshot of session-0001' ]
		ensure: [ GtLOperationKind class removeSelectorSilently: self clientKindSelector ].
	self assert: (aRegistry kindAt: #snapshotDaemon ifAbsent: [ nil ]) isNil.
	self assert: (aWorkSession status allows: #snapshotDaemon) not.
	^ anOperation
]

{ #category : 'examples - client layout' }
GtLWorkbenchRegistryExamples >> aClientLayoutIsTheLayoutTheWorkbenchImageStartsWith [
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
		template: (self imageTemplateFrom: GtLReleaseImageSource followingTheSetting)'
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
	aKind := aWorkSession workbench registry kindAt: #newConversation.
	self
		assert: (aKind conditions collect: [ :each | each label ]) asArray
		equals: #('the work session has an agent' 'no agent run is alive').
	self assert: (aKind refusalReasonIn: aStatus) equals: 'an agent run is alive'.
	self
		assert: (aStatus refusalReasonFor: #newConversation)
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
	^ (self key: #snapshotDaemon label: ''Snapshot daemon'' states: #(#running))
		needs: GtLOperationCondition needsLiveAgentRun;
		planner: GtLExampleSnapshotPlanner;
		beHeaderAction;
		yourself'
]

{ #category : 'examples' }
GtLWorkbenchRegistryExamples >> everyKindIncludingCreateBuildsItsStepsThroughTheRegistry [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-4 every built-in kind of the registry, Create too, plans its steps with a typed planner of its own (planner:); the work session and the kinds plan with nothing else; an operation''s kind is the registry''s kind object and its kindKey the Symbol'>
	| aRequest aPreview aRegistry anOperation |
	aRequest := GtLWorkbenchExamples new request.
	aRegistry := aRequest workbench registry.
	self assert: (aRegistry kinds allSatisfy: [ :each | each plannerClass notNil ]).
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
		assert: (GtLOperationKind registeredPragmas
				reject: [ :each | (GtLOperationKind perform: each methodSelector) plannerClass notNil ])
		equals: #().
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchRegistryExamples >> everyKindOfAWorkSessionMenuIsInAGroupOfOneMenu [
	"A kind names its menu group, and the group decides the menu: Start, Stop, Processes, Installation and Removal are in Lifecycle, the others in Actions. The kinds without a group are offered elsewhere: Create by the New session form, the others by the workbench's menu."

	<gtExample>
	<return: #GtLOperationRegistry>
	<gtLRequirement: 'agent-workbench/request-4.7 agent-workbench/rule-4 every kind of a work session menu names its group, and its group decides whether it is in the Lifecycle or the Actions menu'>
	| aRegistry theGroups |
	aRegistry := GtLOperationRegistry default.
	theGroups := (GtLWorkSessionMenuItem menuGroups collect: [ :each | each key ])
			asArray.
	self
		assert: (aRegistry kinds
				select: [ :each | each hasMenuItem and: [ each menuGroup isNil ] ]
				thenCollect: [ :each | each key ]) asArray
		equals: #(#create #stopAll #deleteUnused #changeSetting).
	self
		assert: (aRegistry kinds
				select: [ :each | each menuGroup notNil and: [ (theGroups includes: each menuGroup) not ] ]
				thenCollect: [ :each | each key ]) asArray
		equals: #().
	self
		assert: ((aRegistry kinds select: [ :each | #(#Start #Stop) includes: each menuGroup ])
				collect: [ :each | GtLWorkSessionMenuItem menuOfGroup: each menuGroup ])
				asSet
		equals: #(#Lifecycle) asSet.
	self
		assert: (aRegistry kinds
				select: [ :each | each isOnTheWorkbench ]
				thenCollect: [ :each | each key ]) asArray
		equals: #(#stopAll #deleteUnused #changeSetting).
	^ aRegistry
]

{ #category : 'examples' }
GtLWorkbenchRegistryExamples >> everyKindSaysWhatItDoesInTwoOrThreeSentences [
	"The description of a kind is what its menu item's preview, its Help, its Plan view and its MCP tool say it does: two or three sentences for a person, short enough for a submenu."

	<gtExample>
	<return: #GtLOperationRegistry>
	<gtLRequirement: 'agent-workbench/rule-4 every operation kind has a description of two or three sentences that says what it does, which the previews, Help, the Plan view of its operations and its MCP tool show'>
	| aRegistry |
	aRegistry := GtLOperationRegistry default.
	self
		assert: (aRegistry kinds
				reject: [ :each | 
					each description notNil
						and: [ (each description size between: 60 and: 320)
								and: [ each sentences size between: 2 and: 3 ] ] ]
				thenCollect: [ :each | each key ]) asArray
		equals: #().
	self
		assert: (aRegistry kinds
				reject: [ :each | each description last = $. ]
				thenCollect: [ :each | each key ]) asArray
		equals: #().
	self
		assert: (aRegistry kindAt: #stopImage) sentences
		equals: #('Saves and quits the image when it can; otherwise it quits without saving and keeps its own work for the next start.' 'An agent that runs in a terminal keeps running: Shut down stops both.').
	^ aRegistry
]

{ #category : 'examples' }
GtLWorkbenchRegistryExamples >> gatesOnlyForImplementedOperations [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-4 agent-workbench/client-4.4 one operation registry: the state table, the gates and the header offer only operations that exist; each gated kind has a typed planner; Worlds are registry kinds now'>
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
	self
		assert: ((GtLWorkSessionState running allowedOperationsIn: aRegistry)
				includesAll: #(#openAGtWindow #closeWorlds)).
	self
		assert: (aRegistry gatedKinds allSatisfy: [ :each | each plannerClass notNil ]).
	^ aRegistry
]

{ #category : 'examples' }
GtLWorkbenchRegistryExamples >> kindsWithArgumentsHaveDefaultArguments [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-4 a kind that takes arguments declares them with defaults, and its planner gets them'>
	| aRegistry aWorkSession theKeys |
	aRegistry := GtLOperationRegistry default.
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	theKeys := (aRegistry kinds select: [ :each | each takesArguments ])
			collect: [ :each | each key ].
	self
		assert: theKeys asArray
		equals: #(#startAndContinue #newConversation #continueConversation #answerAgent #changeCodePolicy #changeRunMode).
	self
		assert: ((aRegistry kindAt: #newConversation) defaultArgumentsFor: aWorkSession)
				isContinuation not.
	self
		assert: ((aRegistry kindAt: #continueConversation) defaultArgumentsFor: aWorkSession)
				isContinuation.
	self
		assert: ((aRegistry kindAt: #startAndContinue) defaultArgumentsFor: aWorkSession)
				isContinuation.
	self
		assert: ((aRegistry kindAt: #answerAgent) defaultArgumentsFor: aWorkSession) isNil.
	self
		assert: ((aRegistry kindAt: #changeRunMode) defaultArgumentsFor: aWorkSession)
		equals: aWorkSession runMode formChoice.
	^ aRegistry
]

{ #category : 'examples' }
GtLWorkbenchRegistryExamples >> operationLabelsAreTheRegistryLabels [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-4 (: an operation, its summary and its menu item use the label of its kind in the workbench''s registry (Shut down, Start MCP server, New conversation, Continue the conversation)'>
	| aWorkSession |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkSession workbench registry kinds
		do: [ :aKind | 
			self
				assert: (GtLWorkSessionOperation kindKey: aKind key workSession: aWorkSession) label
				equals: aKind label ].
	self
		assert: (aWorkSession lifecycleMenuItems detect: [ :each | each key = #shutdown ]) label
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
		planner: GtLExampleSnapshotPlanner;
		beHeaderAction;
		yourself
]

{ #category : 'examples' }
GtLWorkbenchRegistryExamples >> theKindsThatReplaceTheImageAreFlaggedInTheRegistry [
	"Refresh and Update replace the image, a flag of their kinds in the registry, as starting an image is: the Undo rule of an earlier Refresh reads it there, not from a list of kind keys."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-4 the gates, the menus and the rules of the kinds read the one registry'>
	| aRegistry theKeys |
	aRegistry := GtLWorkbenchExamples new memoryWorkbench registry.
	theKeys := (aRegistry kinds select: [ :each | each replacesTheImage ])
			collect: [ :each | each key ].
	self assert: theKeys asSet equals: #(#refreshImage #updateImage) asSet.
	self assert: (aRegistry replacesTheImage: #refreshImage).
	self assert: (aRegistry replacesTheImage: #startImage) not.
	self assert: (aRegistry replacesTheImage: #noSuchKind) not.
	^ theKeys
]

{ #category : 'examples' }
GtLWorkbenchRegistryExamples >> workbenchMenuLabelsAreTheLabelsOfTheirKinds [
	<gtExample>
	<return: #Array>
	<gtLRequirement: 'agent-workbench/rule-4 the label of an operation is its kind''s label wherever it is offered: the workbench menu says Delete unused work sessions and Stop all as their kinds and planners do'>
	| aWorkbench theLabels |
	aWorkbench := GtLWorkbenchScriptingExamples new workbench.
	theLabels := {(aWorkbench gtDeleteUnusedActionFor: GtPhlowAction noAction)
				label asString.
			(aWorkbench gtStopAllActionFor: GtPhlowAction noAction) label asString}.
	self
		assert: theLabels
		equals: {(aWorkbench registry kindAt: #deleteUnused) label , '…'.
				(aWorkbench registry kindAt: #stopAll) label , '…'}.
	self
		assert: (aWorkbench registry kindAt: #deleteUnused) label
		equals: 'Delete unused work sessions'.
	self
		assert: GtLDeleteUnusedPlanner new label
		equals: (aWorkbench registry kindAt: #deleteUnused) label.
	^ theLabels
]
