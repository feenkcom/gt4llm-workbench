"
I test the actions a person can ask of a work session and of the workbench.

I check which ones the menus and the header offer, why a refused one is refused, and how an action that destroys or loses work shows its plan before it runs.

Each operation kind of the workbench's registry that a state can allow ({{gtMethod:GtLOperationRegistry>>#gatedKinds}}) and that has a menu item (all but Rename, which only a script asks for, and the held processes, which the Processes view offers) is one menu item of the work session, allowed now or not ({{gtMethod:GtLWorkSession>>#menuItems}}, each a {{gtClass:GtLWorkSessionMenuItem}}). My examples check the items as objects on fake work sessions, and click the menus in the work session tool and in the inspector with a BlScripter. They cover:
- the items: every kind has one, a refused one is a disabled item with a few words why, and the icon or the … says what a click does ({{gtMethod:GtLWorkbenchActionsExamples>>#menuItemsOfAStoppedWorkSession}})
- the work session's menus: the Lifecycle and Actions menus share no kind, their tooltips name their groups, and each header button does what an item of one of them does, with the same label ({{gtMethod:GtLWorkbenchActionsExamples>>#everyHeaderButtonIsAnItemOfOneMenuWithTheSameLabel}})
- the other menus: those of a conversation, of a run and of the workbench, and the Cancel of a busy work session
- plans: a plan is the operation with its steps built but not submitted, an item keeps its plan while it is current and plans again once it was submitted or is stale, also in a pinned menu and for a header button ({{gtMethod:GtLWorkbenchActionsExamples>>#aMenuItemKeepsItsPlanWhileItIsCurrent}}, {{gtMethod:GtLWorkbenchActionsExamples>>#aPinnedMenuOpensANewPlanOnASecondClick}}, {{gtMethod:GtLWorkbenchActionsExamples>>#aHeaderButtonClickedAfterAChangeRunsANewPlan}}), and Run in the plan's pane submits the plan shown and shows how it ended ({{gtMethod:GtLWorkbenchActionsExamples>>#aPlanIsBuiltButNotSubmitted}})
- confirmation: a plan that loses work asks first, and a click never runs it without confirmation, also when the facts change before it runs

{{gtExample:GtLWorkbenchActionsExamples>>#aPlanIsBuiltButNotSubmitted|codeExpanded=false|previewExpanded=true|previewHeight=250}}

{{gtExample:GtLWorkbenchActionsExamples>>#deleteFromTheInspectorMenuOpensItsPlanWithRun|codeExpanded=false|previewExpanded=true|previewHeight=400}}
"
Class {
	#name : 'GtLWorkbenchActionsExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-UI',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'UI'
}

{ #category : 'examples - plans' }
GtLWorkbenchActionsExamples >> aClickRunsThePlanItDecidedOnWhenTheFactsChangeBeforeItRuns [
	"Stop with save needs no confirmation. The channel is lost after the click and before the operation runs: the operation runs the save that was decided on (it fails, and the image keeps running), not a quit without a save that loses work and that nobody confirmed."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-21 a click submits the plan it decided on; when the facts change before it runs, it runs those steps and never a plan that loses work without its confirmation'>
	| aWorkSession aScheduler anAction anOperation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkSession stopAgent.
	aScheduler := GtLSteppedScheduler new.
	aWorkSession system scheduler: aScheduler.
	anAction := GtLWorkSessionMenuItem
			kind: (aWorkSession workbench registry kindAt: #stopImage)
			workSession: aWorkSession.
	anOperation := anAction performFrom: BlElement new requestedBy: 'example click'.
	aWorkSession imageController replaceChannelWith: nil.
	aScheduler runNext.
	self
		assert: (anOperation steps collect: [ :each | each label ]) asArray
		equals: #('Save and quit image' 'Wait until the image process ended').
	self
		assert: (aWorkSession system host processes processesOfKind: #image) size
		equals: 1.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchActionsExamples >> aDoneOperationOpensOnItsPlanAndAFailedOneOnItsOutcome [
	"The first tab of an operation answers what a person asks of it: for a failed one how it ended, for a done one what it did."

	<gtExample>
	<return: #GtLWorkSessionOperation>
	| aFailed aDone |
	aFailed := GtLWorkbenchExamples new failedLaunch.
	self assert: aFailed isFailed.
	self
		assert: (aFailed gtOutcomeFor: GtPhlowEmptyView new) priority
				< (aFailed gtPlanFor: GtPhlowEmptyView new) priority.
	aDone := GtLWorkbenchExamples new workSessionWithConversation operations
			detect: [ :each | each isDone ].
	self
		assert: (aDone gtPlanFor: GtPhlowEmptyView new) priority
				< (aDone gtOutcomeFor: GtPhlowEmptyView new) priority.
	^ aDone
]

{ #category : 'examples - plans' }
GtLWorkbenchActionsExamples >> aHeaderButtonClickedAfterAChangeRunsANewPlan [
	"The header is rebuilt on every change, but a click can come before it is: a Stop agent button made before a Rename plans again at the click and runs; the plan made with the button is stale."

	<gtExample>
	<return: #GtLWorkSessionOperation>
	<gtLRequirement: 'agent-workbench/rule-21 a header button never submits a submitted or stale plan: clicked after a change, it plans again and runs'>
	| aWorkSession aHeader aButton anOperation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aHeader := GtLWorkSessionHeaderElement new workSession: aWorkSession.
	self assert: aHeader toolbarIds asArray equals: #(#stopAgent).
	aButton := aHeader toolbar items first.
	aWorkSession submitOperation: #rename with: 'Renamed meanwhile'.
	aButton action valueWithPossibleArgs: {aButton}.
	anOperation := aWorkSession operations last.
	self assert: anOperation kindKey equals: #stopAgent.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: anOperation requestedBy equals: 'header'.
	^ anOperation
]

{ #category : 'examples - plans' }
GtLWorkbenchActionsExamples >> aMenuItemKeepsItsPlanWhileItIsCurrent [
	"The plan that decides what a click does (the … of a plan that loses work) is the one the preview shows and Run submits; once submitted, the item plans again."

	<gtExample>
	<return: #GtLWorkSessionMenuItem>
	<gtLRequirement: 'agent-workbench/rule-21 agent-workbench/rule-22 a menu item keeps its plan while it is current: the plan that decided its label and its click is the plan its preview shows and Run submits, asked by the menu that built it; after the submit the item plans again'>
	| aWorkSession anItem aPlan aPreview anOperation |
	aWorkSession := GtLWorkbenchLifecycleExamples new
			stoppedWorkSessionWithOwnChanges.
	anItem := aWorkSession lifecycleMenuItems
			detect: [ :each | each key = #delete ].
	anItem asPhlowActionRequestedBy: 'lifecycle menu'.
	self assert: anItem menuBehaviour equals: #showsItsPlan.
	aPlan := anItem plan.
	self assert: anItem plan == aPlan.
	self assert: aPlan requestedBy equals: 'lifecycle menu'.
	aPreview := GtLWorkSessionActionPlanElement new
			action: anItem
			hostElement: BlElement new
			menu: nil.
	self assert: aPreview plan == aPlan.
	anOperation := aPreview submit.
	self assert: anOperation == aPlan.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: anItem plan ~~ aPlan.
	self assert: anItem plan isPlan.
	^ anItem
]

{ #category : 'examples - plans' }
GtLWorkbenchActionsExamples >> aMenuItemPlansAgainWhenItsPlanIsStale [
	"Another operation runs after the item planned (a Rename, from another menu or an MCP tool): the target's epoch moved on, so the admission would refuse the old plan as stale; the item plans again, from the facts the target has now."

	<gtExample>
	<return: #GtLWorkSessionMenuItem>
	<gtLRequirement: 'agent-workbench/rule-21 a menu item never keeps a stale plan: once its target''s epoch or facts moved on it plans again, and its click follows the new plan'>
	| aWorkSession anItem aPlan anOperation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	anItem := aWorkSession lifecycleMenuItems
			detect: [ :each | each key = #stopImage ].
	anItem requestedBy: 'lifecycle menu'.
	self assert: anItem menuBehaviour equals: #runs.
	aPlan := anItem plan.
	aWorkSession submitOperation: #rename with: 'Renamed meanwhile'.
	self assert: aPlan plan epoch < aPlan target knownEpoch.
	self assert: anItem plan ~~ aPlan.
	self assert: anItem plan plan epoch equals: aPlan target knownEpoch.
	anOperation := anItem performFrom: BlElement new requestedBy: 'lifecycle menu'.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: anOperation kindKey equals: #stopImage.
	^ anItem
]

{ #category : 'examples - plans' }
GtLWorkbenchActionsExamples >> aPinnedMenuItemRunsAfterAnotherOperation [
	"A pinned Lifecycle menu stays open while another operation runs (a Rename): its Stop image, which runs on a click, runs a plan made from the facts the target has now, and is not refused as stale."

	<gtExample>
	<return: #GtLWorkSessionOperation>
	<gtLRequirement: 'agent-workbench/rule-21 a click in a pinned menu never submits a stale plan: an item clicked after another operation ran plans again and runs'>
	| aWorkSession theMenuItems aMenuItem anOperation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	theMenuItems := GtLWorkSessionLifecycleTarget
			menuItemsForObject: aWorkSession
			hostElement: BlElement new.
	GtLPinnableMenu openPlansOfPlanFirstItemsIn: theMenuItems of: aWorkSession.
	aMenuItem := theMenuItems items
			detect: [ :each | each id = #'work-session-action-stopImage' ].
	aWorkSession submitOperation: #rename with: 'Renamed meanwhile'.
	aMenuItem action
		value: BlElement new
		value: nil
		value: nil.
	anOperation := aWorkSession operations last.
	self assert: anOperation kindKey equals: #stopImage.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: anOperation requestedBy equals: 'lifecycle menu'.
	^ anOperation
]

{ #category : 'examples - plans' }
GtLWorkbenchActionsExamples >> aPinnedMenuOpensANewPlanOnASecondClick [
	"A pinned menu has no submenus: Refresh image, which shows its plan first, opens its plan in the next pane. After its Run, a second click opens a new plan with Run, not the operation that ran."

	<gtExample>
	<return: #Array>
	<gtLRequirement: 'agent-workbench/rule-21 a click in a pinned menu never opens a submitted plan: each click on an item that shows its plan first opens the item''s current plan, with Run'>
	| aWorkSession theMenuItems aMenuItem anElement theSpawned aFirst aSecond |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	theMenuItems := GtLWorkSessionLifecycleTarget
			menuItemsForObject: aWorkSession
			hostElement: BlElement new.
	GtLPinnableMenu openPlansOfPlanFirstItemsIn: theMenuItems of: aWorkSession.
	aMenuItem := theMenuItems items
			detect: [ :each | each id = #'work-session-action-refreshImage' ].
	theSpawned := OrderedCollection new.
	anElement := BlElement new.
	anElement
		when: GtPhlowObjectToSpawn
		do: [ :anEvent | theSpawned add: anEvent object ].
	aMenuItem action value: anElement.
	aFirst := theSpawned last.
	self assert: aFirst isPlan.
	self assert: aFirst kindKey equals: #refreshImage.
	self
		assert: ((aFirst gtRunPlanActionFor: GtPhlowAction noAction) isKindOf: GtPhlowNoAction)
				not.
	aWorkSession submissions submit: aFirst confirmed: aFirst plan digest.
	self assert: aFirst isDone description: [ aFirst summary ].
	aMenuItem action value: anElement.
	aSecond := theSpawned last.
	self assert: aSecond ~~ aFirst.
	self assert: aSecond isPlan.
	self
		assert: ((aSecond gtRunPlanActionFor: GtPhlowAction noAction) isKindOf: GtPhlowNoAction)
				not.
	aWorkSession submissions submit: aSecond confirmed: aSecond plan digest.
	self assert: aSecond isDone description: [ aSecond summary ].
	^ {aFirst.
		aSecond}
]

{ #category : 'examples' }
GtLWorkbenchActionsExamples >> aPlanIsBuiltButNotSubmitted [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 agent-workbench/rule-5 the plan of a destructive action is its operation with the steps built; showing it runs nothing'>
	| aWorkSession aPlan |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aPlan := (aWorkSession menuItems detect: [ :each | each kind key = #delete ])
			plan.
	self assert: aPlan steps notEmpty.
	self assert: (aPlan steps allSatisfy: [ :each | each state = #pending ]).
	self assert: aWorkSession directory exists.
	self assert: (aWorkSession operations includes: aPlan) not.
	^ aPlan
]

{ #category : 'examples - plans' }
GtLWorkbenchActionsExamples >> aPlanSummarySaysAfterWhichStepItIsNotUndone [
	"The preview, Help and the Plan view say a plan in one line, in grey: its steps, after which step a stop no longer undoes it (its first commit point, numbered as the Plan view numbers it) and whether the person confirms it. Help's pane is titled Help on the item's label."

	<gtExample>
	<return: #GtLOperationHelp>
	<gtLRequirement: 'agent-workbench/rule-14 a plan''s summary line says in plain words after which step it is no longer undone, with the step number of the Plan view; the preview and the Plan view show it in the same grey'>
	| aWorkSession anItem aPlan aHelp anEditor |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	anItem := aWorkSession menuItems detect: [ :each | each key = #delete ].
	aPlan := anItem plan.
	self assert: (aPlan steps at: 3) isCommitPoint.
	self
		assert: ((aPlan steps first: 2) noneSatisfy: [ :each | each isCommitPoint ]).
	self
		assert: aPlan planSummaryText
		equals: '6 steps; after step 3 it is not undone; you confirm this plan when you run it'.
	anEditor := aPlan newPlanDescriptionElements last.
	self assert: anEditor text asString equals: aPlan planSummaryText.
	self
		assert: ((anEditor text attributesAt: 1)
				detect: [ :each | each isKindOf: BlTextForegroundAttribute ]) paint
		equals: GtLTextStyles hintColor.
	aHelp := GtLOperationHelp menuItem: anItem plan: aPlan.
	self assert: aHelp gtInspectorTitleString equals: 'Help on Delete'.
	^ aHelp
]

{ #category : 'examples' }
GtLWorkbenchActionsExamples >> aRefusedItemHasNoIconOfAClick [
	"A refused item is disabled, so it shows no icon of what a click would do; Stop image of a stopped work session is refused, while its Start image and the Stop image of a running one run on a click and show the play icon."

	<gtExample>
	<return: #Array>
	<gtLRequirement: 'agent-workbench/request-4.7 a refused menu item is disabled with a few words why and no icon of a click; an allowed one shows the icon of what a click does'>
	| aWorkSession theItems |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	theItems := aWorkSession lifecycleMenuItems.
	self
		assert: ((theItems reject: [ :each | each isAllowed ])
				allSatisfy: [ :each | each menuIconName = #empty ]).
	self assert: (theItems detect: [ :each | each key = #stopImage ]) isAllowed not.
	self
		assert: (theItems detect: [ :each | each key = #startImage ]) menuIconName
		equals: #play.
	self
		assert: (GtLWorkbenchExamples new createdWorkSession lifecycleMenuItems
				detect: [ :each | each key = #stopImage ]) menuIconName
		equals: #play.
	^ theItems
]

{ #category : 'examples' }
GtLWorkbenchActionsExamples >> aStoppedSessionWithoutAConversationOffersStartImageInTheHeader [
	<gtExample>
	<return: #BlScripter>
	<gtLRequirement: 'agent-workbench/request-4.7 a stopped work session that has no conversation to continue, such as one of the profile Image only, shows Start image in its header, the item of the Lifecycle menu with the same label'>
	| aWorkSession aScripter aHeader |
	aWorkSession := self stoppedImageOnlyWorkSession.
	aScripter := GtLWorkbenchScripterExamples new toolOn: aWorkSession.
	aHeader := GtLWorkbenchScripterExamples new headerIn: aScripter.
	self assert: aHeader toolbarIds asArray equals: #(#startImage).
	self
		assert: (aHeader toolbar items detect: [ :each | each id asSymbol = #startImage ]) label
				asString
		equals: 'Start image'.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Start the image from the header';
				id: #startImage ].
	aScripter pulseUntilReady.
	self assert: aWorkSession status state equals: GtLWorkSessionState running.
	self assert: aWorkSession operations last requestedBy equals: 'header'.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - menu' }
GtLWorkbenchActionsExamples >> busySessionMenuCancelsTheRunningOperation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.8 while an operation runs, the work session''s actions menu in the inspector has an enabled Cancel that names what it cancels; clicking it ends that operation cancelled'>
	| aWorkSession aScheduler anOperation aScripter anAction |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aScheduler := GtLSteppedScheduler new.
	aWorkSession system scheduler: aScheduler.
	anOperation := aWorkSession startImage.
	self assert: aWorkSession submissions current == anOperation.
	anAction := aWorkSession gtCancelActionFor: GtPhlowAction noAction.
	self
		assert: (anAction menuDisableIfPresent: [ :aBlock | aBlock value ] ifAbsent: [ true ])
				= false.
	self
		assert: ((anAction menuItemPreviewIfPresent: [ :aBlock | aBlock value ] ifAbsent: [ '' ])
				asString includesSubstring: 'cancels Start image').
	aScripter := GtLWorkbenchScripterExamples new
			scripterOn: (GtInspectorTool forObject: aWorkSession)
			model: aWorkSession workbench.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Open the actions menu';
				id: #'work-session-actions' ].
	aScripter pulseUntilReady.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Cancel';
				onSpaceRoot;
				id: #'work-session-cancel' ].
	aScripter pulseUntilReady.
	self assert: anOperation isCancelRequested.
	[ aScheduler pending notEmpty ] whileTrue: [ aScheduler runNext ].
	self assert: anOperation isCancelled description: [ anOperation summary ].
	self assert: aWorkSession submissions current isNil.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchActionsExamples >> continueLabelsTellTheirKindsApart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-9 the continues are told apart by their labels: Continue the conversation (a running image), Start and continue (a stopped image), and Resume after a self-update, which resumes an image, not a conversation'>
	| theLabels |
	theLabels := {GtLOperationKind continueConversation.
			GtLOperationKind startAndContinue.
			GtLOperationKind resumeAfterSelfUpdate} collect: [ :each | each label ].
	self
		assert: theLabels
		equals: #('Continue the conversation' 'Start and continue' 'Resume after a self-update').
	^ theLabels
]

{ #category : 'examples' }
GtLWorkbenchActionsExamples >> conversationAndRunMenus [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-9.2 a conversation and a run have their own actions menus (copy the id, the answer, the prompt; inspect the transcript, the events), disabled for what they do not have yet'>
	| aWorkSession aConversation aRun theConversationActions theRunActions |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aConversation := aWorkSession agent currentConversation.
	aRun := aWorkSession agent currentRun.
	theConversationActions := self
			menuOf: aConversation
			from: GtLAgentConversationActionTarget.
	self
		assert: (theConversationActions collect: [ :each | each id ]) asArray
		equals: #(#'conversation-copy-id' #'conversation-copy-answer' #'conversation-transcript').
	self
		assert: (self previewOf: theConversationActions first)
		equals: aConversation conversationId.
	self assert: (self isDisabled: theConversationActions second).
	theRunActions := self menuOf: aRun from: GtLAgentRunActionTarget.
	self
		assert: (theRunActions collect: [ :each | each id ]) asArray
		equals: #(#'run-copy-prompt' #'run-copy-answer' #'run-events').
	self assert: (self previewOf: theRunActions first) equals: aRun prompt.
	self assert: (self isDisabled: theRunActions first) not.
	^ theRunActions
]

{ #category : 'examples' }
GtLWorkbenchActionsExamples >> deleteFromTheHeaderDropdownOfTheTool [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 the work session tool''s header has the work session''s Lifecycle menu, the one of the inspector; Delete shows its plan in the item''s submenu, Inspect plan opens it in the next pane, and it deletes only on Run'>
	| aWorkSession aDirectory aScripter aPlan |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aDirectory := aWorkSession directory.
	aScripter := GtLWorkbenchScripterExamples new toolOn: aWorkSession.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Open the Lifecycle dropdown';
				id: #'work-session-lifecycle' ].
	aScripter pulseUntilReady.
	aScripter
		mouseMoveOverStep: [ :aStep | 
			aStep
				label: 'Hover Delete: its submenu shows the plan';
				onSpaceRoot;
				id: #'work-session-action-delete' ].
	aScripter pulseUntilReady.
	self assert: aDirectory exists.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Inspect plan';
				onSpaceRoot;
				id: #'plan-inspect' ].
	aScripter pulseUntilReady.
	self assert: aDirectory exists.
	self assert: aScripter element pages size equals: 2.
	aPlan := (aScripter element pages last contentElement query // GtInspector)
			anyOne objectHolder object.
	self assert: aPlan isPlan.
	self assert: aPlan kindKey equals: #delete.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Run the plan';
				id: #'run-plan' ].
	aScripter pulseUntilReady.
	self assert: aDirectory exists not.
	self assert: aPlan isDone description: [ aPlan summary ].
	^ aScripter

]

{ #category : 'examples' }
GtLWorkbenchActionsExamples >> deleteFromTheInspectorMenuOpensItsPlanWithRun [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 in the real inspector, Delete in the work session''s Lifecycle menu shows its plan in the item''s submenu, as GT previews a refactoring; Inspect plan opens it in the next pane, where Run is inside the space and deletes with the operation shown'>
	| aWorkSession aDirectory aScripter aPlan aRun |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aDirectory := aWorkSession directory.
	aScripter := GtLWorkbenchScripterExamples new
			scripterOn: (GtInspectorTool forObject: aWorkSession)
			model: aWorkSession workbench.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Open the Lifecycle menu';
				id: #'work-session-lifecycle' ].
	aScripter pulseUntilReady.
	aScripter
		mouseMoveOverStep: [ :aStep | 
			aStep
				label: 'Hover Delete: its submenu shows the plan';
				onSpaceRoot;
				id: #'work-session-action-delete' ].
	aScripter pulseUntilReady.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Inspect plan';
				onSpaceRoot;
				id: #'plan-inspect' ].
	aScripter pulseUntilReady.
	self assert: aDirectory exists.
	self assert: aScripter element pages size equals: 2.
	aPlan := (aScripter element pages last contentElement query // GtInspector)
			anyOne objectHolder object.
	self assert: aPlan isPlan.
	self assert: aPlan kindKey equals: #delete.
	aRun := (aScripter element pages last contentElement query // #'run-plan')
			anyOne.
	self
		assert: (aScripter space root bounds inSpace bounds
				containsRect: aRun bounds inSpace bounds).
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Run the plan';
				id: #'run-plan' ].
	aScripter pulseUntilReady.
	self assert: aDirectory exists not.
	self assert: aPlan isDone description: [ aPlan summary ].
	^ aScripter

]

{ #category : 'examples' }
GtLWorkbenchActionsExamples >> everyHeaderButtonIsAnItemOfOneMenuWithTheSameLabel [
	"In every state that has header buttons, and in two that have none, each header button is the item of the one menu its kind's group is in, under the same label, and no kind is in both menus. The starts and stops are Lifecycle items; Open folder and Debug startup are Actions items."

	<gtExample>
	<return: #Array>
	<gtLRequirement: 'agent-workbench/rule-4 agent-workbench/request-4.7 every header button of a work session is an item of the menu of its kind''s group with the same label; no kind is in both menus; every start and stop of the image and of the agent is a Lifecycle item'>
	| theSessions |
	theSessions := {GtLWorkbenchExamples new createdWorkSession.
			GtLWorkbenchExamples new stoppedWorkSession.
			self stoppedImageOnlyWorkSession.
			GtLWorkbenchExamples new crashedImageWithLiveAgent.
			self incompleteWorkSession.
			self startupFailedWorkSession.
			GtLWorkbenchExamples new brokenDescriptorIsAProblemRow.
			GtLWorkbenchExamples new unresponsiveImage.
			GtLWorkSessionStatusExamples new imageNotReadyIsStarting}.
	self
		assert: (theSessions collect: [ :each | each status state key ]) asArray
		equals: #(#running #stopped #stopped #imageDownAgentAlive #incomplete #startupFailed #descriptorProblem #unresponsive #starting).
	theSessions
		do: [ :aWorkSession | 
			| theLifecycle theActions |
			theLifecycle := self menuOf: aWorkSession from: GtLWorkSessionLifecycleTarget.
			theActions := self menuOf: aWorkSession from: GtLWorkSessionActionTarget.
			self
				assert: ((theLifecycle collect: [ :each | each id ]) asSet
						intersection: (theActions collect: [ :each | each id ]) asSet) isEmpty.
			aWorkSession headerMenuItems
				do: [ :anItem | 
					| aMenu |
					aMenu := anItem isInTheLifecycleMenu
							ifTrue: [ theLifecycle ]
							ifFalse: [ theActions ].
					self
						assert: (self menu: aMenu at: anItem menuItemId) label asString
						equals: anItem menuLabel ] ].
	self
		assert: ((theSessions first lifecycleMenuItems
				select: [ :each | each runModeChoice isNil and: [ #(#Start #Stop) includes: each kind menuGroup ] ])
				collect: [ :each | each key ]) asArray
		equals: #(#startAndContinue #startImage #startWithAGtWindow #retry #stopAgent #shutdown #stopImage #stopWithoutSaving #killImage).
	self
		assert: (theSessions
				collect: [ :each | (each headerMenuItems collect: [ :anItem | anItem key ]) asArray ])
		equals: #(#(#stopAgent) #(#startAndContinue #startImage) #(#startImage) #(#startImage #stopAgent) #(#retry) #(#debugStartup) #(#openFolder) #() #()).
	self
		assert: ((theSessions flatCollect: [ :each | each headerMenuItems ])
				reject: [ :each | each isInTheLifecycleMenu ]
				thenCollect: [ :each | each key ]) asArray
		equals: #(#debugStartup #openFolder).
	^ theSessions
]

{ #category : 'fixtures' }
GtLWorkbenchActionsExamples >> incompleteWorkSession [
	"A work session whose Create was cancelled: its header offers Retry."

	<gtExample>
	<return: #GtLWorkSession>
	| aCreate aWorkSession aFixtures |
	aCreate := GtLWorkbenchExamples new cancelStopsTheChildProcess.
	aWorkSession := aCreate workSession.
	aFixtures := GtLOperationExampleFixtures new.
	aFixtures waitForTheEndOf: aCreate.
	aFixtures
		waitUntil: [ (aWorkSession workbench monitor isProbing: aWorkSession) not ].
	aWorkSession system scheduler: GtLInlineScheduler new.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession status state equals: GtLWorkSessionState incomplete.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchActionsExamples >> inspectorMenuDisablesRefusedKinds [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-4 agent-workbench/client-7.2 the Actions dropdown of the work session in the inspector (menuItemsForObject:fromTarget:) shows every kind a state can allow that the Lifecycle dropdown does not; a refused kind is a disabled item'>
	| aWorkSession aScripter theItems |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aScripter := GtLWorkbenchScripterExamples new
			scripterOn: (GtInspectorTool forObject: aWorkSession)
			model: aWorkSession workbench.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Open the actions menu';
				id: #'work-session-actions' ].
	theItems := Dictionary new.
	aScripter space root
		allChildrenBreadthFirstDo: [ :each | 
			(each id isNotNil
				and: [ each id asSymbol asString beginsWith: 'work-session-action-' ])
				ifTrue: [ theItems at: each id asSymbol put: each isEnabled ] ].
	self
		assert: theItems keys asSet
		equals: (aWorkSession actionsMenuItems collect: [ :each | each menuItemId ]) asSet.
	self assert: (theItems at: #'work-session-action-openAGtWindow') not.
	self assert: (theItems at: #'work-session-action-refreshConfiguration').
	^ theItems
]

{ #category : 'support' }
GtLWorkbenchActionsExamples >> isDisabled: aPhlowAction [
	^ aPhlowAction
		menuDisableIfPresent: [ :aBlock | aBlock value ]
		ifAbsent: [ false ]
]

{ #category : 'support' }
GtLWorkbenchActionsExamples >> menu: theActions at: anId [
	^ theActions detect: [ :each | each id = anId ]
]

{ #category : 'support' }
GtLWorkbenchActionsExamples >> menuItemOf: aPhlowAction [
	"The menu item a dropdown shows for a phlow action."

	| anItem |
	aPhlowAction asMenuItem: [ :aMenuItem | anItem := aMenuItem ] withHostElement: BlElement new.
	^ anItem
]

{ #category : 'examples' }
GtLWorkbenchActionsExamples >> menuItemsOfAStoppedWorkSession [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-4 agent-workbench/client-7.2 every kind a state can allow is an action of the work session, Create is not, and each start of the agent also in the other run mode; a refused one carries its reason and asks nothing; an allowed one whose plan deletes asks for confirmation'>
	| aWorkSession theActions anAction |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	theActions := aWorkSession menuItems.
	self
		assert: ((theActions select: [ :each | each runModeChoice isNil ])
				collect: [ :each | each kind key ]) asArray
		equals: ((aWorkSession workbench registry gatedKinds
				select: [ :each | each hasMenuItem ]) collect: #key) asArray.
	self
		assert: ((theActions reject: [ :each | each runModeChoice isNil ])
				collect: [ :each | each menuItemId ]) asArray
		equals: #(#'work-session-action-startAndContinue-acp' #'work-session-action-newConversation-acp' #'work-session-action-continueConversation-acp').
	self assert: (theActions noneSatisfy: [ :each | each kind key = #create ]).
	anAction := theActions detect: [ :each | each kind key = #stopImage ].
	self assert: anAction isAllowed not.
	self
		assert: (anAction refusalReason
				beginsWith: 'Stop image needs Running, Running (adopted), Starting, Startup failed, Not responding or Descriptor problem (now Stopped').
	self
		assert: (theActions detect: [ :each | each kind key = #startImage ]) isAllowed.
	self
		assert: ((theActions select: #needsConfirmation) collect: [ :each | each kind key ])
				asArray
		equals: #(#delete #deleteWithAgentFolder).
	^ theActions
]

{ #category : 'examples' }
GtLWorkbenchActionsExamples >> menuItemsSayWhatAClickDoes [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.7 the Lifecycle and Actions items show what a click does: play runs at once and opens nothing, playinspect runs the kind''s own action and opens its page, no icon and a label that ends with … pins the submenu with the plan, for a kind that asks for it or a plan that loses work; the Menu items view says it too'>
	| aStopped aRunning theItems |
	aStopped := GtLWorkbenchLifecycleExamples new stoppedWorkSessionWithOwnChanges.
	aRunning := GtLWorkbenchExamples new createdWorkSession.
	theItems := (self menuOf: aStopped from: GtLWorkSessionLifecycleTarget)
			, (self menuOf: aStopped from: GtLWorkSessionActionTarget)
			select: [ :each | each id beginsWith: 'work-session-action-' ].
	self
		assert: (aStopped menuItems , aRunning menuItems
				select: [ :each | each isAllowed ]
				thenCollect: [ :each | each key -> each menuIconName ]) asSet
		equals: {#startImage -> #play.
				#refreshImage -> #empty.
				#updateImage -> #empty.
				#changeCodePolicy -> #playinspect.
				#delete -> #empty.
				#deleteWithAgentFolder -> #empty.
				#startAndContinue -> #play.
				#refreshConfiguration -> #play.
				#stopImage -> #play.
				#killImage -> #empty.
				#stopAgent -> #play.
				#openAGtWindow -> #play.
				#closeWorlds -> #play.
				#startMcpServer -> #play.
				#stopWithoutSaving -> #empty.
				#shutdown -> #empty} asSet.
	self
		assert: (aRunning menuItems detect: [ :each | each key = #killImage ]) needsConfirmation.
	self
		assert: (self previewOf: (self menu: theItems at: #'work-session-action-delete'))
		equals: nil.
	self
		assert: (self menu: theItems at: #'work-session-action-delete') label asString
		equals: 'Delete…'.
	self
		assert: (theItems
				select: [ :each | each menuItemPinSubmenuIfPin: [ true ] ifNone: [ false ] ]
				thenCollect: [ :each | each id ]) asSet
		equals: (aStopped menuItems
				select: [ :each | each isAllowed and: [ each menuBehaviour = #showsItsPlan ] ]
				thenCollect: [ :each | (#'work-session-action-' , each key) asSymbol ])
				asSet.
	self
		assert: (aStopped menuItems detect: [ :each | each key = #delete ]) menuBehaviourText
		equals: 'shows its plan first'.
	^ theItems
]

{ #category : 'examples' }
GtLWorkbenchActionsExamples >> menuItemsViewSaysWhyNotWithoutTheStateItsBadgeShows [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.15 the Menu items view says why an operation is refused without the state the badge beside it shows; the refusal elsewhere still names the state'>
	| aRunning aRetry |
	aRunning := GtLWorkbenchExamples new createdWorkSession.
	aRetry := aRunning menuItems detect: [ :each | each key = #retry ].
	self assert: aRetry isAllowed not.
	self
		assert: (aRetry refusalReason endsWith: ' (now ' , aRunning status label , ')').
	self assert: aRetry whyNotText equals: 'needs Incomplete'.
	self
		assert: (aRunning menuItems detect: [ :each | each key = #stopImage ]) whyNotText
		equals: ''.
	^ aRetry
]

{ #category : 'support' }
GtLWorkbenchActionsExamples >> menuOf: anObject from: aTargetClass [
	"The actions the menu built by menuItemsForObject:fromTarget: shows."

	^ Array
		streamContents: [ :aStream | 
			aTargetClass default
				actionsForObject: anObject
				do: [ :each | aStream nextPut: each ] ]
]

{ #category : 'examples' }
GtLWorkbenchActionsExamples >> menuTooltipsNameTheGroupsOfTheirMenu [
	<gtExample>
	<return: #Array>
	<gtLRequirement: 'agent-workbench/request-4.7 the tooltips of the Lifecycle and Actions dropdowns name the groups each holds, in their order'>
	| aWorkSession theTooltips |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	theTooltips := {(aWorkSession gtLifecycleDropdownFor: GtPhlowAction noAction)
				tooltipText.
			(aWorkSession gtActionsDropdownFor: GtPhlowAction noAction) tooltipText}
			collect: [ :each | each asString ].
	self
		assert: theTooltips
		equals: #('Lifecycle: Start, Stop, Processes, Installation and Removal' 'Actions: Inspection, Operation, Agent, Worlds and Problems').
	^ theTooltips
]

{ #category : 'examples' }
GtLWorkbenchActionsExamples >> newSessionItemsThatOpenTheFormEndWithAnEllipsis [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.15 New session ends with … wherever it opens the form, as Continue in a new work session… does: the Actions menu, the toolbar and the Start card'>
	| aWorkbench |
	aWorkbench := GtLWorkbenchScripterExamples new workbenchWithTwoSessions.
	self
		assert: (aWorkbench gtNewSessionActionFor: GtPhlowAction noAction) label asString
		equals: 'New session…'.
	self
		assert: (GtLWorkSessionRequestElement newSessionButtonOn: aWorkbench) label asString
		equals: 'New session…'.
	^ aWorkbench
]

{ #category : 'support' }
GtLWorkbenchActionsExamples >> previewOf: aPhlowAction [
	^ aPhlowAction
		menuItemPreviewIfPresent: [ :aPreview | aPreview value ]
		ifAbsent: [ nil ]
]

{ #category : 'examples' }
GtLWorkbenchActionsExamples >> refusedItemsSayInAFewWordsWhy [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.15 a short refusal of every state fits beside its item: the agent''s condition says what unblocks it, a long state name is shortened'>
	<gtLRequirement: 'agent-workbench/request-4.7 a refused kind is a disabled menu item with a few words why beside it: the one state it needs, or for a kind several states allow, the state it is not allowed in, or what it needs that is missing; its refusal reason says it in full'>
	| aRunning aStopped theReasons theSessions theAllReasons |
	aRunning := GtLWorkbenchExamples new createdWorkSession.
	aStopped := GtLWorkbenchExamples new stoppedWorkSession.
	theReasons := Dictionary new.
	(aRunning menuItems , aStopped menuItems
		select: [ :each | each runModeChoice isNil ])
		do: [ :each | 
			each shortRefusalReason
				ifNotNil: [ :aReason | theReasons at: each key , ' ' , each workSession status state key put: aReason ] ].
	self assert: (theReasons at: 'startImage running') equals: 'not while Running'.
	self assert: (theReasons at: 'stopImage stopped') equals: 'not while Stopped'.
	self
		assert: (theReasons at: 'startAndContinue running')
		equals: 'needs Stopped'.
	self
		assert: (theReasons at: 'suspendRestoredProcesses running')
		equals: 'nothing restored'.
	self
		assert: (theReasons at: 'continueConversation running')
		equals: 'stop the agent first'.
	theSessions := {aRunning.
			aStopped.
			GtLWorkbenchExamples new crashedImageWithLiveAgent.
			GtLWorkbenchExamples new unresponsiveImage.
			GtLWorkbenchExamples new brokenDescriptorIsAProblemRow}.
	theAllReasons := theSessions
			flatCollect: [ :aWorkSession | aWorkSession menuItems collect: [ :each | each shortRefusalReason ] ].
	self
		assert: (theAllReasons reject: [ :each | each isNil or: [ each size <= 24 ] ]) asArray
		equals: #().
	self
		assert: ((theSessions flatCollect: [ :aWorkSession | aWorkSession menuItems ])
				allSatisfy: [ :each | each shortRefusalReason isNil = each refusalReason isNil ]).
	^ theReasons
]

{ #category : 'examples' }
GtLWorkbenchActionsExamples >> runAndInspectInThePlanSubmenuOpensTheRunningOperation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.7 the plan submenu of a Lifecycle item submits the plan it shows: Run and inspect runs it and opens the operation in the next pane to follow its steps'>
	| aWorkSession aScripter aSubmenu aShownPlan anOperation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aScripter := GtLWorkbenchScripterExamples new toolOn: aWorkSession.
	aSubmenu := GtLWorkbenchScripterExamples new openLifecycleSubmenuOf: #shutdown in: aScripter.
	aShownPlan := aSubmenu plan.
	self assert: aShownPlan isPlan.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Run and inspect';
				onSpaceRoot;
				id: #'plan-run-and-inspect' ].
	aScripter pulseUntilReady.
	anOperation := aWorkSession operations last.
	self assert: anOperation == aShownPlan.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: anOperation requestedBy equals: 'lifecycle menu'.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	self assert: aScripter element pages size equals: 2.
	self
		assert: (aScripter element pages last contentElement query // GtInspector) anyOne
				objectHolder object
		equals: anOperation.
	^ aScripter

]

{ #category : 'support' }
GtLWorkbenchActionsExamples >> runInThePlanPane: aPlan of: aWorkSession [
	"Opens aPlan in the inspector, clicks Run while the scheduler is stepped, so the operation is still pending when the pane updates, then runs it to the end. Answers the tab labels at Run and the texts of each tab afterwards."

	| aScheduler aScripter theLabels theTexts |
	aWorkSession workbench system
		scheduler: (aScheduler := GtLSteppedScheduler new).
	aScripter := GtLWorkbenchScripterExamples new
			scripterOn: (GtInspectorTool forObject: aPlan)
			model: aWorkSession workbench.
	aScripter pulseUntilReady.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Run the plan';
				id: #'run-plan' ].
	aScripter pulseUntilReady.
	theLabels := ((aScripter element query // BrTab) all
			collect: [ :each | each label asString ]) asArray.
	[ aScheduler pending isEmpty ] whileFalse: [ aScheduler runNext ].
	aScripter pulseUntilReady.
	theTexts := Dictionary new.
	(aScripter element query // BrTab) all
		do: [ :aTab | 
			(#('Outcome' 'Failure') includes: aTab label asString)
				ifTrue: [ aTab viewModel select.
					aScripter pulseUntilReady.
					theTexts
						at: aTab label asString
						put: ((aScripter element query // BrColumnedList) all
								flatCollect: [ :aList | (aList query // BlTextElement) all collect: [ :each | each text asString ] ])
								asArray ] ].
	^ theLabels -> theTexts
]

{ #category : 'examples - confirmation' }
GtLWorkbenchActionsExamples >> runInThePlanPaneShowsTheFailureWhenItFails [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 when the confirmed plan fails, its pane shows the failure and the outcome, not only the step states'>
	| aWorkSession aPlan aResult |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aPlan := (aWorkSession menuItems detect: [ :each | each key = #delete ]) plan.
	(aWorkSession installation directory / 'pharo-local' / 'iceberg' / 'feenkcom'
		/ 'gtoolkit' / '.git') ensureCreateDirectory.
	aWorkSession system host processes shortOutputs
		at: 'stash list'
		put: 'stash@{0}: WIP on main'.
	aResult := self runInThePlanPane: aPlan of: aWorkSession.
	self assert: aPlan isFailed description: [ aPlan summary ].
	self assert: ((aResult value at: 'Outcome') includes: 'failed').
	self
		assert: ((aResult value at: 'Failure')
				anySatisfy: [ :each | each includesSubstring: 'has stashed changes' ]).
	^ aResult
]

{ #category : 'examples - confirmation' }
GtLWorkbenchActionsExamples >> runInThePlanPaneShowsTheOutcomeWhenItEnds [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 the plan pane where the user confirms has an Outcome tab before Run, and after Run it shows how the operation ended'>
	| aWorkSession aPlan aResult |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aPlan := (aWorkSession menuItems detect: [ :each | each key = #delete ]) plan.
	aResult := self runInThePlanPane: aPlan of: aWorkSession.
	self assert: aPlan isDone description: [ aPlan summary ].
	self assert: (aResult key includesAll: #('Plan' 'Outcome' 'Failure')).
	self assert: (aResult key indexOf: 'Plan') < (aResult key indexOf: 'Outcome').
	self assert: ((aResult value at: 'Outcome') includes: 'done').
	self assert: ((aResult value at: 'Failure') includes: 'none: Delete done').
	^ aResult
]

{ #category : 'fixtures' }
GtLWorkbenchActionsExamples >> startupFailedWorkSession [
	"A work session whose image reported a fatal startup step: its header offers Debug startup."

	<gtExample>
	<return: #GtLWorkSession>
	| aWorkSession |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	(GtLStartupStatus readFromDirectory: aWorkSession directory)
		step: 'Start MCP server (mcp)'
			state: #failed
			fatal: true
			message: 'port 8300 is taken';
		state: #failed;
		writeToDirectory: aWorkSession directory.
	aWorkSession workbench monitor probe: aWorkSession.
	self
		assert: aWorkSession status state
		equals: GtLWorkSessionState startupFailed.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchActionsExamples >> stopImageFromTheActions [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.7 Stop image is an item of the Stop group of the Lifecycle menu: it runs at once from the header''s Lifecycle dropdown, with no plan in between'>
	| aWorkSession aScripter anOperation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aScripter := GtLWorkbenchScripterExamples new toolOn: aWorkSession.
	GtLWorkbenchScripterExamples new clickLifecycleAction: #stopImage in: aScripter.
	anOperation := aWorkSession operations last.
	self assert: anOperation kindKey equals: #stopImage.
	self assert: anOperation isDone.
	self assert: anOperation requestedBy equals: 'lifecycle menu'.
	self assert: aScripter element pages size equals: 1.
	self
		assert: (aWorkSession system host processes processesOfKind: #image) isEmpty.
	^ aScripter
]

{ #category : 'examples - confirmation' }
GtLWorkbenchActionsExamples >> stopThatLosesWorkAsksForConfirmationWithItsPlan [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 agent-workbench/client-10.1 agent-workbench/rule-13 confirmation is decided by the plan: Stop image, Stop without saving and Shut down keep the work both with a save and with a quit without saving, so they run at once; they ask first, as Kill does, only when the unsaved work cannot be kept'>
	| aWorkSession theAsking aStopPlan |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	theAsking := [ ((aWorkSession menuItems
			select: [ :each | each needsConfirmation ]) collect: [ :each | each key ])
			asArray ].
	self
		assert: (theAsking value includesAny: #(#stopImage #stopWithoutSaving #shutdown))
				not.
	self assert: (theAsking value includes: #killImage).
	aWorkSession := GtLWorkbenchMcpToolsExamples new
			unresponsiveWorkSessionWhoseUnsavedWorkCannotBeRead.
	self
		assert: (theAsking value
				includesAll: #(#stopImage #stopWithoutSaving #shutdown #killImage)).
	aStopPlan := (aWorkSession menuItems detect: [ :each | each key = #stopImage ])
			plan.
	self assert: aStopPlan plan losesWork.
	self
		assert: (aStopPlan steps detect: [ :each | each losesWork ]) markerText
		equals: 'commit point, loses work'.
	^ aStopPlan
]

{ #category : 'fixtures' }
GtLWorkbenchActionsExamples >> stoppedImageOnlyWorkSession [
	"A stopped work session of the profile Image only: it has no agent, so no conversation to continue."

	| aWorkbench aWorkSession |
	aWorkbench := GtLWorkbenchScriptingExamples new workbench.
	aWorkSession := (aWorkbench
			create: (aWorkbench newRequest profile: (aWorkbench profileNamed: 'Image only')))
			workSession.
	self assert: aWorkSession stopImage isDone.
	self assert: aWorkSession hasAgent not.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchActionsExamples >> theCopyAJournalReadingKeepsOfALiveOperationOpensItsTabs [
	"While this image runs an operation, the reading of its work session's journal keeps the copy it read, which has no work session, since the live operation is the one listed. Inspected, that copy opens its tabs; they do not update."

	<gtExample>
	<return: #GtLWorkSessionOperation>
	| aWorkSession aCopy |
	aWorkSession := GtLWorkbenchExamples new workSessionWithConversation.
	self assert: aWorkSession operations notEmpty.
	aCopy := (aWorkSession operationTarget readings
			flatCollect: [ :each | each operations ])
			detect: [ :each | each workSession isNil ].
	self assert: (aWorkSession operations includes: aCopy) not.
	#(#gtPlanFor: #gtOutcomeFor: #gtTraceFor: #gtFailureFor:)
		do: [ :each | 
			self
				assert: (GtPhlowViewTester new
						testView: (aCopy perform: each with: GtPhlowEmptyView new)) isOk ].
	^ aCopy
]

{ #category : 'examples' }
GtLWorkbenchActionsExamples >> theTabsOfAnOperationHaveAnOrderOfTheirOwn [
	"No two tabs of an operation share a priority, so they keep the order its class comment says: a done one shows what it did first, a failed one why it failed."

	<gtExample>
	<return: #GtLWorkSessionOperation>
	| aFailed aDone theTitles |
	theTitles := [ :anOperation | 
		| theViews |
		theViews := #(#gtPlanFor: #gtPlanDetailsFor: #gtBasisFor: #gtStepsFor: #gtOutcomeFor: #gtTraceFor: #gtFailureFor:)
				collect: [ :each | anOperation perform: each with: GtPhlowEmptyView new ].
		self
			assert: (theViews collect: [ :each | each priority ] as: Set) size
			equals: theViews size.
		((theViews asSortedCollection: [ :a :b | a priority < b priority ])
			collect: [ :each | each title asString ]) asArray ].
	aDone := GtLWorkbenchExamples new workSessionWithConversation operations
			detect: [ :each | each isDone ].
	self
		assert: (theTitles value: aDone)
		equals: #('Plan' 'Plan details' 'Basis' 'Steps' 'Outcome' 'Trace' 'Failure').
	aFailed := GtLWorkbenchExamples new failedLaunch.
	self assert: aFailed isFailed.
	self
		assert: (theTitles value: aFailed)
		equals: #('Failure' 'Outcome' 'Plan' 'Plan details' 'Basis' 'Steps' 'Trace').
	^ aDone
]

{ #category : 'examples' }
GtLWorkbenchActionsExamples >> toolbarIsBuiltFromTheMenuItems [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-4 agent-workbench/rule-14 agent-workbench/request-4.7 the work session header shows the allowed header kinds as buttons (one source of actions), each an item of the Lifecycle dropdown with the same label; the other lifecycle kinds (Delete among them) are only in the Lifecycle dropdown, where Delete shows its plan and deletes only on Run in its submenu, asked by the Lifecycle menu'>
	| aWorkSession aDirectory aScripter aHeader anOperation |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aDirectory := aWorkSession directory.
	aScripter := GtLWorkbenchScripterExamples new toolOn: aWorkSession.
	aHeader := GtLWorkbenchScripterExamples new headerIn: aScripter.
	self
		assert: aHeader toolbarIds asArray
		equals: (aWorkSession headerMenuItems collect: [ :each | each key ]) asArray.
	self
		assert: aHeader toolbarIds asArray
		equals: #(#startAndContinue #startImage).
	self assert: (aHeader lifecycleIds includesAll: aHeader toolbarIds).
	GtLWorkbenchScripterExamples new clickLifecycleAction: #delete in: aScripter.
	self assert: aDirectory exists not.
	anOperation := aWorkSession operations last.
	self assert: anOperation kindKey equals: #delete.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: anOperation requestedBy equals: 'lifecycle menu'.
	self assert: aScripter element pages size equals: 1.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchActionsExamples >> workSessionMenuHasEveryKindAndTheExtraActions [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-4 agent-workbench/client-9.2 the work session''s Actions menu (menuItemsForObject:fromTarget:) has one item per kind a state can allow that the Lifecycle menu does not offer, so no kind is in both menus, and the extra actions: folders, resume line, journal; a refused kind is a disabled item with a few words why; no item repeats a kind'>
	| aWorkSession theActions theLifecycleActions aRetry |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	theActions := self menuOf: aWorkSession from: GtLWorkSessionActionTarget.
	theLifecycleActions := self
			menuOf: aWorkSession
			from: GtLWorkSessionLifecycleTarget.
	self
		assert: (theActions count: [ :each | each id beginsWith: 'work-session-action-' ])
		equals: aWorkSession actionsMenuItems size.
	self
		assert: ((theActions collect: [ :each | each id ]) asSet
				intersection: (theLifecycleActions collect: [ :each | each id ]) asSet)
				isEmpty.
	self
		assert: (theActions count: [ :each | each id beginsWith: 'work-session-action-' ])
				+ (theLifecycleActions
						count: [ :each | each id beginsWith: 'work-session-action-' ])
		equals: (aWorkSession workbench registry gatedKinds
				select: [ :each | each hasMenuItem ]) size
				+ (aWorkSession menuItems count: [ :each | each runModeChoice notNil ]).
	self
		assert: (theActions
				noneSatisfy: [ :each | 
					each id = #'work-session-action-create'
						or: [ each id = #'work-session-open-world' ] ]).
	self
		assert: ((theActions collect: [ :each | each id ])
				includesAll: #(#'work-session-session-folder' #'work-session-agent-folder' #'work-session-copy-resume-line' #'work-session-journal' #'work-session-action-openAGtWindow')).
	aRetry := aWorkSession actionsMenuItems
			detect: [ :each | each key = #openAGtWindow ].
	self assert: aRetry isAllowed not.
	self
		assert: (self
				isDisabled: (self menu: theActions at: #'work-session-action-openAGtWindow')).
	self
		assert: (self
				previewOf: (self menu: theActions at: #'work-session-action-openAGtWindow'))
		equals: aRetry shortRefusalReason.
	self assert: aRetry shortRefusalReason equals: 'not while Stopped'.
	self
		assert: (self previewOf: (self menu: theActions at: #'work-session-session-folder'))
		equals: ''.
	^ theActions
]

{ #category : 'examples' }
GtLWorkbenchActionsExamples >> workbenchMenuOffersItsActions [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-2.5 agent-workbench/client-13.1 the workbench''s actions menu has New session, Stop all, Delete unused and the workbench image''s tools and agent; Open the workbench agent is disabled and says why until the tools are served; Stop all opens its plan first, and Run shuts the sessions down, asked by the actions menu'>
	| aWorkSession aWorkbench theActions aStopAll anElement aPlan |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	theActions := self menuOf: aWorkbench from: GtLWorkbenchActionTarget.
	self
		assert: ((theActions collect: [ :each | each id ]) first: 6) asArray
		equals: #(#'workbench-new-session' #'workbench-continue-conversation' #'workbench-stop-all' #'workbench-delete-unused' #'workbench-serve-workbench-tools' #'workbench-open-workbench-agent').
	self
		assert: (self isDisabled: (self menu: theActions at: #'workbench-open-workbench-agent')).
	self
		assert: (self previewOf: (self menu: theActions at: #'workbench-open-workbench-agent'))
		equals: 'serve the workbench MCP tools first'.
	aStopAll := self menu: theActions at: #'workbench-stop-all'.
	self assert: (self isDisabled: aStopAll) not.
	self assert: (self previewOf: aStopAll) equals: ''.
	self assert: aStopAll label asString equals: 'Stop all…'.
	anElement := BlElement new.
	anElement when: GtPhlowObjectToSpawn do: [ :anEvent | aPlan := anEvent object ].
	aStopAll actionBlock cull: anElement.
	self assert: aPlan isPlan.
	self assert: aPlan liveWorkSessions asArray equals: {aWorkSession}.
	self assert: aWorkSession submissions lastOperation kindKey equals: #create.
	aPlan runInBackground.
	self assert: aWorkSession submissions lastOperation kindKey equals: #shutdown.
	self
		assert: aWorkSession submissions lastOperation requestedBy
		equals: 'actions menu'.
	self assert: aPlan left isEmpty.
	self assert: (self isDisabled: aStopAll).
	^ aPlan
]

{ #category : 'examples' }
GtLWorkbenchActionsExamples >> workbenchMenuRefusalsSayTheirFirstClause [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.15 a refusal beside a disabled item of the workbench''s Actions menu says its first clause, as its siblings do, and keeps a time or a path whole'>
	| aWorkbench |
	aWorkbench := GtLWorkbenchScripterExamples new workbenchWithTwoSessions.
	self
		assert: (self
				previewOf: (aWorkbench gtLogInWorkbenchAgentActionFor: GtPhlowAction noAction))
		equals: 'no Claude login'.
	self
		assert: (self
				previewOf: (aWorkbench gtOpenWorkbenchAgentActionFor: GtPhlowAction noAction))
		equals: 'serve the workbench MCP tools first'.
	self
		assert: (aWorkbench
				menuReasonOf: 'another GT image manages these work sessions: it runs in /tmp/a, last seen 10:00:00; quit it to manage them here')
		equals: 'another GT image manages these work sessions'.
	^ aWorkbench
]
