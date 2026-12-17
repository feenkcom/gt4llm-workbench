"
I show Codex running through ACP: the request the manager writes for the session image names the Codex ACP client and its pinned adapter and carries Codex's own settings, an image without that client is refused before launch, the approvals and the sandbox become one mode of the adapter, the two Codex ACP profiles, and the header's properties of a Codex run. I use the fake session image of GtLWorkbenchAcpExamples.
"
Class {
	#name : 'GtLWorkbenchCodexAcpExamples',
	#superclass : 'Object',
	#instVars : [
		'acpExamples'
	],
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'support' }
GtLWorkbenchCodexAcpExamples >> acpExamples [
	^ acpExamples ifNil: [ acpExamples := GtLWorkbenchAcpExamples new ]
]

{ #category : 'support' }
GtLWorkbenchCodexAcpExamples >> acpWorkbench [
	| aWorkbench |
	aWorkbench := self acpExamples workbenchWithNpm: #installs.
	self acpExamples acpImageOf: aWorkbench.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchCodexAcpExamples >> codexAcpFolderHasNoCodexFiles [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 Codex through ACP gets its MCP servers with session/new and no trust entry, so Codex never reads the folder''s .codex: the workbench writes neither .codex/config.toml nor .codex/hooks.json there, also when the workbench writes hooks for Terminal runs'>
	| aWorkbench aRequest aWorkSession |
	aWorkbench := self acpWorkbench.
	aWorkbench settings codexWritesHooks: true.
	aRequest := self codexAcpRequestIn: aWorkbench.
	aWorkSession := (aWorkbench create: aRequest) workSession.
	self assert: aWorkSession spec agentKind settings writesHooks.
	self assert: (aWorkSession agentFolder directory / '.codex') exists not.
	self
		assert: (aWorkSession agentFolder ownedFiles keys
				noneSatisfy: [ :each | each beginsWith: '.codex' ]).
	self assert: (aWorkSession agentFolder directory / 'AGENTS.md') exists.
	^ aWorkSession
]

{ #category : 'support' }
GtLWorkbenchCodexAcpExamples >> codexAcpRequestIn: aWorkbench [
	"A request of the fake installation with Codex through ACP and settings of its own."

	| aRequest |
	aRequest := self acpExamples acpRequestIn: aWorkbench.
	aRequest
		useCodexThroughAcp;
		codexModel: 'gpt-5.5';
		codexReasoningEffort: 'high'.
	self assert: aRequest lastRefusal isNil.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchCodexAcpExamples >> codexAcpSettingsNameNoCodexFile [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 the Agent settings view of a Codex work session through ACP names no .codex file and no hooks, since the workbench writes none there; in a Terminal it names the .codex files the run gets'>
	| anAcpSession aTerminalSession theRows |
	anAcpSession := self codexAcpFolderHasNoCodexFiles.
	theRows := anAcpSession spec agentKind settings
			settingRowsFor: anAcpSession spec.
	self
		assert: (theRows
				noneSatisfy: [ :each | each anySatisfy: [ :aText | aText includesSubstring: '.codex' ] ]).
	self
		assert: (theRows detect: [ :each | each first = 'Hooks' ]) second
		equals: 'none in this run mode'.
	self
		assert: (anAcpSession gtAgentSettingsFor: GtPhlowEmptyView new) title
		equals: 'Agent settings'.
	aTerminalSession := GtLWorkbenchCodexExamples new
			codexWorkSessionWithSettings: [ :theSettings | theSettings codexWritesHooks: true ].
	theRows := aTerminalSession spec agentKind settings
			settingRowsFor: aTerminalSession spec.
	self
		assert: (theRows detect: [ :each | each first = 'Hooks' ]) fourth
		equals: '.codex/hooks.json'.
	^ anAcpSession
]

{ #category : 'examples' }
GtLWorkbenchCodexAcpExamples >> codexApprovalsAndSandboxBecomeOneModeOfTheAdapter [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 through ACP the Codex approvals and sandbox are one mode of codex-acp: read-only, workspace-write or agent-full-access; a combination no mode has gets the mode of its sandbox that never acts more freely (full access only without approvals), and the request''s notes say which'>
	| theModes aRequest |
	theModes := #(#('on-request' 'read-only') #('on-request' 'workspace-write') #('never' 'danger-full-access') #('never' 'read-only') #('never' 'workspace-write') #('on-request' 'danger-full-access'))
			collect: [ :each | 
				(GtLCodexSettings new
					approvalPolicy: each first;
					sandbox: each last;
					yourself) acpModeId ].
	self
		assert: theModes
		equals: #('read-only' 'workspace-write' 'agent-full-access' 'read-only' 'workspace-write' 'workspace-write').
	self assert: GtLCodexSettings new acpModeNote isNil.
	aRequest := self codexAcpRequestIn: self acpWorkbench.
	aRequest codexSandbox: 'danger-full-access'.
	self
		assert: (aRequest notes
				includes: 'through ACP Codex has no mode with approvals on-request and the sandbox danger-full-access: the run uses the mode workspace-write (approvals on-request, sandbox workspace-write)').
	aRequest codexApprovalPolicy: 'never'.
	self
		assert: (aRequest notes
				anySatisfy: [ :each | each beginsWith: 'through ACP Codex has no mode' ])
				not.
	self
		assert: aRequest spec agentKind settings acpModeId
		equals: 'agent-full-access'.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchCodexAcpExamples >> codexIdentityIsTheAcpSessionIdAndItsRolloutComesLater [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 Codex through ACP: the conversation id is the ACP session id, which codex-acp gives as the Codex thread id of the rollout; the rollout, written later, is found by that id and read; a continue through ACP loads the conversation by its id'>
	| aWorkbench aWorkSession aConversation aRollout aSessionExamples aFirstRun anOperation aJson |
	aWorkbench := self acpWorkbench.
	aWorkSession := (aWorkbench create: (self codexAcpRequestIn: aWorkbench))
			workSession.
	aConversation := aWorkSession currentConversation.
	self assert: aConversation identityMode equals: #captured.
	self
		assert: aConversation conversationId
		equals: (self acpExamples acpImageOf: aWorkbench) conversationId.
	self assert: aConversation transcriptFile isNil.
	aSessionExamples := GtLWorkbenchCodexSessionExamples new.
	aRollout := aSessionExamples
			rolloutIn: aWorkSession
			startingAt: 5
			id: aConversation conversationId.
	aSessionExamples
		write: {aSessionExamples
					sessionMetaOf: aConversation conversationId
					in: aWorkSession agentFolder directory fullName
					at: 5}
		to: aRollout.
	aWorkbench monitor tick.
	self assert: aConversation transcriptFile equals: aRollout.
	aFirstRun := aWorkSession currentRun.
	(self acpExamples acpImageOf: aWorkbench) restart.
	aWorkbench monitor probeAll.
	self assert: aFirstRun hasEnded.
	anOperation := aWorkSession
			launch: (GtLAgentLaunch continueConversationWith: 'And now?').
	self assert: anOperation isDone description: [ anOperation summary ].
	aJson := self requestJsonOf: aWorkSession.
	self assert: (aJson at: 'resume') equals: aConversation conversationId.
	self assert: (aJson at: 'client') equals: 'GtLACPCodexClient'.
	self assert: aWorkSession conversations size equals: 1.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchCodexAcpExamples >> codexProfilesThroughAcp [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 the built-in profiles GT release + Codex through ACP and GT local build + Codex through ACP give Codex through ACP in a GT window, with the codex-acp adapter pinned (a work session records it at its first launch), and the first sign-in type the workbench offers'>
	| aWorkbench theSpecs |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	theSpecs := #(#releaseWithCodexThroughAcp #localBuildWithCodexThroughAcp)
			collect: [ :aSelector | 
				| aProfile aSpec aReadBack |
				aProfile := GtLWorkbenchProfile perform: aSelector.
				self
					assert: (GtLWorkbenchProfile builtIns anySatisfy: [ :each | each name = aProfile name ]).
				self assert: aProfile template agentKind setup isNil.
				aSpec := (GtLWorkSessionRequest workbench: aWorkbench profile: aProfile)
						spec.
				self assert: aSpec agentKind class equals: GtLCodexAgentKind.
				self assert: aSpec launchMode class equals: GtLAcpLaunchMode.
				self assert: aSpec agentKind setup class equals: GtLPlainCodexSetup.
				self assert: aSpec initialWorlds equals: #oneMarkedWorld.
				self
					assert: (aSpec launchMode adapterFor: aSpec agentKind) installName
					equals: '@agentclientprotocol/codex-acp@2.14.1'.
				aReadBack := aSpec launchMode specCopy.
				self
					assert: (aReadBack adapterFor: aSpec agentKind) installName
					equals: '@agentclientprotocol/codex-acp@2.14.1'.
				aSpec ].
	self
		assert: (theSpecs collect: [ :each | each imageSource class ])
		equals: {GtLReleaseImageSource.
				GtLLocalBuildImageSource}.
	^ theSpecs
]

{ #category : 'examples' }
GtLWorkbenchCodexAcpExamples >> codexRequestNamesItsClientAndCarriesItsSettings [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 Codex through ACP: the request names the Codex ACP client and the pinned adapter codex-acp, which the work session records at its first launch; it carries the model, the reasoning effort as an option of the adapter, the approvals and the sandbox as its mode and the MCP servers for session/new; the start gives the adapter the CODEX_HOME the workbench reads; Claude Code''s own entries are not there'>
	| aWorkbench anOperation aWorkSession aRun aJson anEnvironment theServers |
	aWorkbench := self acpWorkbench.
	anOperation := aWorkbench create: (self codexAcpRequestIn: aWorkbench).
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	aRun := aWorkSession currentRun.
	aJson := self requestJsonOf: aWorkSession.
	self assert: (aJson at: 'client') equals: 'GtLACPCodexClient'.
	self
		assert: (aJson at: 'formatVersion')
		equals: GtLAcpSessionDriver requestFormat version.
	self
		assert: (aJson at: 'executable')
		equals: (GtLAcpAdapter codexAcp executableIn: aWorkSession) fullName.
	self assert: aRun agentVersion equals: 'codex-acp 2.14.1'.
	self
		assert: aWorkSession descriptorOnDisk spec launchMode adapter installName
		equals: '@agentclientprotocol/codex-acp@2.14.1'.
	self assert: (aJson at: 'model') equals: 'gpt-5.5'.
	self
		assert: ((aJson at: 'configOptions')
				collect: [ :each | (each at: 'id') -> (each at: 'value') ]) asArray
		equals: {'reasoning_effort' -> 'high'}.
	self assert: (aJson at: 'permissionMode') equals: 'workspace-write'.
	theServers := aJson at: 'mcpServers'.
	self assert: theServers size equals: 1.
	self assert: (theServers first at: 'url') equals: aWorkSession mcpService url.
	self
		assert: (#('effort' 'ultracode' 'language')
				anySatisfy: [ :each | aJson includesKey: each ]) not.
	anEnvironment := aWorkSession spec launchMode
			environmentFor: aRun
			in: aWorkSession.
	self
		assert: (anEnvironment at: 'CODEX_HOME')
		equals: (aWorkSession spec agentKind codexHomeIn: aWorkSession) fullName.
	self
		assert: ((self acpExamples evaluationsOf: aWorkSession including: 'startFromSton:')
				first includesSubstring: 'CODEX_HOME').
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchCodexAcpExamples >> codexRolloutAwaitedIsLookedForOnlySinceTheRunStarted [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 a Codex conversation that has its id but not yet its rollout looks for it at every read only in the day folders since its run started, not through the whole Codex home: a file of that id filed weeks earlier is not taken, the rollout written since the launch is'>
	| aWorkbench aWorkSession aConversation aSessionExamples aRollout |
	aWorkbench := self acpWorkbench.
	aWorkSession := (aWorkbench create: (self codexAcpRequestIn: aWorkbench))
			workSession.
	aConversation := aWorkSession currentConversation.
	self assert: aConversation transcriptFile isNil.
	aSessionExamples := GtLWorkbenchCodexSessionExamples new.
	aSessionExamples
		write: {aSessionExamples
					sessionMetaOf: aConversation conversationId
					in: aWorkSession agentFolder directory fullName
					at: -30 * 24 * 3600}
		to: (aSessionExamples
				rolloutIn: aWorkSession
				startingAt: -30 * 24 * 3600
				id: aConversation conversationId).
	aWorkbench monitor tick.
	self assert: aConversation transcriptFile isNil.
	aRollout := aSessionExamples
			rolloutIn: aWorkSession
			startingAt: 5
			id: aConversation conversationId.
	aSessionExamples
		write: {aSessionExamples
					sessionMetaOf: aConversation conversationId
					in: aWorkSession agentFolder directory fullName
					at: 5}
		to: aRollout.
	aWorkbench monitor tick.
	self assert: aConversation transcriptFile equals: aRollout.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchCodexAcpExamples >> codexRunHeaderShowsItsOwnFields [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 the header''s session properties of a Codex run show Codex''s own fields, model, reasoning effort and, through ACP, the adapter''s mode (the approvals with the sandbox) or, in a Terminal, the approvals and the sandbox, before and after the live ACP session reports them; a change in the header goes to the live session and is kept as the Codex settings of the next run; Claude Code''s effort, ultracode, language and context are not there'>
	| aWorkbench aWorkSession aProperties aSettings aTerminalSession aNextRun |
	aWorkbench := self acpWorkbench.
	(self acpExamples acpImageOf: aWorkbench) beCodexAdapter.
	aWorkSession := (aWorkbench create: (self codexAcpRequestIn: aWorkbench))
			workSession.
	aProperties := aWorkSession agentSessionProperties.
	self assert: aProperties class equals: GtLAcpSessionProperties.
	self
		assert: (aProperties summaryPairs collect: [ :each | each key ]) asArray
		equals: #(#model #reasoningEffort #mode #setup).
	self
		assert: (aProperties summaryPairs collect: [ :each | each valueText ]) asArray
				allButLast
		equals: #('gpt-5.5' 'high' 'workspace-write').
	self
		assert: (aProperties configOptions collect: [ :each | each at: 'id' ]) asArray
		equals: #('model' 'reasoning_effort' 'mode').
	self
		assert: (aProperties readOnlyRows collect: [ :each | each key ]) asArray
		equals: #(#setupLabel #mcpServers).
	self
		assert: (aProperties changesOf: #setup)
		equals: 'never: the transcripts live in its Codex home'.
	aProperties refreshThen: [ :theProperties | theProperties ].
	self assert: aProperties hasLiveOptions.
	self
		assert: (aProperties summaryPairs collect: [ :each | each valueText ]) asArray
				allButLast
		equals: #('gpt-5.5' 'high' 'workspace-write').
	aProperties setConfigOption: 'mode' value: 'agent-full-access'.
	aProperties setConfigOption: 'reasoning_effort' value: 'low'.
	self assert: aProperties failureText isNil.
	aSettings := aWorkSession spec agentKind settings.
	self assert: aSettings approvalPolicy equals: 'never'.
	self assert: aSettings sandbox equals: 'danger-full-access'.
	self assert: aSettings reasoningEffort equals: 'low'.
	aTerminalSession := GtLWorkbenchCodexExamples new codexWorkSession.
	aNextRun := aTerminalSession agentSessionProperties.
	self assert: aNextRun class equals: GtLNextRunProperties.
	self
		assert: (aNextRun summaryPairs collect: [ :each | each key ]) asArray
		equals: #(#model #reasoningEffort #approvalPolicy #sandbox #setup).
	self
		assert: (aNextRun configOptions collect: [ :each | each at: 'id' ]) asArray
		equals: #('model' 'reasoning_effort' 'approval_policy' 'sandbox').
	aNextRun setConfigOption: 'sandbox' value: 'read-only'.
	self
		assert: aTerminalSession spec agentKind settings sandbox
		equals: 'read-only'.
	aNextRun setConfigOption: 'model' value: ''.
	self assert: aNextRun failureText isNil.
	self assert: aTerminalSession spec agentKind settings model isNil.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchCodexAcpExamples >> codexThroughAcpRefusesAHeadersHelperInItsOwnWords [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 agent-workbench/request-12.1 the delivery of the agent says which MCP servers it cannot carry in either run mode: Codex through ACP refuses a headers helper with a reason that names what can carry it, never Claude''s agent folder .mcp.json, and Codex in a terminal refuses it as its .codex/config.toml cannot carry it'>
	| aWorkbench aRequest aServer theProblems |
	aWorkbench := self acpWorkbench.
	aRequest := self codexAcpRequestIn: aWorkbench.
	aServer := GtLHttpMcpServer new
			name: 'entra';
			url: 'https://tools.example.com/mcp';
			headersHelper: '.claude/helpers/entra-token.sh';
			yourself.
	self assert: (aRequest addMcpServerConfiguration: aServer) lastRefusal isNil.
	theProblems := (aRequest validate
			select: [ :each | each source = 'MCP servers' ])
			collect: [ :each | each text ].
	self
		assert: theProblems asArray
		equals: #('the headers helper of the MCP server entra needs Claude Code in Terminal: the ACP request cannot carry it').
	self
		assert: (aRequest mcpDelivery
				problemsOfMcpServers: {aServer}
				in: GtLTerminalLaunchMode new) asArray
		equals: {aServer codexRefusalReason}.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchCodexAcpExamples >> imageWithoutTheCodexClientIsRefusedBeforeLaunch [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 a session image of an older GT, whose Gt4Llm-ACP has no Codex client, is refused before the launch with the reason; nothing is started in it'>
	| aWorkbench anOperation aWorkSession |
	aWorkbench := self acpWorkbench.
	(self acpExamples acpImageOf: aWorkbench) beImageWithout: 'GtLACPCodexClient'.
	anOperation := aWorkbench create: (self codexAcpRequestIn: aWorkbench).
	self assert: anOperation isFailed.
	self
		assert: anOperation failedStep label
		equals: 'Check that the session image can drive ACP'.
	self
		assert: (anOperation summary
				includesSubstring: 'cannot drive Codex through ACP: it has no Gt4Llm-ACP with GtLACPCodexClient').
	aWorkSession := anOperation workSession.
	self
		assert: (self acpExamples evaluationsOf: aWorkSession including: 'startFromSton:')
				isEmpty.
	self
		assert: (aWorkbench create: (self acpExamples acpRequestIn: aWorkbench)) isDone.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchCodexAcpExamples >> olderDriverIsRefusedBeforeACodexLaunch [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 a session image that keeps older workbench code, whose ACP driver reads no client and starts Claude Code for every request, is refused before a Codex launch with the reason; a Claude Code request names its client too, which such a driver ignores'>
	| aWorkbench anOperation aJson aClaudeOperation |
	aWorkbench := self acpWorkbench.
	(self acpExamples acpImageOf: aWorkbench) beOlderDriver.
	anOperation := aWorkbench create: (self codexAcpRequestIn: aWorkbench).
	self assert: anOperation isFailed.
	self
		assert: anOperation failedStep label
		equals: 'Check that the session image can drive ACP'.
	self
		assert: (anOperation summary
				includesSubstring: 'keeps older workbench code, whose ACP driver starts only Claude Code').
	self
		assert: (self acpExamples
				evaluationsOf: anOperation workSession
				including: 'startFromSton:') isEmpty.
	aClaudeOperation := aWorkbench
			create: (self acpExamples acpRequestIn: aWorkbench).
	self assert: aClaudeOperation isDone description: [ aClaudeOperation summary ].
	aJson := self requestJsonOf: aClaudeOperation workSession.
	self assert: (aJson at: 'client') equals: 'GtLACPClaudeCodeClient'.
	self
		assert: (aJson at: 'formatVersion')
		equals: GtLAcpSessionDriver requestFormat version.
	^ anOperation
]

{ #category : 'support' }
GtLWorkbenchCodexAcpExamples >> requestJsonOf: aWorkSession [
	^ STONJSON
		fromString: (aWorkSession fileNamed: 'acp-' , aWorkSession currentRun launchId , '.json')
				contents
]
