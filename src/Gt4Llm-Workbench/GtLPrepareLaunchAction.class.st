"
I am Prepare launch, the step that makes the pending run of an agent launch before the run mode starts it.

When I run, I:
- fail when the agent kind says the launch cannot start now ({{gtMethod:GtLAgentKind>>#launchRefusalIn:continuing:for:}}), such as a new Codex conversation in a Terminal while the run of another work session in its folder has not told its id;
- add a pending run ({{gtClass:GtLAgentRun}}) for a new conversation or a continuation, with the prompt I hold ({{gtClass:GtLAgentPromptAction}}); continuing a conversation that was never prompted starts a new one, and my message says so;
- record the MCP servers the run gives the agent and, for Codex, the agent's own servers that {{gtClass:GtLReadOwnMcpServersAction}} read just before me (my parameter ownMcpServers, a reference to its output);
- let the agent kind write what the run needs in the agent folder ({{gtMethod:GtLAgentKind>>#prepareAgentFolderFor:in:}}) and the run mode write the run's own files, such as its wrapper script or its ACP request ({{gtMethod:GtLAgentRunMode>>#prepare:in:launch:}}).

My output launchId names the run for the start steps after me ({{gtMethod:GtLAgentRunAction class>>#launchStep:}}). A run still pending when the operation ends is recorded as failed, and what the run mode started for it is stopped ({{gtMethod:GtLWorkSessionAgent>>#recordOutcomeOf:after:}}). When the agent image could not write the workbench's agent configuration, my message says that the agent starts without it and that Refresh configuration writes it again.

The planner makes me with {{gtMethod:GtLPrepareLaunchAction class>>#launch:prompt:}}.
"
Class {
	#name : 'GtLPrepareLaunchAction',
	#superclass : 'GtLAgentPromptAction',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'declaring' }
GtLPrepareLaunchAction class >> hostIntent [
	"Prepare launch writes the run's wrapper script and the hook commands."

	^ #writeScripts
]

{ #category : 'declaring' }
GtLPrepareLaunchAction class >> jsonType [
	^ 'agent.prepareLaunch'
]

{ #category : 'instance creation' }
GtLPrepareLaunchAction class >> launch: anAgentLaunch prompt: aDictionary [
	"The prompt as the planner planned it (aDictionary: prompt, or setupResult), and the prompt asked for."

	^ (self
		with: (Dictionary new
				at: 'continuation' put: anAgentLaunch isContinuation;
				at: 'askedPrompt' put: (anAgentLaunch prompt ifNil: [ '' ]);
				yourself))
		in: [ :anAction | 
			anAgentLaunch mcpServiceName
				ifNotNil: [ :aName | anAction at: 'mcpServiceName' put: aName ].
			aDictionary keysAndValuesDo: [ :aKey :aValue | anAction at: aKey put: aValue ].
			anAction ]
]

{ #category : 'declaring' }
GtLPrepareLaunchAction class >> outputs [
	^ #('launchId')
]

{ #category : 'declaring' }
GtLPrepareLaunchAction class >> parameters [
	^ super parameters
		, {GtLActionParameter named: #continuation kind: #boolean.
				GtLActionParameter named: #mcpServiceName kind: #string.
				GtLActionParameter named: #ownMcpServers kind: #json}
]

{ #category : 'accessing' }
GtLPrepareLaunchAction >> agentLaunch [
	| aLaunch |
	aLaunch := (self at: #continuation) = true
			ifTrue: [ GtLAgentLaunch continueConversationWith: (self at: #askedPrompt) ]
			ifFalse: [ GtLAgentLaunch newConversationWith: (self at: #askedPrompt) ].
	(self at: #mcpServiceName) ifNotNil: [ :aName | aLaunch onMcpServiceNamed: aName ].
	^ aLaunch
]

{ #category : 'accessing' }
GtLPrepareLaunchAction >> intent [
	^ 'adds a pending run with the prompt and its MCP configuration, and prepares the agent folder for it when the agent kind says so; a run still pending at the end is recorded as failed; continuing a conversation that was never prompted starts a new one'
]

{ #category : 'accessing' }
GtLPrepareLaunchAction >> label [
	^ 'Prepare launch'
]

{ #category : 'running' }
GtLPrepareLaunchAction >> performIn: aContext [
	"A launch the agent kind cannot start now fails before it makes its run, with the reason (GtLAgentKind>>#launchRefusalIn:continuing:for:): it is checked when the step runs, not when the plan is made, since another run may tell what it waits for in between."

	| aWorkSession anAgentKind anAgentLaunch aLaunch aRun aFolderMessage |
	aWorkSession := self workSessionIn: aContext.
	anAgentKind := aWorkSession spec agentKind.
	anAgentLaunch := self agentLaunch.
	aLaunch := aWorkSession agent launchToRun: anAgentLaunch.
	(anAgentKind
		launchRefusalIn: aWorkSession spec runMode
		continuing: aLaunch isContinuation
		for: aWorkSession) ifNotNil: [ :aReason | ^ aContext failWith: aReason ].
	aRun := GtLAgentRun new.
	(self at: #ownMcpServers)
		ifNotNil: [ aRun mcpServers
				ownServers: (GtLAgentOwnMcpServers
						fromDictionary: (self valueOf: #ownMcpServers in: aContext)) ].
	aWorkSession agent
		prepare: aRun
		for: aLaunch
		prompt: (self promptIn: aContext).
	aRun mcpServers
		givenNames: ((anAgentKind mcpServersOf: aRun in: aWorkSession)
				collect: [ :each | each serverNameIn: aWorkSession ]).
	aContext output: 'launchId' put: aRun launchId.
	aContext
		addEndAction: [ :anEndedOperation | aWorkSession agent recordOutcomeOf: aRun after: anEndedOperation ].
	aFolderMessage := anAgentKind prepareAgentFolderFor: aRun in: aWorkSession.
	aContext
		message: (aLaunch isContinuation = anAgentLaunch isContinuation
				ifTrue: [ '' ]
				ifFalse: [ 'the conversation was never prompted, so a new one starts; ' ])
				, (aWorkSession spec runMode
						prepare: aRun
						in: aWorkSession
						launch: aLaunch)
				, (aFolderMessage ifEmpty: [ '' ] ifNotEmpty: [ '; ' , aFolderMessage ])
				, (aWorkSession agentConfigurationFailure
						ifNil: [ '' ]
						ifNotNil: [ :aFailure | 
							'; the agent starts without the workbench''s configuration: ' , aFailure
								, '; Refresh configuration writes it again' ]).
	aWorkSession writeDescriptor
]
