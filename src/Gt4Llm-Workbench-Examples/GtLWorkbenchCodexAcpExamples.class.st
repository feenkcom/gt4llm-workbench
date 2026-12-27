"
I test Codex run through ACP.

I check what the launch gives the codex-acp adapter, how Codex's own MCP servers are kept out of the run, and how the conversation and its rollout are found.

I cover:
- the request: it names the Codex ACP client and the pinned codex-acp adapter, and carries Codex's model, reasoning effort, MCP servers and CODEX_HOME ({{gtMethod:GtLWorkbenchCodexAcpExamples>>#codexRequestNamesItsClientAndCarriesItsSettings}})
- the approvals and the sandbox become one mode of the adapter, and the two built-in Codex ACP profiles give Codex through ACP in a GT window, with the adapter pinned
- the guard: an image without the Codex ACP client, or one that keeps older workbench code, fails the launch at its guard step, before anything starts ({{gtMethod:GtLWorkbenchCodexAcpExamples>>#imageWithoutTheCodexClientIsRefusedBeforeLaunch}})
- Codex's own MCP servers: the listing runs the codex the launch runs, after the workbench's own .codex/config.toml of a Terminal run is removed ({{gtMethod:GtLWorkbenchCodexAcpExamples>>#codexHomeServersAreTurnedOffThroughAcp}})
- the start turns those servers off through CODEX_CONFIG, merged over an inherited one, and the MCP servers view runs no listing itself
- the agent folder: through ACP the workbench writes no .codex files there, and the Agent settings view names none
- identity: the conversation id is the ACP session id, and the rollout, written later, is found by that id in the day folders since the run started
- continuing: a continue resumes where the image's gt4llm can, and otherwise loads the conversation and says so
- the header shows the session properties of a Codex run, and a headers helper the delivery cannot carry is refused

I use the fake agent image and the memory workbench of {{gtClass:GtLWorkbenchAcpExamples}}: no codex or adapter runs, and the fake process service answers the listing.

{{gtExample:GtLWorkbenchCodexAcpExamples>>#codexRequestNamesItsClientAndCarriesItsSettings|codeExpanded=false|previewExpanded=true|previewShow=#gtAgentSettingsFor:|previewHeight=250}}
"
Class {
	#name : 'GtLWorkbenchCodexAcpExamples',
	#superclass : 'Object',
	#instVars : [
		'acpExamples'
	],
	#category : 'Gt4Llm-Workbench-Examples-Agent',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Agent'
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

{ #category : 'support' }
GtLWorkbenchCodexAcpExamples >> codexAcpWorkbenchListing: aListingString [
	"The fake installation whose codex mcp list --json prints aListingString."

	| aWorkbench |
	aWorkbench := self acpWorkbench.
	aWorkbench environment host processes
		answer: aListingString
		toShortCommandsIncluding: 'mcp list --json'.
	^ aWorkbench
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
GtLWorkbenchCodexAcpExamples >> codexContinueThroughAcpResumesOnlyWhereTheImageCan [
	"Before the start the workbench image asks the agent image whether its gt4llm resumes ACP sessions. Here it cannot, as in every GT release up to now: the Codex conversation is continued by load, as before, and the start step says so. Once it can, the same Continue is a resume and carries no note."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 agent-workbench/client-6.5 a Codex conversation continued through ACP is resumed when the agent image''s gt4llm can resume, and continued by load with a note otherwise'>
	| aWorkSession anAcp theStarts aContinue |
	aWorkSession := self codexIdentityIsTheAcpSessionIdAndItsRolloutComesLater.
	anAcp := GtLWorkbenchAcpExamples new.
	theStarts := anAcp evaluationsOf: aWorkSession including: 'startFromSton:'.
	self assert: (theStarts last includesSubstring: 'codexContinuesBy').
	self
		assert: ((anAcp startStepOf: aWorkSession) message
				endsWith: '; ' , GtLAcpLaunchMode new continuedByLoadNote).
	aWorkSession workbench environment host processes
		answer: 'true'
		toEvaluationsIncluding: 'resumesSessions'.
	(anAcp acpImageOf: aWorkSession workbench) restart.
	aWorkSession workbench monitor probeAll.
	aContinue := aWorkSession
			launch: (GtLAgentLaunch continueConversationWith: 'And then?').
	self assert: aContinue isDone description: [ aContinue summary ].
	theStarts := anAcp evaluationsOf: aWorkSession including: 'startFromSton:'.
	self assert: (theStarts last includesSubstring: 'codexContinuesBy') not.
	self
		assert: ((anAcp startStepOf: aWorkSession) message
				includesSubstring: GtLAcpLaunchMode new continuedByLoadNote) not.
	^ aWorkSession
]

{ #category : 'codex mcp servers' }
GtLWorkbenchCodexAcpExamples >> codexHomeServersAreTurnedOffThroughAcp [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 agent-workbench/request-12.1 through ACP the plan reads Codex''s own MCP servers before Prepare launch and the start gives the adapter CODEX_CONFIG turning off each enabled one that is not the run''s, while the run''s servers travel in the ACP request'>
	| aWorkbench aWorkSession aRun anOperation theOff |
	aWorkbench := self
			codexAcpWorkbenchListing: GtLWorkbenchCodexExamples new codexListing.
	anOperation := aWorkbench create: (self codexAcpRequestIn: aWorkbench).
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	aRun := aWorkSession currentRun.
	self
		assert: ((anOperation steps collect: [ :each | each label ]) asArray copyFrom: 15 to: 17)
		equals: #('Read the agent''s own MCP servers' 'Prepare launch' 'Provision the ACP adapter').
	self
		assert: (aRun ownMcpServers servers collect: [ :each | each name ]) asArray
		equals: #('docs' 'files' 'old').
	theOff := STONJSON
			fromString: ((aWorkSession spec launchMode environmentFor: aRun in: aWorkSession)
					at: 'CODEX_CONFIG').
	self
		assert: (theOff at: 'mcp_servers') keys asSortedCollection asArray
		equals: #('docs' 'files').
	self
		assert: ((self requestJsonOf: aWorkSession) at: 'mcpServers') size
		equals: 1.
	self
		assert: ((self acpExamples evaluationsOf: aWorkSession including: 'startFromSton:')
				first includesSubstring: 'CODEX_CONFIG').
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchCodexAcpExamples >> codexIdentityIsTheAcpSessionIdAndItsRolloutComesLater [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 Codex through ACP: the conversation id is the ACP session id, which codex-acp gives as the Codex thread id of the rollout; the rollout, written later, is found by that id and read; a continue through ACP resumes the conversation by its id where the agent image''s gt4llm can, and otherwise loads it, saying so'>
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

{ #category : 'codex mcp servers' }
GtLWorkbenchCodexAcpExamples >> codexListingRunsTheCodexTheLaunchRuns [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 the listing of Codex''s own servers runs the codex the launch runs: through ACP the adapter''s own codex, in a terminal the codex a terminal finds on the PATH, with the run''s CODEX_HOME and HOME, in the agent folder'>
	| aWorkbench anOperation aWorkSession aCommand aRequest aCodex |
	aWorkbench := self codexAcpWorkbenchListing: '[]'.
	anOperation := aWorkbench create: (self codexAcpRequestIn: aWorkbench).
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	aCommand := (self listingCommandsOf: aWorkbench) last.
	self
		assert: aCommand executable
		equals: (aWorkSession environment host
				nativePathOf: (GtLAcpAdapter codexAcp executableIn: aWorkSession) parent / 'codex').
	self
		assert: aCommand workingDirectory
		equals: aWorkSession agentFolder directory.
	self
		assert: (aCommand environment at: 'CODEX_HOME')
		equals: (aWorkSession spec agentKind codexHomeIn: aWorkSession) fullName.
	aWorkbench := self codexAcpWorkbenchListing: '[]'.
	aCodex := aWorkbench layout fileAt: '/opt/codex/bin/codex'.
	aCodex ensureCreateFile.
	aWorkbench environment inheritedEnvironment
		at: 'PATH'
		put: '/usr/bin:/opt/codex/bin'.
	aRequest := self codexAcpRequestIn: aWorkbench.
	aRequest useCodexInTerminal.
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: (self listingCommandsOf: aWorkbench) last executable
		equals: '/opt/codex/bin/codex'.
	^ aWorkSession
]

{ #category : 'codex mcp servers' }
GtLWorkbenchCodexAcpExamples >> codexOwnedProjectFileIsRemovedBeforeAnAcpLaunch [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 agent-workbench/request-12.1 the .codex/config.toml the workbench wrote for a terminal launch holds that run''s gtoolkit, which the ACP adapter would prefer to the requested server: before an ACP launch reads Codex''s own servers it removes that file when the user did not edit it'>
	| aWorkbench aRequest anOperation aWorkSession aFile |
	aWorkbench := self acpWorkbench.
	aRequest := self codexAcpRequestIn: aWorkbench.
	aRequest useCodexInTerminal.
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	aFile := aWorkSession agentFolder directory / '.codex' / 'config.toml'.
	self assert: (aFile contents includesSubstring: '[mcp_servers.gtoolkit]').
	aWorkSession spec launchMode: GtLAcpLaunchMode new.
	aWorkSession spec agentKind prepareListingFor: nil in: aWorkSession.
	self assert: aFile exists not.
	self
		assert: (aWorkSession agentFolder configuration ownsFile: '.codex/config.toml') not.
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
	<return: #GtLWorkSession>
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
	<gtLRequirement: 'agent-workbench/request-12.1 an agent image of an older GT, whose Gt4Llm-ACP has no Codex client, is refused before the launch with the reason; nothing is started in it'>
	| aWorkbench anOperation aWorkSession |
	aWorkbench := self acpWorkbench.
	(self acpExamples acpImageOf: aWorkbench) beImageWithout: 'GtLACPCodexClient'.
	anOperation := aWorkbench create: (self codexAcpRequestIn: aWorkbench).
	self assert: anOperation isFailed.
	self
		assert: anOperation failedStep label
		equals: 'Check that the agent image can drive ACP'.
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

{ #category : 'codex mcp servers' }
GtLWorkbenchCodexAcpExamples >> inheritedCodexConfigIsMergedNotReplaced [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 the CODEX_CONFIG that turns Codex''s own servers off is merged over the one the adapter would otherwise get, here the one the workbench image inherited: its other settings and servers stay, and a server it also names is turned off'>
	| aWorkbench anOperation aWorkSession aConfig |
	aWorkbench := self codexAcpWorkbenchListing: GtLWorkbenchCodexExamples new codexListing.
	aWorkbench environment inheritedEnvironment
		at: 'CODEX_CONFIG'
		put: '{"model_verbosity":"low","mcp_servers":{"keep":{"url":"http://127.0.0.1:5000/"},"docs":{"url":"http://127.0.0.1:7777/mcp"}}}'.
	anOperation := aWorkbench create: (self codexAcpRequestIn: aWorkbench).
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	aConfig := STONJSON
			fromString: ((aWorkSession spec launchMode
					environmentFor: aWorkSession currentRun
					in: aWorkSession) at: 'CODEX_CONFIG').
	self assert: (aConfig at: 'model_verbosity') equals: 'low'.
	self
		assert: ((aConfig at: 'mcp_servers') at: 'keep')
		equals: (STONJSON fromString: '{"url":"http://127.0.0.1:5000/"}').
	self
		assert: ((aConfig at: 'mcp_servers') at: 'docs')
		equals: (STONJSON fromString: '{"enabled":false,"url":"http://127.0.0.1:9/"}').
	self assert: ((aConfig at: 'mcp_servers') includesKey: 'files').
	^ aConfig
]

{ #category : 'support' }
GtLWorkbenchCodexAcpExamples >> listingCommandsOf: aWorkbench [
	^ aWorkbench environment host processes commands
		select: [ :each | (' ' join: each arguments) includesSubstring: 'mcp list --json' ]
]

{ #category : 'examples' }
GtLWorkbenchCodexAcpExamples >> olderDriverIsRefusedBeforeACodexLaunch [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 an agent image that keeps older workbench code, whose ACP driver reads no client and starts Claude Code for every request, is refused before a Codex launch with the reason; a Claude Code request names its client too, which such a driver ignores'>
	| aWorkbench anOperation aJson aClaudeOperation |
	aWorkbench := self acpWorkbench.
	(self acpExamples acpImageOf: aWorkbench) beOlderDriver.
	anOperation := aWorkbench create: (self codexAcpRequestIn: aWorkbench).
	self assert: anOperation isFailed.
	self
		assert: anOperation failedStep label
		equals: 'Check that the agent image can drive ACP'.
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

{ #category : 'examples' }
GtLWorkbenchCodexAcpExamples >> theMcpServersViewReadsNothingAndReadAgainChangesNothing [
	"Computing the MCP servers view of a run that recorded no own servers runs no listing and removes no file; Read again lists, and leaves the workbench's own .codex/config.toml to the launch plan's step."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 agent-workbench/request-15.8 computing the MCP servers view runs no listing of the agent''s own servers and removes no file; Read again lists them once and shows them, and leaves the run''s record and the workbench''s own .codex/config.toml as they are'>
	| aWorkbench aRequest anOperation aWorkSession aFile theBefore aView theServers |
	aWorkbench := self acpWorkbench.
	aRequest := self codexAcpRequestIn: aWorkbench.
	aRequest useCodexInTerminal.
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	aFile := aWorkSession agentFolder directory / '.codex' / 'config.toml'.
	aWorkSession spec launchMode: GtLAcpLaunchMode new.
	aWorkSession currentRun ownMcpServers: nil.
	theBefore := (self listingCommandsOf: aWorkbench) size.
	aView := aWorkSession gtMcpServersFor: GtPhlowEmptyView new.
	aView itemsProviderComputation value.
	self assert: (self listingCommandsOf: aWorkbench) size equals: theBefore.
	self assert: aFile exists.
	theServers := aWorkSession readOwnMcpServersAgain.
	self assert: (self listingCommandsOf: aWorkbench) size equals: theBefore + 1.
	self assert: aFile exists.
	self assert: aWorkSession shownOwnMcpServers == theServers.
	self assert: aWorkSession currentRun ownMcpServers isNil.
	^ aWorkSession
]
