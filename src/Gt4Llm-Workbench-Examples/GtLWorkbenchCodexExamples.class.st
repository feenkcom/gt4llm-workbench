"
I test the Codex agent kind with fakes and memory file systems: no real codex runs, and its listing of MCP servers is the output of a fake process.

My examples cover:
- its settings and sign-in types: the defaults, and the command lines of a Terminal launch and of a resume ({{gtMethod:GtLWorkbenchCodexExamples>>#codexCommandLines}})
- the rest of its settings: what passes with the sign-in type that leaves the model to the Codex home, the notes and problems, the record's round trip and the built-in profiles
- the files of its agent folder: AGENTS.md, the run's MCP servers in one -c mcp_servers={…} argument written with {{gtClass:GtLTomlWriter}} and naming secrets only by name ({{gtMethod:GtLWorkbenchCodexExamples>>#codexServersArgumentNamesSecretsOnlyByName}}), .codex/hooks.json only when chosen, edited files kept with a note, and a folder's own AGENTS.md, or one another writer wrote, kept with a note too ({{gtMethod:GtLWorkbenchCodexExamples>>#rulesAreNotWrittenIntoAnAgentsFileAnotherWriterWrote}}, {{gtMethod:GtLWorkbenchCodexExamples>>#codexAgentFolderHasItsInstructionsAndRules}})
- the agent's own MCP servers: read with codex mcp list --json or from the configuration files ({{gtClass:GtLCodexConfigurationFile}}), turned off for the run, a collision with the work session's server refused, no secret kept ({{gtMethod:GtLWorkbenchCodexExamples>>#codexHomeServersAreTurnedOffInTerminal}})
- the trust entry in the Codex home's config.toml ({{gtClass:GtLCodexTrustFile}}): added and removed exactly, a table the user had kept ({{gtMethod:GtLWorkbenchCodexExamples>>#trustAddsAndRemovesOnlyItsOwnTable}})
- the edits of one agent, refused for a request of the other ({{gtMethod:GtLWorkbenchCodexExamples>>#editsOfOneAgentAreRefusedForTheOther}})

The example below shows the agent folder of a Codex work session: the files written into it.

{{gtExample:GtLWorkbenchCodexExamples>>#codexAgentFolderHasItsInstructionsAndRules|codeExpanded=false|previewExpanded=true|previewShow=#gtChangesFor:|previewHeight=250}}
"
Class {
	#name : 'GtLWorkbenchCodexExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Agent',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Agent'
}

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> aProjectConfigurationAnEarlierWorkbenchWroteGoesAtTheNextLaunch [
	<gtExample>
	<return: #GtLWorkSession>
	<gtLRequirement: 'agent-workbench/request-12.1 the .codex/config.toml an earlier workbench wrote into a Codex agent folder, recorded as its own and unedited, goes at the next launch, whose servers are on the command line; one edited since stays and a server of the work session''s name in it is refused, saying that an earlier workbench wrote the file'>
	| aWorkSession aFolder aFile anOperation |
	aWorkSession := self createdWorkSessionOf: (self codexRequestListing: '[]').
	aFolder := aWorkSession agentFolder.
	aFile := aFolder directory / '.codex' / 'config.toml'.
	aFolder
		updateManifest: [ aFolder
				writeOwnedFile: '.codex/config.toml'
				contents: '[mcp_servers.gtoolkit]' , String lf , 'url = "http://127.0.0.1:8123/"'
						, String lf ].
	self assert: aFile exists.
	self assert: aWorkSession stopAgent isDone.
	anOperation := aWorkSession
			launch: (GtLAgentLaunch newConversationWith: 'again').
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: aFile exists not.
	self
		assert: (aFolder records anySatisfy: [ :each | each ownsFile: '.codex/config.toml' ])
				not.
	self assert: aWorkSession stopAgent isDone.
	aFolder
		updateManifest: [ aFolder
				writeOwnedFile: '.codex/config.toml'
				contents: '[mcp_servers.gtoolkit]' , String lf , 'url = "http://127.0.0.1:8123/"'
						, String lf ].
	aFile
		writeStreamDo: [ :aStream | 
			aStream
				setToEnd;
				nextPutAll: '# mine' ].
	anOperation := aWorkSession
			launch: (GtLAgentLaunch newConversationWith: 'again').
	self assert: anOperation isDone not.
	self
		assert: (anOperation summary asString
				includesSubstring: 'which an earlier workbench wrote and which was edited since')
		description: [ anOperation summary asString ].
	self assert: aFile exists.
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchCodexExamples >> answeringRefreshes: aWorkSession [
	^ GtLWorkbenchAgentImageConfigurationExamples new
		answeringRefreshes: aWorkSession
]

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
GtLWorkbenchCodexExamples >> codexAgentFolderHasItsInstructionsAndRules [
	<gtExample>
	<return: #GtLAgentFolder>
	<gtLRequirement: 'agent-workbench/request-12.1 a Codex work session in a Terminal gets AGENTS.md with the rules as its sections, written by the agent image at its start, and no .codex folder: the GT image''s MCP server is on the run''s command line; no hooks file by default, no Claude file and no MCP file of the run'>
	| aWorkSession aFolder |
	aWorkSession := self codexWorkSession.
	aFolder := aWorkSession agentFolder directory.
	self
		assert: (aFolder / 'AGENTS.md') contents
		equals: 'Work in the GT image.

# Rules

## be-brief

Answer in one sentence.
' withUnixLineEndings.
	self assert: (aFolder / '.codex') exists not.
	self assert: aWorkSession agentFolder ownedFiles isEmpty.
	self
		assert: aWorkSession configurationRecord ownedFiles keys asSet
		equals: #('AGENTS.md') asSet.
	self assert: (aFolder / 'CLAUDE.md') exists not.
	self assert: (aFolder / '.claude') exists not.
	self
		assert: (aWorkSession mcpConfigurationFileOf: aWorkSession agent currentRun) exists not.
	self assert: aWorkSession agent currentRun outcome isStarted.
	self assert: aWorkSession agent currentConversation conversationId isNil.
	self
		assert: aWorkSession agent currentConversation identityMode
		equals: #captured.
	^ aWorkSession agentFolder
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> codexCommandLines [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 Codex in a Terminal starts as codex -C <agent folder> with the run''s MCP servers in one -c mcp_servers override, its settings flags and the prompt read from the run''s prompt file after --, and continues a conversation with codex resume <id> -C <agent folder>, so a conversation continued in a new folder works there; --dangerously-bypass-hook-trust only when the work session''s Codex settings record it; the Codex settings become -m, -a, -s, -c model_reasoning_effort and --search; the sign-in type that leaves the model to the Codex home passes no model and no effort'>
	| aWorkSession aKind aRun aConversation aPrompt aShell aLine aFolder |
	aWorkSession := self codexWorkSession.
	aKind := aWorkSession spec agentKind.
	aRun := aWorkSession agent currentRun.
	aConversation := aWorkSession agent currentConversation.
	aShell := aWorkSession system host shell.
	aFolder := aWorkSession agentFolder directory.
	aPrompt := (aWorkSession fileNamed: 'prompt-' , aRun launchId , '.md') fullName.
	self
		assert: (aKind
				commandLineFor: aRun
				conversation: aConversation
				in: aWorkSession
				continuing: false)
		equals: '''codex'' -C ''' , aFolder fullName
				, ''' -c ''mcp_servers={gtoolkit={url="http://127.0.0.1:8300/"}}'' -a on-request -s workspace-write -- "$(cat '''
				, aPrompt , ''')"'.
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
				, ''' -c ''mcp_servers={gtoolkit={url="http://127.0.0.1:8300/", default_tools_approval_mode="approve"}}'' -m gpt-5.5 -a never -s danger-full-access -c ''model_reasoning_effort="high"'' --search --dangerously-bypass-hook-trust -- "$(cat '''
				, aPrompt , ''')"'.
	aKind settings bypassesHookTrust: false.
	aLine := aKind
			commandLineContinuing: true
			conversationId: '019a-77'
			folder: aFolder
			prompt: nil
			shell: aShell
			mcpServers: nil.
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
				shell: aShell
				mcpServers: nil)
		equals: '''codex'' -C ''' , aFolder fullName
				, ''' -m gpt-5.5 -a never -s danger-full-access -c ''model_reasoning_effort="high"'' --search'.
	aKind setup: (GtLCodexHomeConfigSetup new codexHome: aKind setup codexHome).
	self
		assert: (aKind
				commandLineContinuing: false
				conversationId: nil
				folder: aFolder
				prompt: nil
				shell: aShell
				mcpServers: nil)
		equals: '''codex'' -C ''' , aFolder fullName
				, ''' -a never -s danger-full-access --search'.
	^ aLine
]

{ #category : 'codex mcp servers' }
GtLWorkbenchCodexExamples >> codexDeliveryThatKeepsItsOwnServers [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 the Codex delivery "The run''s and the Codex configuration''s servers" keeps Codex''s own servers: the plan still reads them, for the collision check and the MCP servers view, but the command line turns none off: its mcp_servers override holds only the run''s servers'>
	| aRequest aWorkSession aLine |
	aRequest := self codexRequestListing: self codexListing.
	aRequest useMcpDeliveryChoice: #codexConfig.
	self assert: aRequest lastRefusal isNil.
	aWorkSession := self createdWorkSessionOf: aRequest.
	self
		assert: aWorkSession agent currentRun mcpServers ownServers servers size
		equals: 3.
	aLine := aWorkSession spec agentKind
			commandLineFor: aWorkSession agent currentRun
			conversation: aWorkSession agent currentConversation
			in: aWorkSession
			continuing: false.
	self
		assert: (aLine
				includesSubstring: '-c ''mcp_servers={gtoolkit={url="http://127.0.0.1:8300/"}}''').
	self assert: (aLine includesSubstring: 'enabled=false') not.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> codexFilesFollowTheRunModeAtRefresh [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 only a Terminal launch trusts a Codex agent folder, so the agent image writes .codex/hooks.json only for Terminal, and the workbench writes no .codex/config.toml in either run mode; a work session whose run mode becomes ACP loses the hooks at Refresh configuration, and back in a Terminal they are written again at Refresh'>
	| aWorkSession aFolder aRefresh |
	aWorkSession := self
			answeringRefreshes: (self
					codexWorkSessionWithSettings: [ :theSettings | theSettings at: #codexWritesHooks put: true ]).
	aFolder := aWorkSession agentFolder directory / '.codex'.
	self
		assert: (aFolder children collect: [ :each | each basename ]) asSet
		equals: #('hooks.json') asSet.
	aWorkSession spec agent runMode: GtLAcpRunMode new.
	self
		assert: (aWorkSession spec agentKind
				prepareAgentFolderFor: aWorkSession agent currentRun
				in: aWorkSession)
		equals: ''.
	aRefresh := GtLWorkbenchExamples new refreshActionOf: aWorkSession.
	aRefresh confirm: aRefresh plan.
	self assert: (aFolder / 'hooks.json') exists not.
	aWorkSession spec agent runMode: GtLTerminalRunMode new.
	aRefresh := GtLWorkbenchExamples new refreshActionOf: aWorkSession.
	aRefresh confirm: aRefresh plan.
	self assert: (aFolder / 'hooks.json') exists.
	self assert: (aFolder / 'config.toml') exists not.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> codexFolderServersCountBeforeTheFirstLaunchTrustsTheFolder [
	"In a terminal the listing runs before Trust agent folder: on the first launch Codex does not list the servers of the folder's .codex/config.toml the user wrote, so they are added from the file, to be turned off and checked for a clash like the listed ones."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 a .codex/config.toml of the agent folder that the user edited is the user''s: its servers are turned off like the Codex home''s, and one named like this work session''s server is a collision whose remedy names that file: the workbench writes no such file'>
	| aWorkSession aKind aFile theServers |
	aWorkSession := self createdWorkSessionOf: (self codexRequestListing: '[]').
	aKind := aWorkSession spec agentKind.
	self assert: aWorkSession runMode trustsTheAgentFolder.
	aFile := aWorkSession agentFolder directory / '.codex' / 'config.toml'.
	aFile ensureCreateFile
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: '[mcp_servers.proj]';
				lf;
				nextPutAll: 'command = "proj-server"';
				lf ].
	theServers := aKind ownMcpServersFor: nil in: aWorkSession.
	self
		assert: (theServers servers collect: [ :each | each name -> each source ]) asArray
		equals: {'proj' -> 'the folder''s .codex/config.toml'}.
	^ theServers
]

{ #category : 'codex mcp servers' }
GtLWorkbenchCodexExamples >> codexHomeServersAreTurnedOffInTerminal [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 agent-workbench/request-12.1 before a Codex launch the plan reads the agent''s own MCP servers (codex mcp list --json) and the run records them with their sources; in a terminal the command line and the resume line turn off each enabled one that is not the run''s in the one -c mcp_servers override that also holds the run''s servers, so the agent gets only the run''s servers'>
	| aRequest aWorkSession aRun theLabels aLine theServers |
	aRequest := self codexRequestListing: self codexListing.
	aWorkSession := self createdWorkSessionOf: aRequest.
	theLabels := (aWorkSession operations last steps
			collect: [ :each | each label ]) asArray.
	self
		assert: (theLabels indexOf: 'Read the agent''s own MCP servers') + 1
		equals: (theLabels indexOf: 'Prepare launch').
	aRun := aWorkSession agent currentRun.
	theServers := aRun mcpServers ownServers servers.
	self
		assert: (theServers collect: [ :each | each name -> each source ]) asArray
		equals: {'docs' -> 'the Codex home''s config.toml'.
				'files' -> 'another layer of Codex'.
				'old' -> 'another layer of Codex'}.
	self assert: aRun mcpServers givenNames asArray equals: #('gtoolkit').
	aLine := aWorkSession spec agentKind
			commandLineFor: aRun
			conversation: aWorkSession agent currentConversation
			in: aWorkSession
			continuing: false.
	self assert: (aLine includesSubstring: self turnOffOfDocsAndFiles).
	self
		assert: ((aWorkSession spec runMode
				resumeLineFor: aWorkSession agent currentConversation
				in: aWorkSession) includesSubstring: self turnOffOfDocsAndFiles).
	self
		assert: ((GtLAgentRun fromDictionary: aRun writtenDictionary) mcpServers ownServers
				servers collect: [ :each | each name ]) asArray
		equals: #('docs' 'files' 'old').
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> codexHooksAreWrittenOnlyWhenChosen [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 agent-workbench/request-1.15 Codex in a Terminal writes no .codex/hooks.json by default (the TUI stops at startup for hooks it has not reviewed): id and state come from the rollout; the workbench setting codexWritesHooks writes the hooks, codexBypassesHookTrust writes them and adds --dangerously-bypass-hook-trust; the hook choice is recorded in the work session''s Codex settings when the work session is created (not in the request), so a later change of the workbench settings changes no existing work session, and the agent image, which has no workbench settings, reads it'>
	| aDefault aWritten aBypassed theLines |
	aDefault := self codexWorkSessionWithSettings: [ :theSettings |  ].
	aWritten := self
			codexWorkSessionWithSettings: [ :theSettings | theSettings at: #codexWritesHooks put: true ].
	aBypassed := self
			codexWorkSessionWithSettings: [ :theSettings | theSettings at: #codexBypassesHookTrust put: true ].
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
					commandLineFor: each agent currentRun
					conversation: each agent currentConversation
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
		equals: (GtLCodexAgentKind new hooksFileTextFor: aWritten system host shell).
	self
		assert: (aBypassed spec agentKind settings asSpecDictionary at: 'bypassesHookTrust').
	aDefault workbench settings at: #codexWritesHooks put: true.
	self assert: aDefault spec agentKind settings writesHooks not.
	self
		assert: (((GtLAgentConfigurationRenderer workSession: aDefault) render records
				select: [ :each | (each at: 'kind') = 'file' ])
				collect: [ :each | each at: 'path' ]) asArray
		equals: #('AGENTS.md').
	^ {aDefault.
		aWritten.
		aBypassed}
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> codexIsAnAgentKindWithItsOwnSignInTypes [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 agent-workbench/request-12.5 Codex is offered as an agent after Claude Code, runs in a Terminal and through ACP, where it takes its own adapter (codex-acp); the Codex sign-in types are those of the setting codexSetupTypes, plain and codexHome by default; a new request takes the first, with the user''s ~/.codex as its Codex home'>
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
	self assert: aRequest spec runMode class equals: GtLTerminalRunMode.
	self
		assert: ((aRequest offeredChoicesOf: #codexSetup) collect: [ :each | each key ]) asArray
		equals: #(#plain #codexHome).
	self assert: aKind setup class equals: GtLPlainCodexSetup.
	self
		assert: aKind setup codexHome
		equals: (aRequest workbench agentHome / '.codex') fullName.
	self
		assert: ((GtLWorkbenchSettings all collect: [ :each | each key ])
				includesAll: #(#codexSetupTypes #codexBypassesHookTrust)).
	self assert: aRequest workbench settings codexBypassesHookTrust not.
	aRequest useClaudeThroughAcp.
	aRequest useAgentKindChoice: #codex.
	self assert: aRequest lastRefusal isNil.
	self assert: aRequest agentKind label equals: 'Codex'.
	self assert: aRequest spec runMode class equals: GtLAcpRunMode.
	self
		assert: (aRequest spec runMode adapterFor: aRequest agentKind) packageName
		equals: '@agentclientprotocol/codex-acp'.
	self assert: aKind canRunTheWorkbenchAgent not.
	self assert: aKind subAgentsFolder isNil.
	^ aRequest
]

{ #category : 'support' }
GtLWorkbenchCodexExamples >> codexListing [
	"What codex mcp list --json prints for a Codex home with an http server whose token comes from a variable, a stdio server with a secret argument and variable, and a server that is off."

	^ '[{"name":"docs","enabled":true,"transport":{"type":"streamable_http","url":"http://127.0.0.1:7777/mcp?key=q-secret","bearer_token_env_var":"DOCS_TOKEN","http_headers":{"X-Key":"h-secret"}}},{"name":"files","enabled":true,"transport":{"type":"stdio","command":"/opt/tools/bin/files-server","args":["--token","a-secret"],"env":{"FILES_SECRET":"e-secret"}}},{"name":"old","enabled":false,"transport":{"type":"stdio","command":"old-server","args":[]}}]'
]

{ #category : 'codex mcp servers' }
GtLWorkbenchCodexExamples >> codexListingThatTimesOutFallsBackToTheConfigFiles [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 a listing that does not end within 15 seconds is given up: the Codex home''s config.toml is read as text instead, with a note, and its servers are turned off as the listing''s would be'>
	| aWorkSession theServers |
	aWorkSession := self
			createdWorkSessionOf: (self codexRequestListing: #neverEnds).
	theServers := aWorkSession agent currentRun mcpServers ownServers.
	self
		assert: (theServers servers collect: [ :each | each name -> each source ]) asArray
		equals: {'docs' -> 'the Codex home''s config.toml'}.
	self assert: theServers readBy equals: 'the configuration files'.
	self
		assert: theServers note
		equals: 'the listing did not end within 15 seconds: the configuration files were read instead'.
	self
		assert: ((aWorkSession spec agentKind
				commandLineFor: aWorkSession agent currentRun
				conversation: aWorkSession agent currentConversation
				in: aWorkSession
				continuing: false)
				includesSubstring: '-c ''mcp_servers={docs={enabled=false, url="http://127.0.0.1:9/"}, gtoolkit={url="http://127.0.0.1:8300/"}}''').
	^ aWorkSession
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
				in: GtLTerminalRunMode new) size
		equals: 2.
	^ aRenamed
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> codexMcpServersAreApprovedWhenTheRunActsWithoutAsking [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 a Codex run that acts without asking (approvals never) gets default_tools_approval_mode="approve" on each MCP server of its -c mcp_servers override, since Codex asked for MCP tools even then and refused them; with on-request Codex''s own default stays'>
	| aWorkSession aKind anArgument |
	aWorkSession := self codexWorkSession.
	aKind := aWorkSession spec agentKind.
	self
		assert: (aKind mcpServersArgumentFor: aWorkSession agent currentRun in: aWorkSession)
		equals: 'mcp_servers={gtoolkit={url="http://127.0.0.1:8300/"}}'.
	aKind settings approvalPolicy: 'never'.
	anArgument := aKind
			mcpServersArgumentFor: aWorkSession agent currentRun
			in: aWorkSession.
	self
		assert: anArgument
		equals: 'mcp_servers={gtoolkit={url="http://127.0.0.1:8300/", default_tools_approval_mode="approve"}}'.
	^ anArgument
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
	aWorkbench system inheritedEnvironment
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
	aLogin := (aRequest agentKind setup loginFor: aRequest spec in: aWorkbench)
			open.
	self
		assert: aLogin scriptText lines last
		equals: 'exec env CODEX_HOME=''' , aHome fullName , ''' ''codex'' login'.
	self assert: aLogin scriptFile exists.
	aRequest agentKind executable: '/opt/tools/codex-beta'.
	self
		assert: (aRequest agentKind setup loginFor: aRequest spec in: aWorkbench) scriptText
				lines last
		equals: 'exec env CODEX_HOME=''' , aHome fullName
				, ''' ''/opt/tools/codex-beta'' login'.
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
	<gtLRequirement: 'agent-workbench/request-12.1 the built-in profiles GT local build + Codex and GT release + Codex give a Codex spec in a Terminal with the first sign-in type the workbench offers; their templates store none'>
	| aWorkbench theSpecs |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	theSpecs := #(#localBuildWithCodex #releaseWithCodex)
			collect: [ :aSelector | 
				| aProfile aSpec |
				aProfile := GtLWorkbenchProfile perform: aSelector.
				self
					assert: (GtLWorkbenchProfile builtIns anySatisfy: [ :each | each name = aProfile name ]).
				self assert: aProfile template agentKind setup isNil.
				aSpec := (GtLWorkSessionRequest workbench: aWorkbench profile: aProfile)
						spec.
				self assert: aSpec agentKind class equals: GtLCodexAgentKind.
				self assert: aSpec runMode class equals: GtLTerminalRunMode.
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
			commandLineFor: aWorkSession agent currentRun
			conversation: aWorkSession agent currentConversation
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

{ #category : 'support' }
GtLWorkbenchCodexExamples >> codexRequestListing: aListingString [
	"A Codex request whose fake codex mcp list --json prints aListingString (#neverEnds: a listing that does not end in time); the Codex home's config.toml defines docs."

	| aRequest |
	aRequest := self codexRequest.
	aRequest workbench system host processes
		answer: aListingString
		toShortCommandsIncluding: 'mcp list --json'.
	((aRequest agentKind codexHomeFor: aRequest spec in: aRequest workbench)
		/ 'config.toml')
		ensureCreateFile;
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: '[mcp_servers.docs]';
				lf;
				nextPutAll: 'url = "http://127.0.0.1:7777/mcp"';
				lf ].
	^ aRequest
]

{ #category : 'codex mcp servers' }
GtLWorkbenchCodexExamples >> codexServerOfTheSessionsNameIsRefused [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 a server of the Codex configuration named like this work session''s server cannot be turned off without it: the launch is refused at Read the agent''s own MCP servers, before Prepare launch, with the remedies and that the agent image keeps running'>
	| aRequest anOperation |
	aRequest := self
			codexRequestListing: '[{"name":"gtoolkit","enabled":true,"transport":{"type":"streamable_http","url":"http://127.0.0.1:8123/"}}]'.
	(aRequest agentKind codexHomeFor: aRequest spec in: aRequest workbench)
		/ 'config.toml'
		writeStreamDo: [ :aStream | aStream nextPutAll: '[mcp_servers.gtoolkit]' ].
	anOperation := aRequest workbench create: aRequest.
	self assert: anOperation isDone not.
	self
		assert: anOperation summary
		equals: 'Create failed at Read the agent''s own MCP servers: the Codex configuration (the Codex home''s config.toml) defines an MCP server named gtoolkit, which would replace this work session''s server: rename it in /home/.codex/config.toml, name this work session''s server with its port (the server name option with <port>), or use another Codex home; the agent image keeps running: start a New conversation once it is fixed'.
	self
		assert: (anOperation workSession agent currentRun isNil
				or: [ anOperation workSession agent currentRun mcpServers ownServers isNil ]).
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> codexServersArgumentNamesSecretsOnlyByName [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 the run''s MCP servers go to Codex as one TOML inline table, the value of -c mcp_servers: url for HTTP, command and args for stdio; the environment of a stdio server and a header that is one ${NAME} go by name only, so no value of the agent environment is on the command line'>
	| aText |
	aText := 'mcp_servers='
			, (GtLTomlWriter
					inline: (OrderedDictionary new
							at: 'gt_8390'
								put: ((GtLAgentImageMcpServer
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
							yourself)).
	self
		assert: aText
		equals: 'mcp_servers={gt_8390={url="http://127.0.0.1:8390/"}, github={url="https://example.com/mcp", http_headers={X-Team="gt \"core\""}, env_http_headers={X-Token="GITHUB_TOKEN"}}, "files tool"={command="npx", args=["-y", "files-mcp"], env_vars=["FILES_KEY"]}}'.
	^ aText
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

{ #category : 'codex mcp servers' }
GtLWorkbenchCodexExamples >> codexTurnOffEntryIsValidForAMissingName [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 the turn-off entry of a Codex server is a complete placeholder (enabled false with a url, or with a command), so Codex accepts it also for a name that no layer defines, and the -c override and CODEX_CONFIG are valid TOML and JSON'>
	| theServers aTable |
	theServers := GtLAgentOwnMcpServers
			servers: {GtLAgentOwnMcpServer
						name: 'web-docs'
						transport: 'http'
						where: '127.0.0.1:7777'
						enabled: true
						source: 'the Codex home''s config.toml'.
					GtLAgentOwnMcpServer
						name: 'files'
						transport: 'stdio'
						where: 'files-server'
						enabled: true
						source: 'another layer of Codex'.
					GtLAgentOwnMcpServer
						name: 'gtoolkit'
						transport: 'http'
						where: '127.0.0.1:8123'
						enabled: true
						source: 'another layer of Codex'}
			readBy: 'codex mcp list --json'
			note: nil.
	aTable := theServers codexTurnOffTableExcept: #('gtoolkit').
	self
		assert: (GtLTomlWriter inline: aTable)
		equals: '{web-docs={enabled=false, url="http://127.0.0.1:9/"}, files={enabled=false, command="false"}}'.
	self
		assert: ((STONJSON fromString: (theServers codexConfigJsonOver: nil except: #('gtoolkit')))
				at: 'mcp_servers')
		equals: (STONJSON fromString: (STONJSON toString: aTable)).
	^ aTable
]

{ #category : 'codex mcp servers' }
GtLWorkbenchCodexExamples >> codexUserProjectServerIsTurnedOffAndItsCollisionRefused [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 a .codex/config.toml of the agent folder that the user edited is the user''s: its servers are turned off like the Codex home''s, and one named like this work session''s server is a collision whose remedy names that file: the workbench writes no such file'>
	| aWorkSession aKind aFile theServers |
	aWorkSession := self createdWorkSessionOf: (self codexRequestListing: '[]').
	aKind := aWorkSession spec agentKind.
	aFile := aWorkSession agentFolder directory / '.codex' / 'config.toml'.
	aFile ensureCreateFile
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: '[mcp_servers.gtoolkit]';
				lf;
				nextPutAll: 'url = "http://127.0.0.1:8123/"';
				lf ].
	aWorkSession system host processes
		answer: '[{"name":"gtoolkit","enabled":true,"transport":{"type":"streamable_http","url":"http://127.0.0.1:8123/"}},{"name":"proj","enabled":true,"transport":{"type":"stdio","command":"proj-server"}}]'
		toShortCommandsIncluding: 'mcp list --json'.
	theServers := aKind ownMcpServersFor: nil in: aWorkSession.
	self
		assert: (theServers servers collect: [ :each | each name -> each source ]) asArray
		equals: {'gtoolkit' -> 'the folder''s .codex/config.toml'.
				'proj' -> 'another layer of Codex'}.
	self
		assert: ((aKind collisionProblemOf: theServers in: aWorkSession)
				includesSubstring: 'rename it in ' , aFile fullName).
	^ theServers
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

{ #category : 'support' }
GtLWorkbenchCodexExamples >> createdWorkSessionOf: aRequest [
	| anOperation |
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
GtLWorkbenchCodexExamples >> editedCodexHooksFileIsNoted [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 agent-workbench/request-9.18 .codex/hooks.json is the agent image''s (its record of the work session and the built-in writer) and .codex/config.toml the launch''s (the folder''s configuration record): an edit of the hooks file is noted, kept as it is, and the workbench no longer writes it'>
	| aWorkSession aKind aFolder aFile theNotes |
	aWorkSession := self
			codexWorkSessionWithSettings: [ :theSettings | theSettings at: #codexWritesHooks put: true ].
	aKind := aWorkSession spec agentKind.
	aFolder := aWorkSession agentFolder.
	aFile := aFolder directory / '.codex' / 'hooks.json'.
	self assert: aFile exists.
	self
		assert: ((aKind notesIn: aWorkSession workbench folder: aFolder)
				noneSatisfy: [ :each | each includesSubstring: 'was edited' ]).
	aFile ensureDelete
		writeStreamDo: [ :aStream | aStream nextPutAll: '{ "hooks": {} }' ].
	theNotes := aKind
			notesIn: aWorkSession workbench
			folder: (GtLAgentFolder directory: aFolder directory).
	self
		assert: (theNotes select: [ :each | each includesSubstring: 'was edited' ]) asArray
		equals: #('the agent folder''s .codex/hooks.json was edited since the workbench wrote it: it is kept as it is, and the workbench no longer writes it').
	^ theNotes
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
		equals: {#codexRunOnly
					-> 'Only the run''s servers (the Codex configuration''s own are turned off)'.
				#codexConfig -> 'The run''s and the Codex configuration''s servers'}.
	aRequest useMcpDeliveryChoice: #agentFolder.
	self
		assert: aRequest lastRefusal text
		equals: 'Codex gets its MCP servers in one of two ways: codexRunOnly, only the run''s servers with the Codex configuration''s own turned off, or codexConfig, the run''s and the Codex configuration''s servers; not agentFolder'.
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
	<gtLRequirement: 'agent-workbench/request-12.1 a Codex Terminal run gets its MCP servers in a -c mcp_servers override, which cannot carry a headers helper: a Codex request in Terminal with such a server is refused with the reason, and the server''s Configuration view says so in its Codex part'>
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
		equals: #('the headers helper of the MCP server entra needs Claude Code in Terminal: Codex''s mcp_servers override (-c) cannot carry it').
	self
		assert: (aServer configurationText
				includesSubstring: 'Codex in Terminal (-c mcp_servers={…}):' , String cr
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
		assert: (aDraft draftSpec agentKind settings asSpecDictionary includesKey: 'writesHooks')
				not.
	aWorkbench settings at: #codexWritesHooks put: true.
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
			codexWorkSessionWithSettings: [ :theSettings | theSettings at: #codexWritesHooks put: true ].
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
	aWrapper := (aSecond
			fileNamed: 'launch-' , aSecond agent currentRun launchId , '.sh') contents.
	self
		assert: (aWrapper lines
				includes: 'export GTL_WORKBENCH_REGISTRY='''
						, aSecond workbench layout registryDirectory fullName , '''').
	self
		assert: (aWrapper lines
				includes: 'export GTL_WORKBENCH_LAUNCH_ID=''' , aSecond agent currentRun launchId , '''').
	^ aHooks
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> hooksFileNoLongerChosenIsRemovedAtRefresh [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 a .codex/hooks.json the agent image wrote and the rendered configuration no longer holds (the work session''s settings no longer ask for hooks) is removed at Refresh configuration by the agent image, as other owned files are, which its dry run says first'>
	| aWorkSession aHooks anAction aPlan |
	aWorkSession := self
			answeringRefreshes: (self
					codexWorkSessionWithSettings: [ :theSettings | theSettings at: #codexWritesHooks put: true ]).
	aHooks := aWorkSession agentFolder directory / '.codex' / 'hooks.json'.
	self assert: aHooks exists.
	aWorkSession spec agentKind settings writesHooks: false.
	anAction := GtLWorkbenchExamples new refreshActionOf: aWorkSession.
	aPlan := anAction plan.
	anAction confirm: aPlan.
	self assert: aPlan isDone description: [ aPlan summary ].
	self
		assert: (aPlan steps second message includesSubstring: '.codex/hooks.json').
	self assert: aHooks exists not.
	self
		assert: (aWorkSession agentFolder directory / '.codex' / 'config.toml') exists not.
	^ aWorkSession
]

{ #category : 'codex mcp servers' }
GtLWorkbenchCodexExamples >> listingKeepsNoSecretValues [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 the listing of Codex''s own servers is parsed in memory and keeps only names, transports, host:port or the command''s basename, enabled and sources: no header, URL query, argument or environment value reaches the run record, the step''s message or the trace'>
	| aWorkSession aRecord aStep |
	aWorkSession := self
			createdWorkSessionOf: (self codexRequestListing: self codexListing).
	aRecord := STON toString: aWorkSession agent currentRun writtenDictionary.
	aStep := aWorkSession operations last steps
			detect: [ :each | each label = 'Read the agent''s own MCP servers' ].
	{aRecord.
		aStep message.
		self traceTextOf: aWorkSession operations last}
		, ((aWorkSession fileNamed: 'x') parent allFiles
				, aWorkSession agentFolder directory allFiles
				collect: [ :each | each contents ])
		do: [ :aText | 
			#('q-secret' 'h-secret' 'a-secret' 'e-secret' 'DOCS_TOKEN' 'FILES_SECRET' '/opt/tools')
				do: [ :aSecret | 
					self
						assert: (aText includesSubstring: aSecret) not
						description: [ aSecret , ' is kept' ] ] ].
	self
		assert: (aWorkSession agent currentRun mcpServers ownServers servers
				collect: [ :each | each where ]) asArray
		equals: #('127.0.0.1:7777' 'files-server' 'old-server').
	^ aWorkSession
]

{ #category : 'codex mcp servers' }
GtLWorkbenchCodexExamples >> mcpServersViewShowsTheEffectiveSet [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 agent-workbench/request-15.8 the MCP servers view lists the servers the agent gets: this work session''s and those of the agent''s own configuration that the last launch read, each with its source and what it is for the run (given, turned off for the run, off in its configuration)'>
	| aWorkSession aView theRows |
	aWorkSession := self createdWorkSessionOf: (self codexRequestListing: self codexListing).
	aView := aWorkSession gtMcpServersFor: GtPhlowEmptyView new.
	self
		assert: (aView columns collect: [ :each | each title asString ]) asArray
		equals: #('Name' 'Source' 'Kind' 'Where' 'For the agent' 'Tool names').
	theRows := aView itemsProviderComputation value
			collect: [ :each | 
				{(each key isKindOf: GtLAgentOwnMcpServer)
						ifTrue: [ each key name ]
						ifFalse: [ each key serverNameIn: aWorkSession ].
					each value} ].
	self
		assert: theRows asArray
		equals: #(#('gtoolkit' 'given') #('docs' 'turned off for the run') #('files' 'turned off for the run') #('old' 'off in its configuration')).
	aWorkSession spec agentKind mcpDelivery: GtLCodexMcpDelivery new.
	self
		assert: ((aWorkSession gtMcpServersFor: GtPhlowEmptyView new) itemsProviderComputation
				value collect: [ :each | each value ]) asArray
		equals: #('given' 'given too' 'given too' 'off in its configuration').
	^ aView
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> profileWithTheModelFromTheCodexHomeSaysSoOnce [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 a profile whose Codex sign-in type leaves the model to the Codex home says so once in its description, then the settings Codex gets'>
	| aProfile aText |
	aProfile := GtLWorkbenchProfile localBuildWithCodex.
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
GtLWorkbenchCodexExamples >> rulesAreNotWrittenIntoAnAgentsFileAnotherWriterWrote [
	"An AGENTS.md that another writer of the existing agent folder wrote is not the new work session's either: its writer keeps it as it is, and the New session form says who wrote it."

	<gtExample>
	<return: #GtLWorkSessionRequest>
	<gtLRequirement: 'agent-workbench/request-12.1 a Codex request on an existing agent folder whose AGENTS.md another writer wrote notes that its instructions and rules are not written into it, and names that writer'>
	| aRequest aSource aFolder anAgentFolder |
	aRequest := self codexRequest.
	aSource := aRequest workbench agentHome / 'rules' / 'be-brief.md'.
	aSource ensureCreateFile
		writeStreamDo: [ :aStream | aStream nextPutAll: 'Answer in one sentence.' ].
	aRequest addConfigurationPart: (GtLRulesPart sources: {aSource fullName}).
	aFolder := (aRequest workbench layout root / 'written-folder') ensureCreateDirectory.
	anAgentFolder := GtLAgentFolder directory: aFolder.
	anAgentFolder writeOwnedFile: 'AGENTS.md' contents: 'Instructions of another writer.'.
	anAgentFolder saveManifest.
	aRequest useExistingAgentFolder: aFolder fullName.
	self
		assert: (aRequest notes
				includes: 'the agent folder''s AGENTS.md, written by the workbench image, is kept as it is: Rules (be-brief.md) is not written into it').
	self
		assert: (aRequest notes
				anySatisfy: [ :each | each beginsWith: 'the agent folder''s AGENTS.md, written by the workbench image, is kept as it is: Instructions' ]).
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> rulesAreNotWrittenIntoTheFoldersOwnAgentsFile [
	"Codex reads its rules as sections of AGENTS.md. In an existing agent folder whose AGENTS.md is the user's own, the workbench keeps that file as it is, so neither the instructions nor the rules reach it: the New session form says so."

	<gtExample>
	<return: #GtLWorkSessionRequest>
	<gtLRequirement: 'agent-workbench/request-12.1 a Codex request on an existing agent folder whose AGENTS.md is the user''s own notes that its instructions and rules are not written into it, and Create keeps the file'>
	| aRequest aSource aFolder |
	aRequest := self codexRequest.
	aSource := aRequest workbench agentHome / 'rules' / 'be-brief.md'.
	aSource ensureCreateFile
		writeStreamDo: [ :aStream | aStream nextPutAll: 'Answer in one sentence.' ].
	aRequest addConfigurationPart: (GtLRulesPart sources: {aSource fullName}).
	aFolder := (aRequest workbench layout root / 'own-folder') ensureCreateDirectory.
	(aFolder / 'AGENTS.md')
		writeStreamDo: [ :aStream | aStream nextPutAll: 'My own instructions.' ].
	aRequest useExistingAgentFolder: aFolder fullName.
	self
		assert: (aRequest notes
				includes: 'the agent folder''s own AGENTS.md is kept as it is: Rules (be-brief.md) is not written into it').
	self
		assert: (aRequest notes
				anySatisfy: [ :each | each beginsWith: 'the agent folder''s own AGENTS.md is kept as it is: Instructions' ]).
	self assert: (aRequest workbench create: aRequest) isDone.
	self assert: (aFolder / 'AGENTS.md') contents equals: 'My own instructions.'.
	^ aRequest
]

{ #category : 'support' }
GtLWorkbenchCodexExamples >> traceTextOf: anOperation [
	"The text of the operation's trace: each step and entry with its details."

	| aBlock |
	^ String
		streamContents: [ :aStream | 
			aBlock := [ :each | 
				aStream
					nextPutAll: each traceLabel asString;
					space;
					nextPutAll: each traceDetailText asString;
					lf.
				each traceChildren do: aBlock ].
			anOperation steps do: aBlock ]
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
	aRecord := aFolder trustAddedIn: aConfig.
	self assert: (aRecord at: 'file') equals: aConfig fullName.
	self
		assert: (aKind untrust: aFolder directory in: aWorkSession)
		equals: 'trust removed'.
	self assert: aConfig contents equals: anOriginal.
	self
		assert: (aKind untrust: aFolder directory in: aWorkSession)
		equals: 'kept: the workbench did not add the trust entry in ' , aConfig fullName.
	self assert: aFolder trustAddedByWorkbench not.
	self assert: aConfig contents equals: anOriginal.
	^ aConfig
]

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> trustKeepsATableTheUserHad [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 a folder whose table the user had in the Codex home''s config.toml is already trusted: nothing is appended, and nothing is removed later; an added table the user changed since is kept'>
	| aFileSystem aConfig aTrustFile anOriginal anAdded aHost |
	aFileSystem := FileSystem memory.
	aConfig := aFileSystem / 'config.toml'.
	anOriginal := '[projects."/work/a"]
trust_level = "trusted"
' withUnixLineEndings.
	aConfig writeStreamDo: [ :aStream | aStream nextPutAll: anOriginal ].
	aTrustFile := GtLCodexTrustFile on: aConfig.
	aHost := GtLFakeHost on: GtLHost macOS.
	self assert: (aTrustFile trust: '/work/a' through: aHost) isNil.
	self assert: aHost changes isEmpty.
	self assert: aConfig contents equals: anOriginal.
	anAdded := aTrustFile trust: '/work/b c' through: aHost.
	self
		assert: (aHost changes collect: [ :each | each at: 'intent' ]) asArray
		equals: #('replaceFile').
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
		assert: (aTrustFile untrust: anAdded through: aHost)
		equals: 'kept: the trust entry the workbench added is not in /config.toml as it was added'.
	self assert: (aConfig contents includesSubstring: '"untrusted"').
	^ aTrustFile
]

{ #category : 'support' }
GtLWorkbenchCodexExamples >> turnOffOfDocsAndFiles [
	"The -c override of a run whose Codex configuration has the enabled servers docs and files: both turned off, beside the run's own server."

	^ '-c ''mcp_servers={docs={enabled=false, url="http://127.0.0.1:9/"}, files={enabled=false, command="false"}, gtoolkit={url="http://127.0.0.1:8300/"}}'''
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

{ #category : 'examples' }
GtLWorkbenchCodexExamples >> usersCodexConfigurationIsLeftAsItIs [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 the workbench writes no .codex/config.toml: a file the user keeps in the agent folder stays as it is through a Prepare launch, and no note calls it edited'>
	| aWorkSession aKind aFolder aFile anEdited |
	aWorkSession := self codexWorkSession.
	aKind := aWorkSession spec agentKind.
	aFolder := aWorkSession agentFolder.
	aFile := aFolder directory / '.codex' / 'config.toml'.
	self assert: aFile exists not.
	anEdited := 'model = "mine"' , String lf.
	aFile ensureCreateFile
		writeStreamDo: [ :aStream | aStream nextPutAll: anEdited ].
	self
		assert: (aKind prepareAgentFolderFor: aWorkSession agent currentRun in: aWorkSession)
		equals: ''.
	self assert: aFile contents equals: anEdited.
	self assert: (aFolder configuration ownsFile: '.codex/config.toml') not.
	self
		assert: ((aKind notesIn: aWorkSession workbench folder: aFolder)
				noneSatisfy: [ :each | each includesSubstring: 'was edited' ]).
	^ aFile
]
