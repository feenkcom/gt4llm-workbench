"
I show the Codex agent kind with fakes and memory file systems: its settings and sign-in types, the files of its agent folder, its command lines, its trust entry, its profiles and the refusals of edits of another agent.
"
Class {
	#name : 'GtLWorkbenchCodexExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> claudeSettingsPartInACodexRequestGetsANote [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 a settings part (keys of .claude/settings.json) kept in a Codex request gets a note that Codex reads no such file and the part is not written; in a Claude Code request it gets none'>
	| aRequest aPart |
	aRequest := GtLWorkbenchExamples new
			requestIn: GtLWorkbenchExamples new memoryWorkbench.
	aPart := GtLSettingsPart new
			settings: (Dictionary new
					at: 'includeCoAuthoredBy' put: false;
					yourself).
	aRequest addConfigurationPart: aPart.
	self assert: (aPart notesFor: aRequest) isEmpty.
	aRequest useCodexInTerminal.
	self
		assert: (aPart notesFor: aRequest) asArray
		equals: #('Codex reads no .claude/settings.json: Settings (includeCoAuthoredBy) is not written into its agent folder').
	self
		assert: (aRequest notes
				includes: 'Codex reads no .claude/settings.json: Settings (includeCoAuthoredBy) is not written into its agent folder').
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> codexAgentFolderHasItsInstructionsRulesConfigurationAndHooks [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 a Codex work session in a Terminal gets AGENTS.md with the rules as its sections and the run''s .codex/config.toml with the GT image''s MCP server; no hooks file by default, no Claude file and no MCP file of the run'>
	| aWorkSession aFolder aConfiguration |
	aWorkSession := self codexWorkSession.
	aFolder := aWorkSession agentFolder directory.
	self
		assert: (aFolder / 'AGENTS.md') contents
		equals: 'Work in the GT image.

# Rules

## be-brief

Answer in one sentence.
' withUnixLineEndings.
	aConfiguration := (aFolder / '.codex' / 'config.toml') contents.
	self
		assert: (aConfiguration lines reject: [ :each | each beginsWith: '#' ])
		equals: #('' '[mcp_servers.gtoolkit]' 'url = "http://localhost:8300/"').
	self assert: (aFolder / '.codex' / 'hooks.json') exists not.
	self
		assert: aWorkSession agentFolder ownedFiles keys asSet
		equals: #('AGENTS.md' '.codex/config.toml') asSet.
	self assert: (aFolder / 'CLAUDE.md') exists not.
	self assert: (aFolder / '.claude') exists not.
	self
		assert: (aWorkSession mcpConfigurationFileOf: aWorkSession currentRun) exists not.
	self assert: aWorkSession currentRun outcome isStarted.
	self assert: aWorkSession currentConversation conversationId isNil.
	self assert: aWorkSession currentConversation identityMode equals: #captured.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> codexCommandLines [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 Codex in a Terminal starts as codex -C <agent folder> with its settings flags and the prompt read from the run''s prompt file after --, and continues a conversation with codex resume <id> -C <agent folder>, so a conversation continued in a new folder works there; --dangerously-bypass-hook-trust only when the work session''s Codex settings record it; the Codex settings become -m, -a, -s, -c model_reasoning_effort and --search; the sign-in type that leaves the model to the Codex home passes no model and no effort'>
	| aWorkSession aKind aRun aConversation aPrompt aShell aLine aFolder |
	aWorkSession := self codexWorkSession.
	aKind := aWorkSession spec agentKind.
	aRun := aWorkSession currentRun.
	aConversation := aWorkSession currentConversation.
	aShell := aWorkSession environment platform shell.
	aFolder := aWorkSession agentFolder directory.
	aPrompt := (aWorkSession fileNamed: 'prompt-' , aRun launchId , '.md') fullName.
	self
		assert: (aKind
				commandLineFor: aRun
				conversation: aConversation
				in: aWorkSession
				continuing: false)
		equals: '''codex'' -C ''' , aFolder fullName
				, ''' -a on-request -s workspace-write -- "$(cat ''' , aPrompt , ''')"'.
	aKind settings
		model: 'gpt-5.5';
		reasoningEffort: 'high';
		approvalPolicy: 'never';
		sandbox: 'danger-full-access';
		webSearch: true;
		bypassesHookTrust: true.
	self
		assert: (aKind
				commandLineFor: aRun
				conversation: aConversation
				in: aWorkSession
				continuing: false)
		equals: '''codex'' -C ''' , aFolder fullName
				, ''' -m gpt-5.5 -a never -s danger-full-access -c ''model_reasoning_effort="high"'' --search --dangerously-bypass-hook-trust -- "$(cat '''
				, aPrompt , ''')"'.
	aKind settings bypassesHookTrust: false.
	aLine := aKind
			commandLineContinuing: true
			conversationId: '019a-77'
			folder: aFolder
			prompt: nil
			shell: aShell.
	self
		assert: aLine
		equals: '''codex'' resume ''019a-77'' -C ''' , aFolder fullName
				, ''' -m gpt-5.5 -a never -s danger-full-access -c ''model_reasoning_effort="high"'' --search'.
	self
		assert: (aKind
				commandLineContinuing: true
				conversationId: nil
				folder: aFolder
				prompt: nil
				shell: aShell)
		equals: '''codex'' -C ''' , aFolder fullName
				, ''' -m gpt-5.5 -a never -s danger-full-access -c ''model_reasoning_effort="high"'' --search'.
	aKind setup: (GtLCodexHomeConfigSetup new codexHome: aKind setup codexHome).
	self
		assert: (aKind
				commandLineContinuing: false
				conversationId: nil
				folder: aFolder
				prompt: nil
				shell: aShell)
		equals: '''codex'' -C ''' , aFolder fullName
				, ''' -a never -s danger-full-access --search'.
	^ aLine
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> codexFilesFollowTheRunModeAtRefresh [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 only a Terminal launch trusts a Codex agent folder, so the workbench writes .codex/config.toml and .codex/hooks.json only for Terminal; a stopped work session whose run mode becomes ACP loses both at Refresh configuration, and back in a Terminal the hooks are written again at Refresh and the configuration at the next launch'>
	| aWorkSession aFolder aRefresh |
	aWorkSession := self
			codexWorkSessionWithSettings: [ :theSettings | theSettings codexWritesHooks: true ].
	aFolder := aWorkSession agentFolder directory / '.codex'.
	self
		assert: (aFolder children collect: [ :each | each basename ]) asSet
		equals: #('config.toml' 'hooks.json') asSet.
	aWorkSession spec launchMode: GtLAcpLaunchMode new.
	self
		assert: (aWorkSession spec agentKind
				prepareAgentFolderFor: aWorkSession currentRun
				in: aWorkSession)
		equals: ''.
	aRefresh := GtLWorkbenchExamples new refreshActionOf: aWorkSession.
	aRefresh confirm: aRefresh plan.
	self assert: (aFolder / 'config.toml') exists not.
	self assert: (aFolder / 'hooks.json') exists not.
	aWorkSession spec launchMode: GtLTerminalLaunchMode new.
	aRefresh := GtLWorkbenchExamples new refreshActionOf: aWorkSession.
	aRefresh confirm: aRefresh plan.
	self assert: (aFolder / 'hooks.json') exists.
	self
		assert: (aWorkSession spec agentKind
				prepareAgentFolderFor: aWorkSession currentRun
				in: aWorkSession)
		equals: 'wrote .codex/config.toml'.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> codexHomeSignInTypeStillReadsItsOlderName [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.5 the Codex sign-in type that leaves the model to the Codex home is named codexHome (it never read the agent folder); its older name agentFolder still reads: in a work session record, in the setting codexSignInTypes of a settings.json and in useCodexSetupChoice:'>
	| aKind aWorkbench aRead aRequest |
	aKind := GtLAgentKind
			fromSpecDictionary: (NeoJSONReader
					fromString: '{"type": "codex", "setup": {"type": "agentFolder", "codexHome": "/home/.codex-work"}}').
	self assert: aKind setup class equals: GtLCodexHomeConfigSetup.
	self assert: aKind setup codexHome equals: '/home/.codex-work'.
	self assert: (aKind setup asSpecDictionary at: 'type') equals: 'codexHome'.
	aRead := GtLWorkbenchExamples new
			memoryWorkbenchWithSettings: (Dictionary new
					at: 'codexSignInTypes' put: #('agentFolder' 'plain');
					yourself).
	self
		assert: (aRead settings setupTypesOf: GtLCodexAgentKind)
		equals: #(#codexHome #plain).
	aWorkbench := GtLWorkbenchSetupTypesExamples new defaultWorkbench.
	self
		assert: (aWorkbench changeSettingAt: #codexSignInTypes to: 'agentFolder, plain') isNil.
	self
		assert: (aWorkbench settings setupTypesOf: GtLCodexAgentKind)
		equals: #(#codexHome #plain).
	self
		assert: (aWorkbench offeredSetupTypeClassesOf: GtLCodexAgentKind)
		equals: {GtLCodexHomeConfigSetup.
				GtLPlainCodexSetup}.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest useCodexInTerminal.
	self
		assert: aRequest codexAgentKind setup class
		equals: GtLCodexHomeConfigSetup.
	aRequest useCodexSetupChoice: #plain.
	aRequest useCodexSetupChoice: #agentFolder.
	self assert: aRequest lastRefusal isNil.
	self
		assert: aRequest codexAgentKind setup class
		equals: GtLCodexHomeConfigSetup.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> codexHooksAreWrittenOnlyWhenChosen [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 agent-workbench/request-1.15 Codex in a Terminal writes no .codex/hooks.json by default (the TUI stops at startup for hooks it has not reviewed): id and state come from the rollout; the workbench setting codexWritesHooks writes the hooks, codexBypassesHookTrust writes them and adds --dangerously-bypass-hook-trust; the hook choice is recorded in the work session''s Codex settings when the work session is created (not in the request), so a later change of the workbench settings changes no existing work session, and the session image, which has no workbench settings, reads it'>
	| aDefault aWritten aBypassed theLines |
	aDefault := self codexWorkSessionWithSettings: [ :theSettings |  ].
	aWritten := self
			codexWorkSessionWithSettings: [ :theSettings | theSettings codexWritesHooks: true ].
	aBypassed := self
			codexWorkSessionWithSettings: [ :theSettings | theSettings codexBypassesHookTrust: true ].
	self
		assert: ({aDefault.
				aWritten.
				aBypassed}
				collect: [ :each | (each agentFolder directory / '.codex' / 'hooks.json') exists ])
		equals: {false.
				true.
				true}.
	theLines := {aDefault.
			aWritten.
			aBypassed}
			collect: [ :each | 
				each spec agentKind
					commandLineFor: each currentRun
					conversation: each currentConversation
					in: each
					continuing: false ].
	self
		assert: (theLines
				collect: [ :each | each includesSubstring: '--dangerously-bypass-hook-trust' ])
		equals: {false.
				false.
				true}.
	self
		assert: (aWritten agentFolder directory / '.codex' / 'hooks.json') contents
		equals: (GtLCodexAgentKind new hooksFileTextFor: aWritten environment platform shell).
	self
		assert: (aBypassed spec agentKind settings asSpecDictionary at: 'bypassesHookTrust').
	aDefault workbench settings codexWritesHooks: true.
	self assert: aDefault spec agentKind settings writesHooks not.
	self
		assert: ((GtLAgentFolderRefresh workSession: aDefault) files
				collect: [ :each | each path ]) asArray
		equals: #('AGENTS.md').
	^ {aDefault.
		aWritten.
		aBypassed}
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> codexIsAnAgentKindWithItsOwnSignInTypes [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 agent-workbench/request-12.5 Codex is offered as an agent after Claude Code, runs in a Terminal and through ACP, where it takes its own adapter (codex-acp); the Codex sign-in types are those of the setting codexSignInTypes, plain and codexHome by default; a new request takes the first, with the user''s ~/.codex as its Codex home'>
	| aRequest aKind |
	aRequest := GtLWorkbenchExamples new
			requestIn: GtLWorkbenchExamples new memoryWorkbench.
	self
		assert: ((aRequest offeredChoicesOf: #agentKind) collect: [ :each | each key ]) asArray
		equals: #(#claudeCode #codex #noAgent).
	self assert: (aRequest offeredChoicesOf: #codexSetup) isEmpty.
	aRequest useAgentKindChoice: #codex.
	self assert: aRequest lastRefusal isNil.
	aKind := aRequest agentKind.
	self assert: aKind label equals: 'Codex'.
	self assert: aRequest spec launchMode class equals: GtLTerminalLaunchMode.
	self
		assert: ((aRequest offeredChoicesOf: #codexSetup) collect: [ :each | each key ]) asArray
		equals: #(#plain #codexHome).
	self assert: aKind setup class equals: GtLPlainCodexSetup.
	self
		assert: aKind setup codexHome
		equals: (aRequest workbench agentHome / '.codex') fullName.
	self
		assert: ((GtLWorkbenchSettings all collect: [ :each | each key ])
				includesAll: #(#codexSignInTypes #codexBypassesHookTrust)).
	self assert: aRequest workbench settings codexBypassesHookTrust not.
	aRequest useClaudeThroughAcp.
	aRequest useAgentKindChoice: #codex.
	self assert: aRequest lastRefusal isNil.
	self assert: aRequest agentKind label equals: 'Codex'.
	self assert: aRequest spec launchMode class equals: GtLAcpLaunchMode.
	self
		assert: (aRequest spec launchMode adapterFor: aRequest agentKind) packageName
		equals: '@agentclientprotocol/codex-acp'.
	self assert: aKind canRunTheManagerAgent not.
	self assert: aKind subAgentsFolder isNil.
	^ aRequest
]

{ #category : 'examples - mcp' }
GtLWorkbenchCodexExamples >> codexMcpEntriesAreExactOrRefusedWithTheReason [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 Codex gets an MCP server exactly as configured or refuses it with the reason: a literal stdio variable goes into env, a variable of its own name into env_vars, an Authorization Bearer ${NAME} header into bearer_token_env_var; a renamed or partial reference is refused, since Codex expands no ${NAME}'>
	| aStdio aRenamed aPartial anHttp aPartialHeader aDelivery |
	aStdio := GtLStdioMcpServer new
			name: 'files';
			command: 'npx';
			arguments: #('files-mcp');
			environmentAt: 'FILES_KEY' put: '${FILES_KEY}';
			environmentAt: 'MODE' put: 'fast';
			yourself.
	self
		assert: ((aStdio codexEntryIn: nil) at: 'env') associations asArray
		equals: {'MODE' -> 'fast'}.
	self assert: ((aStdio codexEntryIn: nil) at: 'env_vars') equals: #('FILES_KEY').
	self assert: aStdio codexRefusalReason isNil.
	aRenamed := GtLStdioMcpServer new
			name: 'files';
			command: 'npx';
			environmentAt: 'FILES_KEY' put: '${OTHER_SECRET}';
			yourself.
	self
		assert: aRenamed codexRefusalReason
		equals: 'FILES_KEY of the MCP server files is ${OTHER_SECRET}: Codex forwards a variable only under its own name (FILES_KEY=${FILES_KEY})'.
	aPartial := GtLStdioMcpServer new
			name: 'files';
			command: 'npx';
			arguments: #('--key=${FILES_KEY}');
			yourself.
	self
		assert: (aPartial codexRefusalReason includesSubstring: 'cannot expand it').
	anHttp := GtLHttpMcpServer new
			name: 'github';
			url: 'https://example.com/mcp';
			header: 'Authorization' value: 'Bearer ${API_TOKEN}';
			header: 'X-Team' value: 'core';
			yourself.
	self
		assert: ((anHttp codexEntryIn: nil) at: 'bearer_token_env_var')
		equals: 'API_TOKEN'.
	self
		assert: ((anHttp codexEntryIn: nil) at: 'http_headers') associations asArray
		equals: {'X-Team' -> 'core'}.
	self assert: anHttp codexRefusalReason isNil.
	aPartialHeader := GtLHttpMcpServer new
			name: 'github';
			url: 'https://example.com/mcp';
			header: 'X-Token' value: 'token ${API_TOKEN}';
			yourself.
	self
		assert: aPartialHeader codexRefusalReason
		equals: 'the header X-Token of the MCP server github is token ${API_TOKEN}: Codex takes a header from the agent environment only as one ${NAME}, or Bearer ${NAME} for Authorization'.
	aDelivery := GtLCodexAgentKind new mcpDelivery.
	self
		assert: (aDelivery
				problemsOfMcpServers: {aStdio.
						aRenamed.
						anHttp.
						aPartialHeader}
				in: GtLTerminalLaunchMode new) size
		equals: 2.
	^ aRenamed
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> codexMcpServersAreApprovedWhenTheRunActsWithoutAsking [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 a Codex run that acts without asking (approvals never) gets default_tools_approval_mode = "approve" on each MCP server the workbench writes into .codex/config.toml, since Codex asks for MCP tools even then and refuses them; with on-request Codex''s own default stays'>
	| aWorkSession aKind aFile |
	aWorkSession := self codexWorkSession.
	aKind := aWorkSession spec agentKind.
	aFile := aWorkSession agentFolder directory / '.codex' / 'config.toml'.
	self
		assert: (aFile contents includesSubstring: 'default_tools_approval_mode') not.
	aKind settings approvalPolicy: 'never'.
	aKind prepareAgentFolderFor: aWorkSession currentRun in: aWorkSession.
	self
		assert: (aFile contents lines reject: [ :each | each beginsWith: '#' ])
		equals: #('' '[mcp_servers.gtoolkit]' 'url = "http://localhost:8300/"' 'default_tools_approval_mode = "approve"').
	^ aFile
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> codexNotesAndProblems [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.5 agent-workbench/request-12.1 the plain Codex sign-in type notes a Codex home without auth.json (only its existence is checked) and offers a login with codex login there; the type that leaves the model to the Codex home says so; a codex not found on the PATH the workbench inherited is a note, an absolute executable that does not exist a problem'>
	| aRequest aWorkbench aHome aLogin |
	aRequest := self codexRequest.
	aWorkbench := aRequest workbench.
	aHome := aWorkbench agentHome / '.codex'.
	self
		assert: aRequest notes asArray
		equals: {'Codex is not logged in to ' , aHome fullName
					, ' (no auth.json): Log in runs codex login there once'}.
	(aHome / 'auth.json') ensureCreateFile.
	self assert: aRequest notes isEmpty.
	aWorkbench environment inheritedEnvironment
		at: 'PATH'
		put: '/usr/bin:/opt/codex/bin'.
	self
		assert: aRequest notes asArray
		equals: {'codex is not found on the PATH the workbench inherited (/usr/bin:/opt/codex/bin): install Codex, or give its absolute path as the executable'}.
	(aWorkbench layout fileAt: '/opt/codex/bin/codex') ensureCreateFile.
	self assert: aRequest notes isEmpty.
	aRequest agentKind executable: '/opt/missing/codex'.
	self
		assert: (aRequest validate collect: [ :each | each text ]) asArray
		equals: #('the Codex executable /opt/missing/codex does not exist').
	aRequest agentKind executable: nil.
	aLogin := (aRequest agentKind setup loginFor: aRequest spec in: aWorkbench) open.
	self
		assert: aLogin scriptText lines last
		equals: 'exec env CODEX_HOME=''' , aHome fullName , ''' ''codex'' login'.
	self assert: aLogin scriptFile exists.
	aRequest agentKind executable: '/opt/tools/codex-beta'.
	self
		assert: (aRequest agentKind setup loginFor: aRequest spec in: aWorkbench) scriptText lines last
		equals: 'exec env CODEX_HOME=''' , aHome fullName , ''' ''/opt/tools/codex-beta'' login'.
	aRequest agentKind executable: nil.
	aRequest useCodexSetupChoice: #codexHome.
	self assert: aRequest lastRefusal isNil.
	self
		assert: aRequest notes asArray
		equals: {'the workbench passes no model and no reasoning effort: the config.toml of the Codex home '
					, aHome fullName , ' decides them, and the provider'}.
	self assert: aRequest agentKind setup offersLogin not.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> codexProfilesCreateASpec [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 the built-in profiles GT local build + Codex in Terminal and GT release + Codex in Terminal give a Codex spec in a Terminal with the first sign-in type the workbench offers; their templates store none'>
	| aWorkbench theSpecs |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	theSpecs := #(#localBuildWithCodexInTerminal #releaseWithCodexInTerminal)
			collect: [ :aSelector | 
				| aProfile aSpec |
				aProfile := GtLWorkbenchProfile perform: aSelector.
				self
					assert: (GtLWorkbenchProfile builtIns anySatisfy: [ :each | each name = aProfile name ]).
				self assert: aProfile template agentKind setup isNil.
				aSpec := (GtLWorkSessionRequest workbench: aWorkbench profile: aProfile)
						spec.
				self assert: aSpec agentKind class equals: GtLCodexAgentKind.
				self assert: aSpec launchMode class equals: GtLTerminalLaunchMode.
				self assert: aSpec agentKind setup class equals: GtLPlainCodexSetup.
				self
					assert: (aSpec configurationParts anySatisfy: [ :each | each isInstructions ]).
				aSpec ].
	self
		assert: (theSpecs collect: [ :each | each imageSource class ])
		equals: {GtLLocalBuildImageSource.
				GtLReleaseImageSource}.
	^ theSpecs
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> codexPromptGoesAfterTheEndOfTheOptions [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 a Codex prompt is passed after --, so that a prompt that begins with - or with a word such as resume is the prompt and not an option or a subcommand of codex; each shell writes the end of the options its way, and Claude Code''s command line is unchanged'>
	| aFile aWorkSession aClaudeLine |
	aFile := FileSystem memory / 'prompt-run002.md'.
	self
		assert: (GtLPosixShell new promptArgumentAfterOptionsFrom: aFile)
		equals: '-- "$(cat ''/prompt-run002.md'')"'.
	self
		assert: (GtLExampleOtherShell new promptArgumentAfterOptionsFrom: aFile)
		equals: '"--" (Get-Content -Raw -LiteralPath "/prompt-run002.md")'.
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aClaudeLine := aWorkSession spec agentKind
			commandLineFor: aWorkSession currentRun
			conversation: aWorkSession currentConversation
			in: aWorkSession
			continuing: false.
	self assert: (aClaudeLine includesSubstring: ' -- ') not.
	^ aFile
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> codexRecordRoundTrips [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 the Codex agent kind persists as type codex with its own settings record (the key settings, read as GtLCodexSettings) and sign-in type; a record without some keys reads with the defaults, and a key of a newer workbench is written back'>
	| aKind aRecord aCopy aPartial |
	aKind := GtLCodexAgentKind new.
	aKind settings
		model: 'gpt-5.5';
		reasoningEffort: 'xhigh';
		approvalPolicy: 'never';
		sandbox: 'read-only';
		webSearch: true.
	aKind setup: (GtLCodexHomeConfigSetup new codexHome: '/home/.codex-work').
	aRecord := aKind asSpecDictionary.
	self assert: (aRecord at: 'type') equals: 'codex'.
	self
		assert: (aRecord at: 'settings')
		equals: (OrderedDictionary new
				at: 'model' put: 'gpt-5.5';
				at: 'reasoningEffort' put: 'xhigh';
				at: 'approvalPolicy' put: 'never';
				at: 'sandbox' put: 'read-only';
				at: 'webSearch' put: true;
				yourself).
	self assert: ((aRecord at: 'setup') at: 'type') equals: 'codexHome'.
	aCopy := GtLAgentKind
			fromSpecDictionary: (NeoJSONReader fromString: (NeoJSONWriter toString: aRecord)).
	self assert: aCopy class equals: GtLCodexAgentKind.
	self assert: aCopy asSpecDictionary equals: aRecord.
	self assert: aCopy actsWithoutAsking.
	aPartial := GtLAgentKind
			fromSpecDictionary: (Dictionary new
					at: 'type' put: 'codex';
					at: 'settings'
						put: (Dictionary new
								at: 'model' put: 'o4';
								at: 'futureKey' put: 1;
								yourself);
					yourself).
	self assert: aPartial setup isNil.
	self
		assert: aPartial settings summaryText
		equals: 'o4 · on-request · workspace-write'.
	self assert: aPartial actsWithoutAsking not.
	self
		assert: ((aPartial asSpecDictionary at: 'settings') at: 'futureKey')
		equals: 1.
	^ aRecord
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> codexRequest [
	"A request of the example workbench with Codex in a Terminal."

	| aRequest |
	aRequest := GtLWorkbenchExamples new
			requestIn: GtLWorkbenchExamples new memoryWorkbench.
	aRequest useCodexInTerminal.
	self assert: aRequest lastRefusal isNil.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> codexSummaryLeavesOutWhatTheCodexHomeGives [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 the summary of a Codex agent kind (as profiles show it) names what its sign-in type passes: with the type that leaves the model to the Codex home it says so and names no model and no effort'>
	| aKind |
	aKind := GtLCodexAgentKind new.
	aKind setup: GtLCodexHomeConfigSetup new.
	aKind settings
		model: 'gpt-5';
		reasoningEffort: 'high'.
	self assert: (aKind summaryText includesSubstring: 'Model from the Codex home').
	self assert: (aKind summaryText includesSubstring: 'gpt-5') not.
	self assert: (aKind summaryText includesSubstring: 'high') not.
	aKind setup: GtLPlainCodexSetup new.
	self assert: (aKind summaryText includesSubstring: 'gpt-5 · high').
	^ aKind
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> codexWorkSession [
	"A work session of the example workbench with Codex in a Terminal, its instructions and one rule, created with the fakes."

	| aRequest anOperation aSource |
	aRequest := self codexRequest.
	aSource := aRequest workbench agentHome / 'rules' / 'be-brief.md'.
	aSource ensureCreateFile
		writeStreamDo: [ :aStream | aStream nextPutAll: 'Answer in one sentence.' ].
	aRequest addConfigurationPart: (GtLRulesPart sources: {aSource fullName}).
	aRequest instructions: 'Work in the GT image.'.
	anOperation := aRequest workbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	^ anOperation workSession
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> codexWorkSessionWithSettings: aBlock [
	"A work session like codexWorkSession, created after aBlock changed the settings of its workbench."

	| aRequest anOperation |
	aRequest := GtLWorkbenchExamples new
			requestIn: GtLWorkbenchExamples new memoryWorkbench.
	aBlock value: aRequest workbench settings.
	aRequest useCodexInTerminal.
	self assert: aRequest lastRefusal isNil.
	anOperation := aRequest workbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	^ anOperation workSession
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> defaultInstructionsNameNoFileOfOneAgent [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 the default instructions every built-in profile gives, Claude Code or Codex, name no file of one agent (such as Claude Code''s mcp.json): they say the workbench configured the MCP server for the agent'>
	| aText |
	aText := GtLWorkbenchProfile defaultInstructions.
	self assert: (aText includesSubstring: 'mcp.json') not.
	self
		assert: (aText includesSubstring: 'the workbench configured for your agent').
	^ aText
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> editedProjectConfigurationIsKeptWithANote [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 codex/config.toml and .codex/hooks.json are files the workbench owns: written again while they are as it wrote them, kept as they are with a note once the user edited them'>
	| aWorkSession aKind aFolder aFile anEdited |
	aWorkSession := self codexWorkSession.
	aKind := aWorkSession spec agentKind.
	aFolder := aWorkSession agentFolder.
	aFile := aFolder directory / '.codex' / 'config.toml'.
	self
		assert: (aKind prepareAgentFolderFor: aWorkSession currentRun in: aWorkSession)
		equals: 'wrote .codex/config.toml'.
	self
		assert: ((aKind notesIn: aWorkSession workbench folder: aFolder)
				noneSatisfy: [ :each | each includesSubstring: 'was edited' ]).
	anEdited := aFile contents , 'model = "mine"' , String lf.
	aFile ensureDelete writeStreamDo: [ :aStream | aStream nextPutAll: anEdited ].
	self
		assert: (aKind prepareAgentFolderFor: aWorkSession currentRun in: aWorkSession)
		equals: 'kept .codex/config.toml: edited since the workbench wrote it'.
	self assert: aFile contents equals: anEdited.
	self
		assert: ((aKind notesIn: aWorkSession workbench folder: aFolder)
				includes: 'the agent folder''s .codex/config.toml was edited since the workbench wrote it: it is kept as it is, and the workbench no longer writes it').
	^ aFile
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> editsOfOneAgentAreRefusedForTheOther [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 agent-workbench/request-12.4 the Codex edits (codexModel: … codexWebSearch:) change only a Codex request and the Claude edits only a Claude Code request: each is refused with the reason for the other agent, and so is an unknown value; a client lists the Codex choices with offeredChoicesOf: (#codexSetup, #codexReasoningEffort, #codexApprovalPolicy, #codexSandbox, #mcpDelivery), as the form does'>
	| aRequest aClaudeRequest |
	aRequest := self codexRequest.
	aRequest claudeModel: 'opus'.
	self
		assert: aRequest lastRefusal text
		equals: 'the agent of this request is not Claude Code: it has no Claude settings'.
	aRequest
		codexModel: 'gpt-5.5';
		codexReasoningEffort: 'high';
		codexApprovalPolicy: 'never';
		codexSandbox: 'read-only';
		codexWebSearch: true.
	self assert: aRequest lastRefusal isNil.
	self
		assert: aRequest agentKind settings summaryText
		equals: 'gpt-5.5 · high · never · read-only · web search'.
	aRequest codexReasoningEffort: 'huge'.
	self
		assert: aRequest lastRefusal text
		equals: 'no Codex reasoning effort is ''huge'': choose one of low, medium, high, xhigh, max'.
	self assert: aRequest lastRefusal source equals: 'Codex'.
	self assert: aRequest agentKind settings reasoningEffort equals: 'high'.
	self
		assert: ((aRequest offeredChoicesOf: #codexSandbox) collect: [ :each | each key ])
				asArray
		equals: #('read-only' 'workspace-write' 'danger-full-access').
	self
		assert: ((aRequest offeredChoicesOf: #codexApprovalPolicy) collect: [ :each | each key ])
				asArray
		equals: #('on-request' 'never').
	self assert: (aRequest offeredChoicesOf: #permissionMode) isEmpty.
	self assert: (aRequest offeredChoicesOf: #claudeSetup) isEmpty.
	self
		assert: (aRequest offeredChoicesOf: #mcpDelivery) asArray
		equals: {#codexConfig -> 'The agent folder''s .codex/config.toml'}.
	aRequest useMcpDeliveryChoice: #agentFolder.
	self
		assert: aRequest lastRefusal text
		equals: 'Codex gets its MCP servers one way only: the agent folder''s .codex/config.toml (its one MCP delivery, codexConfig), not agentFolder'.
	aRequest useMcpDeliveryChoice: #codexConfig.
	self assert: aRequest lastRefusal isNil.
	aRequest useClaudeInTerminal.
	self assert: aRequest validate isEmpty.
	aClaudeRequest := GtLWorkbenchExamples new request.
	aClaudeRequest codexModel: 'gpt-5.5'.
	self
		assert: aClaudeRequest lastRefusal text
		equals: 'the agent of this request is not Codex: it has no Codex settings'.
	self assert: (aClaudeRequest offeredChoicesOf: #codexSetup) isEmpty.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> headersHelperIsRefusedForCodexInTerminal [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 Codex reads its MCP servers from .codex/config.toml, which cannot carry a headers helper: a Codex request in Terminal with such a server is refused with the reason, and the server''s Configuration view says so in its Codex part'>
	| aRequest aServer |
	aRequest := self codexRequest.
	aServer := GtLHttpMcpServer new
			name: 'entra';
			url: 'https://tools.example.com/mcp';
			headersHelper: '.claude/helpers/entra-token.sh';
			yourself.
	self assert: (aRequest addMcpServerConfiguration: aServer) lastRefusal isNil.
	self
		assert: (aRequest validate collect: [ :each | each text ]) asArray
		equals: #('the headers helper of the MCP server entra needs Claude Code in Terminal: Codex''s .codex/config.toml cannot carry it').
	self
		assert: (aServer configurationText
				includesSubstring: 'Codex in Terminal (.codex/config.toml):' , String cr
						, 'the headers helper of the MCP server entra needs Claude Code in Terminal').
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> hookSettingsChangedWhileTheFormIsOpenAreTakenAtCreate [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 the New session form''s draft, which stays while the form is closed, records no hook choice when it takes Codex: a change of the workbench settings before Create reaches the work session it creates'>
	| aWorkbench aDraft aWorkSession |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aDraft := aWorkbench newSessionDraft.
	aDraft useCodexInTerminal.
	self
		assert: (aDraft settings agentKind settings asSpecDictionary includesKey: 'writesHooks')
				not.
	aWorkbench settings codexWritesHooks: true.
	aWorkSession := (aWorkbench create: aDraft) workSession.
	self assert: aWorkSession spec agentKind settings writesHooks.
	self
		assert: (aWorkSession spec agentKind settings asSpecDictionary at: 'writesHooks').
	self
		assert: (aWorkSession agentFolder directory / '.codex' / 'hooks.json') exists.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> hooksFileIsTheSameInEveryAgentFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 agent-workbench/rule-1 the hooks of .codex/hooks.json, when chosen (codexWritesHooks), have one command text in every agent folder and every workbench: the registry and the launch id come from the variables the wrapper exports, so hooks a user trusted once in /hooks are the same hooks everywhere'>
	| aFirst aSecond aRequest anOperation aHooks aWrapper |
	aFirst := self
			codexWorkSessionWithSettings: [ :theSettings | theSettings codexWritesHooks: true ].
	aRequest := GtLWorkbenchExamples new requestIn: aFirst workbench.
	aRequest useCodexInTerminal.
	anOperation := aFirst workbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	aSecond := anOperation workSession.
	self assert: aFirst agentFolder directory ~= aSecond agentFolder directory.
	aHooks := (aFirst agentFolder directory / '.codex' / 'hooks.json') contents.
	self
		assert: (aSecond agentFolder directory / '.codex' / 'hooks.json') contents
		equals: aHooks.
	self
		assert: ((NeoJSONReader fromString: aHooks) at: 'hooks') keys asSet
		equals: #('SessionStart' 'UserPromptSubmit' 'PermissionRequest' 'Stop' 'SessionEnd')
				asSet.
	{aFirst workbench layout registryDirectory fullName.
		aFirst agentFolder directory fullName.
		aSecond agentFolder directory fullName}
		do: [ :each | self assert: (aHooks includesSubstring: each) not ].
	aWrapper := (aSecond fileNamed: 'launch-' , aSecond currentRun launchId , '.sh')
			contents.
	self
		assert: (aWrapper lines
				includes: 'export GTL_WORKBENCH_REGISTRY='''
						, aSecond workbench layout registryDirectory fullName , '''').
	self
		assert: (aWrapper lines
				includes: 'export GTL_WORKBENCH_LAUNCH_ID=''' , aSecond currentRun launchId , '''').
	^ aHooks
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> hooksFileNoLongerChosenIsRemovedAtRefresh [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 a .codex/hooks.json the workbench wrote and no longer writes (the work session''s settings no longer ask for hooks) is removed at Refresh configuration, as other owned files are'>
	| aWorkSession aHooks anAction aPlan |
	aWorkSession := self
			codexWorkSessionWithSettings: [ :theSettings | theSettings codexWritesHooks: true ].
	aHooks := aWorkSession agentFolder directory / '.codex' / 'hooks.json'.
	self assert: aHooks exists.
	aWorkSession spec agentKind settings writesHooks: false.
	anAction := GtLWorkbenchExamples new refreshActionOf: aWorkSession.
	aPlan := anAction plan.
	self
		assert: ((aPlan steps collect: [ :each | each planText ])
				anySatisfy: [ :each | each includesSubstring: 'Remove .codex/hooks.json' ]).
	anAction confirm: aPlan.
	self assert: aPlan isDone.
	self assert: aHooks exists not.
	self
		assert: (aWorkSession agentFolder directory / '.codex' / 'config.toml') exists.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> profileWithTheModelFromTheCodexHomeSaysSoOnce [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 a profile whose Codex sign-in type leaves the model to the Codex home says so once in its description, then the settings Codex gets'>
	| aProfile aText |
	aProfile := GtLWorkbenchProfile localBuildWithCodexInTerminal.
	aProfile template agentKind setup: GtLCodexHomeConfigSetup new.
	aText := aProfile descriptionText.
	self
		assert: aText lines last
		equals: 'Agent: Codex · Model from the Codex home · on-request · workspace-write'.
	self
		assert: (aText asLowercase allRangesOfSubstring: 'model from the codex home') size
		equals: 1.
	^ aProfile
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> projectConfigurationNamesSecretsOnlyByName [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 the run''s .codex/config.toml is TOML with one table per MCP server: url for HTTP, command and args for stdio; the environment of a stdio server and a header that is one ${NAME} go by name only, so no value of the agent environment is written into the file'>
	| aKind aText |
	aKind := GtLCodexAgentKind new.
	aKind settings
		reasoningEffort: 'low';
		webSearch: true.
	aKind setup: GtLPlainCodexSetup new.
	aText := GtLTomlWriter
			toml: ((aKind settings projectConfigurationEntriesFor: aKind setup)
					at: 'mcp_servers'
						put: (OrderedDictionary new
								at: 'gt_8390'
									put: ((GtLSessionImageMcpServer
											service: (GtLServiceSpec mcp
													port: 8390;
													yourself)) codexEntryIn: nil);
								at: 'github'
									put: ((GtLHttpMcpServer new
											name: 'github';
											url: 'https://example.com/mcp';
											header: 'X-Token' value: '${GITHUB_TOKEN}';
											header: 'X-Team' value: 'gt "core"';
											yourself) codexEntryIn: nil);
								at: 'files tool'
									put: ((GtLStdioMcpServer new
											name: 'files tool';
											command: 'npx';
											arguments: #('-y' 'files-mcp');
											environmentAt: 'FILES_KEY' put: '${FILES_KEY}';
											yourself) codexEntryIn: nil);
								yourself);
					yourself).
	self
		assert: aText
		equals: 'model_reasoning_effort = "low"
web_search = "live"

[mcp_servers.gt_8390]
url = "http://localhost:8390/"

[mcp_servers.github]
url = "https://example.com/mcp"

[mcp_servers.github.http_headers]
X-Team = "gt \"core\""

[mcp_servers.github.env_http_headers]
X-Token = "GITHUB_TOKEN"

[mcp_servers."files tool"]
command = "npx"
args = ["-y", "files-mcp"]
env_vars = ["FILES_KEY"]
' withUnixLineEndings.
	^ aText
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> refreshKeepsTheRunsCodexConfiguration [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 Refresh configuration keeps the run''s .codex/config.toml, which the kind writes before each launch and not at Create (launchOwnedFilesFor:): the plan has nothing to do, and the MCP servers stay in the folder for Codex started there by hand'>
	| aWorkSession aFile anAction aPlan |
	aWorkSession := self codexWorkSession.
	aFile := aWorkSession agentFolder directory / '.codex' / 'config.toml'.
	self assert: aFile exists.
	self
		assert: (aWorkSession spec agentKind launchOwnedFilesFor: aWorkSession spec)
		equals: #('.codex/config.toml').
	anAction := GtLWorkbenchExamples new refreshActionOf: aWorkSession.
	aPlan := anAction plan.
	self
		assert: (aPlan steps collect: [ :each | each planText ]) asArray
		equals: #('Nothing is stale: AGENTS.md (current)').
	anAction confirm: aPlan.
	self assert: aFile exists.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> trustAddsAndRemovesOnlyItsOwnTable [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 a Codex launch trusts its agent folder by appending its table to the Codex home''s config.toml and records what it appended; deleting the trust removes exactly those lines, and every other byte of the user''s file stays'>
	| aRequest aConfig anOriginal anOperation aWorkSession aKind aFolder aRecord |
	aRequest := self codexRequest.
	aConfig := aRequest workbench agentHome / '.codex' / 'config.toml'.
	anOriginal := 'model = "gpt-5.5"
[projects."/home/own"]
trust_level = "trusted"' withUnixLineEndings.
	aConfig ensureCreateFile
		writeStreamDo: [ :aStream | aStream nextPutAll: anOriginal ].
	anOperation := aRequest workbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	aKind := aWorkSession spec agentKind.
	aFolder := aWorkSession agentFolder.
	self
		assert: aConfig contents
		equals: anOriginal
				, ('

[projects."' , aFolder directory fullName
						, '"]
trust_level = "trusted"
') withUnixLineEndings.
	self assert: aFolder trustAddedByWorkbench.
	aRecord := aFolder manifest at: GtLCodexAgentKind trustManifestKey.
	self assert: (aRecord at: 'file') equals: aConfig fullName.
	self
		assert: (aKind untrust: aFolder directory in: aWorkSession)
		equals: 'trust removed'.
	self assert: aConfig contents equals: anOriginal.
	self
		assert: (aKind untrust: aFolder directory in: aWorkSession)
		equals: 'kept: the trust entry the workbench added is not in ' , aConfig fullName
				, ' as it was added'.
	self assert: aConfig contents equals: anOriginal.
	^ aConfig
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> trustKeepsATableTheUserHad [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 a folder whose table the user had in the Codex home''s config.toml is already trusted: nothing is appended, and nothing is removed later; an added table the user changed since is kept'>
	| aFileSystem aConfig aTrustFile anOriginal anAdded |
	aFileSystem := FileSystem memory.
	aConfig := aFileSystem / 'config.toml'.
	anOriginal := '[projects."/work/a"]
trust_level = "trusted"
' withUnixLineEndings.
	aConfig writeStreamDo: [ :aStream | aStream nextPutAll: anOriginal ].
	aTrustFile := GtLCodexTrustFile on: aConfig.
	self assert: (aTrustFile trust: '/work/a') isNil.
	self assert: aConfig contents equals: anOriginal.
	anAdded := aTrustFile trust: '/work/b c'.
	self
		assert: anAdded
		equals: '
[projects."/work/b c"]
trust_level = "trusted"
' withUnixLineEndings.
	self assert: (aTrustFile isTrusted: '/work/b c').
	aConfig ensureDelete.
	aConfig
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: anOriginal;
				nextPutAll: (anAdded copyReplaceAll: '"trusted"' with: '"untrusted"') ].
	self
		assert: (aTrustFile untrust: anAdded)
		equals: 'kept: the trust entry the workbench added is not in /config.toml as it was added'.
	self assert: (aConfig contents includesSubstring: '"untrusted"').
	^ aTrustFile
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> untrustedTableIsKeptAndSaysCodexIgnoresTheFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 agent-workbench/request-1.15 a table of the agent folder with trust_level = "untrusted" in the Codex home''s config.toml does not trust it: the workbench keeps the user''s table, adds none, and the Trust agent folder step says that Codex ignores the folder''s .codex files'>
	| aWorkSession aConfig anOriginal aFolder aTrustFile |
	aWorkSession := self codexWorkSession.
	aFolder := aWorkSession agentFolder directory.
	aConfig := aWorkSession spec agentKind trustFileIn: aWorkSession.
	anOriginal := '[projects."' , aFolder fullName
			, '"]
trust_level = "untrusted"
' withUnixLineEndings.
	aConfig ensureDelete
		writeStreamDo: [ :aStream | aStream nextPutAll: anOriginal ].
	aTrustFile := GtLCodexTrustFile on: aConfig.
	self assert: (aTrustFile trustLevelFor: aFolder fullName) equals: 'untrusted'.
	self assert: (aTrustFile isTrusted: aFolder fullName) not.
	self
		assert: (aWorkSession agentFolder trustWith: aWorkSession)
		equals: 'not trusted: ' , aConfig fullName
				, ' has a table of the folder with trust_level untrusted, which the workbench keeps; Codex ignores the folder''s .codex/config.toml and .codex/hooks.json'.
	self assert: aConfig contents equals: anOriginal.
	^ aTrustFile
]
