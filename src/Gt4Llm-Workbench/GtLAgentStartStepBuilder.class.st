"
I build the steps that launch the agent of a work session for New conversation, Continue the conversation, Start and continue, and Create: a pending run, the launch mode's start steps, which record the outcome, and the manager hooks after the launch. A run still pending when the operation ends is recorded as failed. Continuing a live run whose launch mode takes prompts (ACP) sends the prompt into that run instead of launching a new one.
"
Class {
	#name : 'GtLAgentStartStepBuilder',
	#superclass : 'GtLOperationStepBuilder',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'building' }
GtLAgentStartStepBuilder >> addLaunchStepsTo: anOperation launch: anAgentLaunch [
	| aRun |
	(workSession launchMode hasAgent not or: [ workSession spec agentKind isNil ])
		ifTrue: [ ^ self ].
	(self promptsTheLiveRunFor: anAgentLaunch)
		ifTrue: [ ^ workSession spec launchMode
				addPromptStepsTo: anOperation
				for: workSession
				run: workSession currentRun
				prompt: (workSession promptFor: anAgentLaunch prompt) ].
	aRun := GtLAgentRun new.
	(anOperation
		addStep: 'Prepare launch'
		do: [ :aStep | 
			| aLaunch aFolderMessage |
			aLaunch := workSession agent launchToRun: anAgentLaunch.
			workSession agent prepare: aRun for: aLaunch.
			anOperation
				addEndAction: [ :anEndedOperation | workSession agent recordOutcomeOf: aRun after: anEndedOperation ].
			aFolderMessage := workSession spec agentKind
					prepareAgentFolderFor: aRun
					in: workSession.
			aStep
				message: (aLaunch isContinuation = anAgentLaunch isContinuation
						ifTrue: [ '' ]
						ifFalse: [ 'the conversation was never prompted, so a new one starts; ' ])
						, (workSession spec launchMode
								prepare: aRun
								in: workSession
								launch: aLaunch)
						, (aFolderMessage ifEmpty: [ '' ] ifNotEmpty: [ '; ' , aFolderMessage ]).
			workSession writeDescriptor ])
		intent: 'adds a pending run with the prompt and its MCP configuration, and prepares the agent folder for it when the agent kind says so; a run still pending at the end is recorded as failed; continuing a conversation that was never prompted starts a new one'.
	workSession spec launchMode
		addStartStepsTo: anOperation
		for: workSession
		run: aRun.
	workSession spec managerHooks
		do: [ :each | each addAfterAgentLaunchStepsTo: anOperation for: workSession ]
]

{ #category : 'accessing' }
GtLAgentStartStepBuilder >> label [
	^ 'Agent start'
]

{ #category : 'building' }
GtLAgentStartStepBuilder >> promptsTheLiveRunFor: anAgentLaunch [
	"Continuing a live run goes into it when its launch mode can: the run, its chat and its adapter stay. Without a prompt there is nothing to send."

	^ anAgentLaunch isContinuation
		and: [ workSession spec launchMode
				canPromptTheLiveRun: workSession currentRun
				in: workSession ]

]
