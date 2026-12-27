"
I am a lifecycle hook: a part of a work session's spec that adds typed actions to its plans at fixed points of its lifecycle.

A client uses me to have the workbench image do work of its own for a work session, such as starting a daemon, running a setup or taking a snapshot before the image stops, as steps of the operations: they are shown before they run, journaled, checked and undone like any other step. My points ({{gtMethod:GtLLifecycleHook class>>#points}}) are before an installation is copied, before every start (after the ports are reserved), once the image is ready (its control channel connected), after the agent launch, before the image stops, and when the workbench image resumes an image that restarted itself after a self-update.

How to use me:
- Subclass me, answer typed actions ({{gtClass:GtLAction}}, with vendor.name types) at a point in {{gtMethod:GtLLifecycleHook>>#actionsAt:for:}}, and add an instance to a spec's lifecycle hooks ({{gtMethod:GtLWorkSessionSpec>>#lifecycleHooks:}}). {{gtClass:GtLSetupThenPromptHook}} is the built-in one; {{gtClass:GtLPreCopyHook}} is the kind a copy of an installation keeps, asked only before the copy.
- actionsAt:for: is asked while a plan is made, possibly several times and in the UI process: answer actions only and do no work; the actions do it when they run.
- {{gtMethod:GtLLifecycleHook>>#imageArgumentsFor:}} adds words to the image's command line, and {{gtMethod:GtLLifecycleHook>>#promptFor:given:}} may change the first prompt.

The spec ({{gtClass:GtLWorkSessionSpec}}) persists me as a typed record ({{gtClass:GtLTypedRecord}}) (role lifecycleHook), and the planners read the hooks as the fact lifecycleHooks ({{gtMethod:GtLWorkSessionPlanner>>#addLifecycleHookActionsAt:to:from:}}), so a plan shown before a hook changed is stale. A value one of my actions makes reaches a later operation only as a fact the action persisted, such as the setup result; an output reference names a step of the same plan only.

A hook never refuses an operation: a record that does not read back, or an entry that signals, adds nothing and is a problem of the work session ({{gtClass:GtLLifecycleHookProblem}}). An action that fails when it runs fails its operation, except before the image stops, where Stop goes on ({{gtMethod:GtLWorkSessionPlanner class>>#bestEffortPoints}}).
"
Class {
	#name : 'GtLLifecycleHook',
	#superclass : 'GtLTypedRecord',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'testing' }
GtLLifecycleHook class >> isAbstract [
	^ self == GtLLifecycleHook
]

{ #category : 'persistence' }
GtLLifecycleHook class >> jsonRole [
	^ #lifecycleHook
]

{ #category : 'accessing' }
GtLLifecycleHook class >> points [
	"Where a plan asks the lifecycle hooks for actions: before an installation is copied, after the agent launch, after the image is ready (its control channel connected), before every start (after the ports are reserved), before the image stops, and when the workbench image resumes an image that restarted itself after a self-update."

	^ #(#beforeCopy #afterAgentLaunch #afterImageReady #beforeEveryStart #beforeStop #resumeAfterSelfUpdate)
]

{ #category : 'actions' }
GtLLifecycleHook >> actionsAt: aPoint for: aWorkSession [
	"The typed actions (GtLAction) the plan runs at aPoint, one of my class's points; none by default, so a hook adds nothing where it has nothing to do. I am asked while a plan is built, before it is admitted, in the process that asks for the plan (from the UI, the UI process), and possibly several times for one operation: I only answer actions and do no work, which my actions do when they run. A hook that cannot answer (it signals) adds no actions and is a problem of the work session, never a refusal of the operation. A value one of my actions makes reaches a later operation as a fact that the action persists, never as an output reference."

	^ #()
]

{ #category : 'steps' }
GtLLifecycleHook >> imageArgumentsFor: aWorkSession [
	"Appended to the image's command line, after the startup script."

	^ #()
]

{ #category : 'prompting' }
GtLLifecycleHook >> promptFor: aPrompt given: aWorkSession [
	^ aPrompt
]
