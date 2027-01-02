"
I test the agent image's ACP driver, {{gtClass:GtLAcpSessionDriver}}, as the workbench image drives it, with the ACP protocol in memory.

No adapter process starts, each driver has its own registry, and its world is never shown; the Continue examples write a small Claude Code or Codex folder into a temporary folder on disk, and delete it.

The examples cover:
- starting a run: the session gets the adapter's id, and the client is the one the request names, Claude Code by default or Codex ({{gtMethod:GtLAcpSessionDriverExamples>>#driverCreatesTheClientTheRequestNames}})
- failed starts: a failed start is a state with its message, a request of a newer format is refused, and a stop while starting or a failure after the session exists closes it ({{gtMethod:GtLAcpSessionDriverExamples>>#failedStartIsAState}})
- the request's settings: model, mode, language and options are applied once the session exists, and an option the adapter does not offer is a note ({{gtMethod:GtLAcpSessionDriverExamples>>#acpDriverAppliesTheSettingsOnceTheSessionExists}})
- the adapter's environment: MCP secrets are expanded from the request's environment, the harness variables are removed, and Claude Code's strict MCP option works only through claude-agent-acp
- Continue: a live session of the conversation is closed first, and Continue is refused while the conversation works ({{gtMethod:GtLAcpSessionDriverExamples>>#continueClosesTheLiveSessionAndLoadsTheConversation}})
- Continue per agent: a Claude Code conversation is loaded with its stored session, and a Codex one is resumed without a replay, or loaded when the request says so, or fails with the reason when the adapter cannot resume ({{gtMethod:GtLAcpSessionDriverExamples>>#codexContinueResumesWithoutReplay}})
- what the workbench image reads: pending permission requests and questions, of subagents too, the ended prompts with the latest stop reason, the live configuration options and a tool call by its id ({{gtMethod:GtLAcpSessionDriverExamples>>#subAgentRequestsAndQuestionsAreListedAndAnswered}})
- the ACP tab: it opens in the marked world, waits when there is no world, and opens for every live session when a GT window opens later

{{gtExample:GtLAcpSessionDriverExamples>>#failedStartIsAState|codeExpanded=false|previewExpanded=true}}

{{gtExample:GtLAcpSessionDriverExamples>>#codexContinueResumesWithoutReplay|codeExpanded=false|previewExpanded=true}}
"
Class {
	#name : 'GtLAcpSessionDriverExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-AgentImage-Examples-Agent',
	#package : 'Gt4Llm-Workbench-AgentImage-Examples',
	#tag : 'Agent'
}

{ #category : 'examples' }
GtLAcpSessionDriverExamples >> aClientWithoutClaudeCodeSettingsGetsTheLanguageAsASystemPrompt [
	"A Claude Code client whose configuration has no SDK options, as in an agent image whose gt4llm is older, cannot take Claude Code's language setting: the language is an appended system prompt, and the state of the launch says that a conversation begun in another run mode does not keep it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.22 a Claude Code client without SDK options gets the language as an appended system prompt, and the launch notes it'>
	| aDriver aState aNew aTransport |
	aDriver := self
			driverWithTransport: [ :aConfiguration :aDirectory | aTransport := self settingsTransportOffering: #('model') ].
	aDriver
		startFromSton: (self
				requestFor: 'run1'
				resume: nil
				with: (Dictionary new
						at: 'client' put: 'GtLExampleClaudeClientWithoutSdkOptions';
						at: 'language' put: 'German';
						yourself)).
	aState := self stateOf: 'run1' in: aDriver.
	self assert: (aState at: 'state') = 'ready' description: [ aState printString ].
	self
		assert: (aDriver sessionAt: 'run1') client configuration systemPrompt instructions
				children first instructionString
		equals: 'Always respond in German.'.
	aNew := aTransport sentMessages
			detect: [ :each | (each at: 'method' ifAbsent: [ '' ]) = 'session/new' ].
	self assert: ((aNew at: 'params') at: 'systemPrompt') notNil.
	self assert: (aState at: 'notes') equals: aDriver languageAsSystemPromptNote.
	aDriver stop: 'run1'.
	^ aDriver
]

{ #category : 'examples' }
GtLAcpSessionDriverExamples >> aMemoryThroughAnotherAcpAdapterFailsWithEachReason [
	<gtExample>
	<return: #ByteString>
	<gtLRequirement: 'agent-workbench/request-6.10 agent-workbench/request-9.3 Claude Code options reach only claude-agent-acp: a start through an adapter of another name with the settings of a memory choice fails before any prompt, saying why and what to choose instead; with strict delivery too, it names both reasons'>
	| run aMessage |
	run := [ :theOptions | 
		| aDriver aState |
		aDriver := self
				driverWithTransport: [ :aConfiguration :aDirectory | self claudeTransportNamed: 'other-acp' recordingIn: OrderedCollection new ].
		aDriver
			startFromSton: (self
					requestFor: 'run1'
					resume: nil
					with: (Dictionary new
							at: 'claudeCodeOptions' put: theOptions;
							at: 'nonStrictDeliveryLabel'
								put: 'The run''s servers and the folder''s .mcp.json';
							yourself)).
		aState := self stateOf: 'run1' in: aDriver.
		self assert: (aState at: 'state') equals: 'failed'.
		self assert: (aDriver isRunning: 'run1') not.
		aState at: 'message' ].
	self
		assert: (run
				value: {'settings' -> {'autoMemoryEnabled' -> false} asDictionary} asDictionary)
		equals: 'the ACP adapter other-acp takes no Claude Code options, so it cannot pass the settings of the memory choice: use @agentclientprotocol/claude-agent-acp, or the memory Claude''s default'.
	aMessage := run
			value: {'strictMcpConfig' -> true.
					'settings' -> {'autoMemoryEnabled' -> false} asDictionary} asDictionary.
	self
		assert: aMessage
		equals: 'the ACP adapter other-acp takes no Claude Code options, so it cannot run with only the run''s MCP servers nor pass the settings of the memory choice: use @agentclientprotocol/claude-agent-acp, or the MCP delivery The run''s servers and the folder''s .mcp.json or the memory Claude''s default'.
	^ aMessage
]

{ #category : 'examples' }
GtLAcpSessionDriverExamples >> acpDriverAppliesTheSettingsOnceTheSessionExists [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.5 agent-workbench/request-9.22 the agent image applies the Claude settings of the request: the model when the session is created, the language as Claude Code''s language setting in the SDK options (not a system prompt, which a conversation begun in a Terminal would not keep), then effort and ultracode once the session exists; an option the adapter does not offer is skipped with a note, never a failure'>
	| aTransport aDriver aDriverOfAnOlderAdapter aConfiguration aNew aState |
	aDriver := self
			driverWithTransport: [ :aClientConfiguration :aDirectory | aTransport := self settingsTransportOffering: #('model' 'effort' 'ultracode') ].
	aDriver
		startFromSton: (self
				requestFor: 'run1'
				resume: nil
				with: (Dictionary new
						at: 'model' put: 'opus[1m]';
						at: 'effort' put: 'high';
						at: 'ultracode' put: 'on';
						at: 'language' put: 'German';
						yourself)).
	aState := self stateOf: 'run1' in: aDriver.
	self assert: (aState at: 'state') equals: 'ready'.
	aConfiguration := (aDriver sessionAt: 'run1') client configuration.
	self assert: aConfiguration model equals: 'opus[1m]'.
	aNew := aTransport sentMessages
			detect: [ :each | (each at: 'method' ifAbsent: [ '' ]) = 'session/new' ].
	self
		assert: (aConfiguration sdkOptions at: 'settings')
		equals: {'language' -> 'German'} asDictionary.
	self assert: ((aNew at: 'params') at: 'systemPrompt' ifAbsent: [ nil ]) isNil.
	self
		assert: (self setConfigOptionsSentBy: aTransport)
		equals: {'model' -> 'opus[1m]'.
				'effort' -> 'high'.
				'ultracode' -> 'on'}.
	self assert: (aState includesKey: 'notes') not.
	aDriver stop: 'run1'.
	aDriverOfAnOlderAdapter := self
			driverWithTransport: [ :aClientConfiguration :aDirectory | aTransport := self settingsTransportOffering: #('effort') ].
	aDriverOfAnOlderAdapter
		startFromSton: (self
				requestFor: 'run2'
				resume: nil
				with: (Dictionary new
						at: 'effort' put: 'high';
						at: 'ultracode' put: 'on';
						yourself)).
	aState := self stateOf: 'run2' in: aDriverOfAnOlderAdapter.
	self assert: (aState at: 'state') equals: 'ready'.
	self
		assert: (self setConfigOptionsSentBy: aTransport)
		equals: {'effort' -> 'high'}.
	self
		assert: (aState at: 'notes')
		equals: 'ultracode on skipped: the adapter does not offer it'.
	aDriverOfAnOlderAdapter stop: 'run2'.
	^ aDriver
]

{ #category : 'examples' }
GtLAcpSessionDriverExamples >> acpDriverCountsTheEndedPromptsWithTheLatestStopReason [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.4 the agent image''s state of an ACP run says how many of its prompts ended and the ACP stop reason of the latest, so that the workbench image sees every end of a turn, also one between its probes; a turn replayed from a loaded conversation and the turn in progress did not end'>
	| aDriver aSession aState |
	aDriver := self
			driverWithTransport: [ :aConfiguration :aDirectory | GtLACPExamples new transport ].
	aDriver startFromSton: (self requestFor: 'run1' resume: nil).
	aState := self stateOf: 'run1' in: aDriver.
	self assert: (aState at: 'completedPrompts') equals: 0.
	self assert: (aState includesKey: 'stopReason') not.
	aSession := aDriver sessionAt: 'run1'.
	aSession turns
		add: (GtLACPPromptTurn new
				session: aSession;
				state: GtLACPPromptTurnReplayedState new;
				yourself).
	#('end_turn' 'cancelled')
		do: [ :aReason | 
			| aTurn |
			aTurn := GtLACPPromptTurn new
					session: aSession;
					yourself.
			aSession turns add: aTurn.
			aTurn performComplete: aReason ].
	aSession turns
		add: (GtLACPPromptTurn new
				session: aSession;
				yourself).
	aState := STON fromString: (aDriver stateOf: 'run1').
	self assert: (aState at: 'completedPrompts') equals: 2.
	self assert: (aState at: 'stopReason') equals: 'cancelled'.
	aDriver stop: 'run1'.
	^ aDriver
]

{ #category : 'examples' }
GtLAcpSessionDriverExamples >> acpDriverExpandsMcpVariablesFromTheRequestEnvironment [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.12 an MCP server of the ACP session names its secrets as ${NAME}: the agent image expands them in the URL, the command, the arguments, the headers and env from the environment of the request it is started with; a name the environment does not set stays as written'>
	| aTransport aDriver aNew theServers aDocs aFiles |
	aDriver := self
			driverWithTransport: [ :aClientConfiguration :aDirectory | aTransport := self settingsTransportOffering: #() ].
	aDriver
		startFromSton: (self
				requestFor: 'run1'
				resume: nil
				with: (Dictionary new
						at: 'environment'
							put: (Dictionary new
									at: 'DOCS_TOKEN' put: 'token-1';
									at: 'FILES_ROOT' put: '/tmp/files';
									at: 'DOCS_PATH' put: 'v2';
									at: 'FILES_HOME' put: '/opt/files';
									yourself);
						at: 'mcpServers'
							put: {Dictionary new
										at: 'type' put: 'http';
										at: 'name' put: 'docs';
										at: 'url' put: 'https://docs.example.com/${DOCS_PATH}/mcp';
										at: 'headers'
											put: {Dictionary new
														at: 'name' put: 'Authorization';
														at: 'value' put: 'Bearer ${DOCS_TOKEN}';
														yourself.
													Dictionary new
														at: 'name' put: 'X-Other';
														at: 'value' put: '${NOT_SET}';
														yourself};
										yourself.
									Dictionary new
										at: 'name' put: 'files';
										at: 'command' put: '${FILES_HOME}/bin/files-mcp';
										at: 'args' put: #('--root' '${FILES_ROOT}');
										at: 'env'
											put: {Dictionary new
														at: 'name' put: 'ROOT';
														at: 'value' put: '${FILES_ROOT}/docs';
														yourself};
										yourself};
						yourself)).
	self assert: ((self stateOf: 'run1' in: aDriver) at: 'state') equals: 'ready'.
	aNew := aTransport sentMessages
			detect: [ :each | (each at: 'method' ifAbsent: [ '' ]) = 'session/new' ].
	theServers := (aNew at: 'params') at: 'mcpServers'.
	aDocs := theServers detect: [ :each | (each at: 'name') = 'docs' ].
	self
		assert: ((aDocs at: 'headers') collect: [ :each | each at: 'value' ]) asArray
		equals: #('Bearer token-1' '${NOT_SET}').
	self assert: (aDocs at: 'url') equals: 'https://docs.example.com/v2/mcp'.
	aFiles := theServers detect: [ :each | (each at: 'name') = 'files' ].
	self assert: ((aFiles at: 'env') first at: 'value') equals: '/tmp/files/docs'.
	self assert: (aFiles at: 'command') equals: '/opt/files/bin/files-mcp'.
	self assert: (aFiles at: 'args') asArray equals: #('--root' '/tmp/files').
	aDriver stop: 'run1'.
	^ aDriver
]

{ #category : 'examples' }
GtLAcpSessionDriverExamples >> acpDriverFindsAToolCallById [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.14 the agent image answers the ACP tool call of a run''s session by the tool use id, for the workbench image''s inspector; none once the call or the session is gone'>
	| aDriver aCall |
	aDriver := self
			driverWithTransport: [ :aConfiguration :aDirectory | GtLACPExamples new transport ].
	aDriver startFromSton: (self requestFor: 'run1' resume: nil).
	self assert: ((self stateOf: 'run1' in: aDriver) at: 'state') equals: 'ready'.
	GtLACPExamples new
		sendUpdate: {'sessionUpdate' -> 'tool_call'.
				'toolCallId' -> 'toolu_bdrk_01'.
				'title' -> 'smalltalkCodeEvaluation'.
				'status' -> 'pending'.
				'kind' -> 'other'} asDictionary
		to: (aDriver sessionAt: 'run1').
	aCall := aDriver toolCallWithId: 'toolu_bdrk_01' of: 'run1'.
	self assert: aCall id equals: 'toolu_bdrk_01'.
	self assert: (aDriver toolCallWithId: 'toolu_bdrk_09' of: 'run1') isNil.
	self assert: (aDriver toolCallWithId: 'toolu_bdrk_01' of: 'run9') isNil.
	aDriver stop: 'run1'.
	^ aCall
]

{ #category : 'examples' }
GtLAcpSessionDriverExamples >> acpDriverRefusesARequestOfANewerFormat [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 the agent image''s ACP driver reads the request''s format: a request a newer workbench image wrote fails its start at once with the reason, and no adapter starts; a request of its own format starts'>
	| aDriver theStarts aState |
	theStarts := 0.
	aDriver := self
			driverWithTransport: [ :aConfiguration :aDirectory | 
				theStarts := theStarts + 1.
				GtLACPExamples new transport ].
	self
		assert: (aDriver
				startFromSton: (self
						requestFor: 'run1'
						resume: nil
						with: (Dictionary new
								at: 'formatVersion' put: 2;
								yourself)))
		equals: 'failed'.
	aState := self stateOf: 'run1' in: aDriver.
	self assert: (aState at: 'state') equals: 'failed'.
	self
		assert: ((aState at: 'message')
				beginsWith: 'the ACP request is format 2, newer than format 1, the newest the workbench code of this image reads').
	self assert: theStarts equals: 0.
	aDriver
		startFromSton: (self
				requestFor: 'run2'
				resume: nil
				with: (Dictionary new
						at: 'formatVersion' put: 1;
						yourself)).
	self assert: ((self stateOf: 'run2' in: aDriver) at: 'state') equals: 'ready'.
	self assert: theStarts equals: 1.
	aDriver stop: 'run2'.
	^ aState
]

{ #category : 'examples' }
GtLAcpSessionDriverExamples >> acpDriverReportsAndChangesTheLiveSettings [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.7 agent-workbench/request-4.4 the agent image reports the live configuration options of a run''s ACP session and applies a change from the workbench image''s header; a change it cannot apply is an answer, never an error; the agent image reports the context the ACP session uses, once the adapter reported it'>
	| aTransport aDriver theOptions aState |
	aDriver := self
			driverWithTransport: [ :aClientConfiguration :aDirectory | aTransport := self settingsTransportOffering: #('model' 'effort') ].
	aDriver
		startFromSton: (self
				requestFor: 'run1'
				resume: nil
				with: Dictionary new).
	aState := self stateOf: 'run1' in: aDriver.
	self assert: (aState at: 'state') equals: 'ready'.
	self assert: (aState includesKey: 'contextUsed') not.
	theOptions := STON fromString: (aDriver configOptionsOf: 'run1').
	self
		assert: (theOptions collect: [ :each | each at: 'id' ]) asArray
		equals: #('model' 'effort').
	self
		assert: (aDriver
				setConfigOption: 'effort'
				value: 'high'
				of: 'run1')
		equals: 'ok'.
	self
		assert: (self setConfigOptionsSentBy: aTransport)
		equals: {'effort' -> 'high'}.
	self
		assert: (aDriver
				setConfigOption: 'fast'
				value: 'on'
				of: 'run1')
		equals: 'the adapter does not offer fast'.
	self
		assert: (aDriver
				setConfigOption: 'effort'
				value: 'high'
				of: 'run9')
		equals: 'the agent image has no ACP session for run run9'.
	self assert: (STON fromString: (aDriver configOptionsOf: 'run9')) isEmpty.
	GtLACPExamples new
		sendUpdate: {'sessionUpdate' -> 'usage_update'.
				'used' -> 46000.
				'size' -> 200000} asDictionary
		to: (aDriver sessionAt: 'run1').
	aState := self stateOf: 'run1' in: aDriver.
	self assert: (aState at: 'contextUsed') equals: 46000.
	self assert: (aState at: 'contextSize') equals: 200000.
	aDriver stop: 'run1'.
	^ aDriver
]

{ #category : 'examples' }
GtLAcpSessionDriverExamples >> adapterStartsWithoutTheHarnessVariables [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 the adapter does not inherit the agent harness variables of the agent image: the named ones and the prefixed ones are removed (env -u), the ones the run sets are kept'>
	| aDriver aConfiguration |
	aDriver := self
			driverWithTransport: [ :aClientConfiguration :aDirectory | GtLACPExamples new transport ].
	aDriver
		inheritedEnvironment: (Dictionary new
				at: 'CLAUDECODE' put: '1';
				at: 'CLAUDE_CODE_SESSION_ID' put: 'harness';
				at: 'CLAUDE_CODE_USE_BEDROCK' put: '1';
				at: 'PATH' put: '/usr/bin';
				yourself).
	aDriver
		startFromSton: (self
				requestFor: 'run1'
				resume: nil
				with: (Dictionary new
						at: 'environment'
							put: (Dictionary new
									at: 'CLAUDE_CODE_USE_BEDROCK' put: '1';
									yourself);
						at: 'removedVariables' put: #('CLAUDECODE');
						at: 'removedPrefixes' put: #('CLAUDE_CODE_');
						at: 'permissionMode' put: nil;
						yourself)).
	self stateOf: 'run1' in: aDriver.
	aConfiguration := (aDriver sessionAt: 'run1') client configuration.
	self assert: aConfiguration executable equals: '/usr/bin/env'.
	self
		assert: aConfiguration arguments asArray
		equals: #('-u' 'CLAUDECODE' '-u' 'CLAUDE_CODE_SESSION_ID' 'claude-agent-acp').
	self
		assert: (aConfiguration environment at: 'CLAUDE_CODE_USE_BEDROCK')
		equals: '1'.
	aDriver stop: 'run1'.
	^ aDriver
]

{ #category : 'examples' }
GtLAcpSessionDriverExamples >> adapterVariablesAreRemovedThroughTheHost [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 the driver asks the agent image''s host to start the adapter without the harness variables: env -u on macOS and Linux, the fallback while the agent image''s own gt4llm only sets variables; a host that cannot remove them refuses the launch with its reason'>
	| aDriver aRequest aClient aPrevious aRefusal |
	aDriver := self
			driverWithTransport: [ :aClientConfiguration :aDirectory | GtLACPExamples new transport ].
	aRequest := STON
			fromString: (self
					requestFor: 'run1'
					resume: nil
					with: (Dictionary new
							at: 'removedVariables' put: #('CLAUDECODE');
							yourself)).
	aClient := aDriver clientFor: aRequest.
	self assert: aClient configuration executable equals: '/usr/bin/env'.
	self
		assert: aClient configuration arguments asArray
		equals: #('-u' 'CLAUDECODE' 'claude-agent-acp').
	aPrevious := GtLHost classVarNamed: #Current.
	GtLHost current: GtLHost windows.
	aRefusal := [ [ aDriver clientFor: aRequest.
		nil ] on: GtLHostRefusal do: [ :anError | anError return: anError messageText ] ]
			ensure: [ GtLHost current: aPrevious ].
	self
		assert: aRefusal
		equals: 'Launching an agent through ACP is not built for Windows yet: it needs the adapter''s .cmd shims and removing variables'.
	^ aClient configuration
]

{ #category : 'fixtures' }
GtLAcpSessionDriverExamples >> askPermissionIn: aSession [
	"As the adapter asks while a prompt runs: the request of GtLACPExamples>>pendingPermission."

	aSession prompt: 'Inspect the directory'.
	aSession connection transport
		receive: {'jsonrpc' -> '2.0'.
				'id' -> 'permission-1'.
				'method' -> 'session/request_permission'.
				'params'
					-> {'sessionId' -> aSession remoteSessionId.
							'toolCall'
								-> {'toolCallId' -> 'tool-1'.
										'title' -> 'Read directory'.
										'status' -> 'pending'} asDictionary.
							'options'
								-> {{'optionId' -> 'allow'.
											'name' -> 'Allow once'.
											'kind' -> 'allow_once'} asDictionary.
										{'optionId' -> 'deny'.
											'name' -> 'Reject once'.
											'kind' -> 'reject_once'} asDictionary}} asDictionary} asDictionary
]

{ #category : 'examples' }
GtLAcpSessionDriverExamples >> claudeContinueHandsTheClientItsStoredSession [
	"A Claude Code conversation is loaded by its id; the client gets the stored session of the Claude folder the run's environment names (CLAUDE_CONFIG_DIR, else .claude in HOME), so the loaded chat keeps the stored title."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 agent-workbench/client-6.5 a Claude Code Continue through ACP loads the conversation by its id with the stored title'>
	| aDriver aFirst aRoot aConfig anId aSession aStored |
	aDriver := self
			driverWithTransport: [ :aConfiguration :aDirectory | GtLACPExamples new transport ].
	aDriver startFromSton: (self requestFor: 'run1' resume: nil).
	aFirst := self stateOf: 'run1' in: aDriver.
	anId := aFirst at: 'conversationId'.
	aRoot := FileLocator temp asFileReference / ('gtl-claude-home-' , UUID new asString36).
	[ aConfig := aRoot / '.claude'.
	(aConfig / 'projects' / '-tmp-project') ensureCreateDirectory.
	aConfig / 'projects' / '-tmp-project' / (anId , '.jsonl')
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: (STONJSON
						toString: {'type' -> 'custom-title'.
								'customTitle' -> 'The stored title'.
								'sessionId' -> anId} asDictionary);
				lf ].
	aDriver
		startFromSton: (self
				requestFor: 'run2'
				resume: anId
				with: {'environment' -> {'HOME' -> aRoot fullName} asDictionary} asDictionary).
	self assert: ((self stateOf: 'run2' in: aDriver) at: 'state') equals: 'ready'.
	aSession := aDriver sessionAt: 'run2'.
	aStored := aSession client storedSession.
	self assert: aStored notNil.
	self assert: aStored sessionId equals: anId.
	self assert: aSession conversationTitle equals: 'The stored title'.
	aDriver stop: 'run2' ] ensure: [ aRoot ensureDeleteAll ].
	^ aSession
]

{ #category : 'examples' }
GtLAcpSessionDriverExamples >> claudeThroughAcpStrictSendsStrictMcpConfig [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 the driver gives the request''s Claude Code options to the client as its SDK options, so claude-agent-acp gets strictMcpConfig in the _meta of session/new and the run has only the run''s servers'>
	| aDriver theMessages aState aNew |
	self
		assert: GtLAcpSessionDriver readsClaudeCodeOptions
		description: 'this image''s gt4llm takes no Claude Agent SDK options (GtLACPClaudeCodeClientConfiguration>>#sdkOptions:): strict through ACP cannot be checked here, and an agent image like it runs not strict'.
	theMessages := OrderedCollection new.
	aDriver := self
			driverWithTransport: [ :aConfiguration :aDirectory | 
				self
					claudeTransportNamed: GtLAcpSessionDriver strictAdapterName
					recordingIn: theMessages ].
	aDriver startFromSton: (self strictRequestFor: 'run1').
	aState := self stateOf: 'run1' in: aDriver.
	self assert: (aState at: 'state') = 'ready' description: [ aState printString ].
	aNew := theMessages
			detect: [ :each | (each at: 'method' ifAbsent: [ nil ]) = 'session/new' ].
	self
		assert: ((((aNew at: 'params') at: '_meta') at: 'claudeCode') at: 'options')
		equals: {'strictMcpConfig' -> true} asDictionary.
	aDriver stop: 'run1'.
	^ aNew
]

{ #category : 'fixtures' }
GtLAcpSessionDriverExamples >> claudeTransportNamed: anAgentName recordingIn: aCollection [
	"A fixture adapter that answers initialize with anAgentName as its agentInfo name and records each message the client sends."

	^ GtLACPMemoryTransport new
		responder: [ :aMessage :aTransport | 
			| aMethod |
			aCollection add: aMessage.
			aMethod := aMessage at: 'method' ifAbsent: [ '' ].
			aMethod = 'initialize'
				ifTrue: [ aTransport
						replyTo: aMessage
						result: {'protocolVersion' -> 1.
								'agentInfo' -> {'name' -> anAgentName} asDictionary.
								'agentCapabilities' -> {'loadSession' -> true} asDictionary.
								'authMethods' -> #()} asDictionary ].
			aMethod = 'session/new'
				ifTrue: [ aTransport
						replyTo: aMessage
						result: {'sessionId' -> 'session-strict'} asDictionary ] ];
		yourself
]

{ #category : 'examples' }
GtLAcpSessionDriverExamples >> codexContinueIsLoadedWhenTheRequestSaysSo [
	"In an agent image whose gt4llm cannot resume an ACP session the workbench image writes codexContinuesBy load into the request: the Codex conversation is then continued as before resume came, by session/load, and never by session/resume."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 agent-workbench/client-6.5 a Codex conversation continued through ACP is resumed when the agent image''s gt4llm can, and loaded as before otherwise'>
	| aTransport aDriver aRequest aState theMethods |
	aDriver := self
			driverWithTransport: [ :aConfiguration :aDirectory | aTransport := GtLACPExamples new transport ].
	aRequest := STON
			fromString: (self
					codexRequestFor: 'run1'
					resume: 't1'
					home: nil).
	aRequest at: 'codexContinuesBy' put: 'load'.
	aDriver startFromSton: (STON toString: aRequest).
	aState := self stateOf: 'run1' in: aDriver.
	self assert: (aState at: 'state') = 'ready' description: [ aState printString ].
	theMethods := (aTransport sentMessages collect: [ :each | each at: 'method' ])
			asArray.
	self assert: (theMethods includes: 'session/load').
	self assert: (theMethods includes: 'session/resume') not.
	aDriver stop: 'run1'.
	^ aState
]

{ #category : 'examples' }
GtLAcpSessionDriverExamples >> codexContinueResumesWithoutReplay [
	"When the image's gt4llm can resume, a Codex conversation is continued by resume only: the adapter gets session/resume of the stored id in the run's folder and no session/load, so nothing is replayed; the chat holds the turns of the rollout the Codex home keeps."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 agent-workbench/client-6.5 a Codex conversation continued through ACP, when the agent image''s gt4llm can resume, is resumed by its id and not replayed'>
	| aTransport aDriver aHome aState aSession |
	aHome := self codexHomeWithRolloutOf: 't1'.
	[ aDriver := self
			driverWithTransport: [ :aConfiguration :aDirectory | 
				aTransport := GtLACPReopenExamples new
						transportWithResume: true
						onResume: [ :aMessage :aFixture | aFixture replyTo: aMessage result: Dictionary new ] ].
	aDriver
		startFromSton: (self
				codexRequestFor: 'run1'
				resume: 't1'
				home: aHome).
	aState := self stateOf: 'run1' in: aDriver.
	self assert: (aState at: 'state') = 'ready' description: [ aState printString ].
	self assert: (aState at: 'conversationId') equals: 't1'.
	self
		assert: (aTransport sentMessages collect: [ :each | each at: 'method' ]) asArray
		equals: #('initialize' 'session/resume').
	self
		assert: ((aTransport sentMessages last at: 'params') at: 'sessionId')
		equals: 't1'.
	aSession := aDriver sessionAt: 'run1'.
	self assert: aSession turns notEmpty.
	aDriver stop: 'run1' ] ensure: [ aHome ensureDeleteAll ].
	^ aSession
]

{ #category : 'examples' }
GtLAcpSessionDriverExamples >> codexContinueWithoutResumeFailsWithItsReason [
	"When the image's gt4llm can resume, an adapter that cannot resume fails the Continue of a Codex conversation with the reason, and the conversation is not loaded by a replay: the adapter got only initialize."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 when the agent image''s gt4llm can resume and the ACP adapter cannot, the Continue of a Codex conversation fails with the reason and is not replayed'>
	| aTransport aDriver aState |
	aDriver := self
			driverWithTransport: [ :aConfiguration :aDirectory | 
				aTransport := GtLACPReopenExamples new
						transportWithResume: false
						onResume: [ :aMessage :aFixture | self error: 'resume must not be sent' ] ].
	aDriver
		startFromSton: (self
				codexRequestFor: 'run1'
				resume: 't1'
				home: nil).
	aState := self stateOf: 'run1' in: aDriver.
	self assert: (aState at: 'state') equals: 'failed'.
	self
		assert: ((aState at: 'message') includesSubstring: 'cannot resume a session')
		description: [ aState printString ].
	self
		assert: (aTransport sentMessages collect: [ :each | each at: 'method' ]) asArray
		equals: #('initialize').
	self assert: (aDriver isRunning: 'run1') not.
	^ aState
]

{ #category : 'fixtures' }
GtLAcpSessionDriverExamples >> codexHomeWithRolloutOf: aConversationId [
	"A Codex home on the disk, as CODEX_HOME names it in a request, with one rollout in Codex's real shape; the caller deletes it."

	| aHome aDay theFixtures |
	aHome := FileLocator temp asFileReference / ('gtl-codex-home-' , UUID new asString36).
	aDay := (aHome / 'sessions' / '2026' / '12' / '02') ensureCreateDirectory.
	theFixtures := GtLACPStoredSessionBuilderExamples new.
	aDay / ('rollout-2026-12-02T08-00-00-' , aConversationId , '.jsonl')
		writeStreamDo: [ :aStream | 
			theFixtures codexRealShapeRecords
				do: [ :each | 
					(each at: 'type') = 'session_meta'
						ifTrue: [ (each at: 'payload')
								at: 'id' put: aConversationId;
								at: 'cwd' put: FileLocator temp asFileReference fullName ].
					aStream
						nextPutAll: (theFixtures lineOf: each);
						lf ] ].
	^ aHome
]

{ #category : 'fixtures' }
GtLAcpSessionDriverExamples >> codexRequestFor: aLaunchId resume: aConversationId home: aCodexHomeOrNil [
	^ self
		requestFor: aLaunchId
		resume: aConversationId
		with: (Dictionary new
				at: 'client' put: 'GtLACPCodexClient';
				at: 'executable' put: 'codex-acp';
				at: 'environment'
					put: (aCodexHomeOrNil
							ifNil: [ Dictionary new ]
							ifNotNil: [ {'CODEX_HOME' -> aCodexHomeOrNil fullName} asDictionary ]);
				yourself)
]

{ #category : 'support' }
GtLAcpSessionDriverExamples >> codexTransport [
	"An adapter like codex-acp: it offers the model and the reasoning effort as options and the approvals with the sandbox as modes."

	^ GtLACPMemoryTransport new
		responder: [ :aMessage :aTransport | 
			| aMethod |
			aMethod := aMessage at: 'method' ifAbsent: [ '' ].
			aMethod = 'initialize'
				ifTrue: [ aTransport
						replyTo: aMessage
						result: {'protocolVersion' -> 1.
								'agentCapabilities'
									-> {'loadSession' -> true.
											'sessionCapabilities'
												-> {'systemPrompt' -> Dictionary new} asDictionary} asDictionary.
								'authMethods' -> #()} asDictionary ].
			aMethod = 'session/new'
				ifTrue: [ aTransport
						replyTo: aMessage
						result: {'sessionId' -> '019a2b3c-4d5e-7f60-8a9b-0c1d2e3f4a5b'.
								'modes'
									-> {'currentModeId' -> 'read-only'.
											'availableModes'
												-> (#('read-only' 'workspace-write' 'agent' 'agent-full-access')
														collect: [ :anId | 
															{'id' -> anId.
																'name' -> anId} asDictionary ])} asDictionary.
								'configOptions' -> (self configOptions: #('model' 'reasoning_effort'))}
								asDictionary ].
			aMethod = 'session/set_config_option'
				ifTrue: [ aTransport
						replyTo: aMessage
						result: {'configOptions' -> (self configOptions: #('model' 'reasoning_effort'))}
								asDictionary ].
			aMethod = 'session/set_mode'
				ifTrue: [ aTransport replyTo: aMessage result: Dictionary new ] ];
		yourself
]

{ #category : 'fixtures' }
GtLAcpSessionDriverExamples >> configOptions: theIds [
	^ (theIds
		collect: [ :anId | 
			{'id' -> anId.
				'name' -> anId.
				'category' -> anId.
				'type' -> 'select'.
				'currentValue' -> ''.
				'options' -> #()} asDictionary ]) asArray
]

{ #category : 'examples' }
GtLAcpSessionDriverExamples >> continueClosesTheLiveSessionAndLoadsTheConversation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 agent-workbench/client-6.5 a continue is one adapter per run: the live session of the conversation is closed and the conversation is loaded by its id for the new run'>
	| aDriver aFirst aState |
	aDriver := self
			driverWithTransport: [ :aConfiguration :aDirectory | GtLACPExamples new transport ].
	aDriver startFromSton: (self requestFor: 'run1' resume: nil).
	aFirst := self stateOf: 'run1' in: aDriver.
	aDriver
		startFromSton: (self
				requestFor: 'run2'
				resume: (aFirst at: 'conversationId')
				with: {'environment'
							-> {'CLAUDE_CONFIG_DIR' -> (FileLocator temp / ('gtl-no-store-' , UUID new asString36)) fullName} asDictionary} asDictionary).
	aState := self stateOf: 'run2' in: aDriver.
	self assert: (aState at: 'state') equals: 'ready'.
	self
		assert: (aState at: 'conversationId')
		equals: (aFirst at: 'conversationId').
	self assert: (aDriver sessionAt: 'run2') ~~ (aDriver sessionAt: 'run1').
	self assert: (aDriver isRunning: 'run1') not.
	self assert: (aDriver isRunning: 'run2').
	aDriver stop: 'run2'.
	^ aDriver
]

{ #category : 'examples' }
GtLAcpSessionDriverExamples >> continueIsRefusedWhileTheConversationWorks [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 a Continue never interrupts a working turn: the image refuses it (fresh check,) and the working session stays open'>
	| aDriver aFirst aLiveSession aState |
	aDriver := self
			driverWithTransport: [ :aConfiguration :aDirectory | GtLACPExamples new transport ].
	aDriver startFromSton: (self requestFor: 'run1' resume: nil).
	aFirst := self stateOf: 'run1' in: aDriver.
	aLiveSession := aDriver sessionAt: 'run1'.
	aLiveSession state: GtLACPSessionPromptingState new.
	self assert: ((STON fromString: (aDriver stateOf: 'run1')) at: 'working').
	aDriver
		startFromSton: (self requestFor: 'run2' resume: (aFirst at: 'conversationId')).
	aState := self stateOf: 'run2' in: aDriver.
	self assert: (aState at: 'state') equals: 'failed'.
	self assert: ((aState at: 'message') includesSubstring: 'working').
	self assert: aLiveSession isClosed not.
	self assert: (aDriver isRunning: 'run1').
	aLiveSession state: GtLACPSessionReadyState new.
	aDriver stop: 'run1'.
	^ aDriver
]

{ #category : 'examples' }
GtLAcpSessionDriverExamples >> driverCreatesTheClientTheRequestNames [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 the agent image creates the ACP client the request names: for Codex its client with the mode, the model and then the reasoning effort as an option of the adapter; a request without a client gets Claude Code; a client the image does not have fails the start with the reason'>
	| aTransport aDriver aState aSession |
	aDriver := self
			driverWithTransport: [ :aClientConfiguration :aDirectory | aTransport := self codexTransport ].
	aDriver
		startFromSton: (self
				requestFor: 'run1'
				resume: nil
				with: (Dictionary new
						at: 'client' put: 'GtLACPCodexClient';
						at: 'executable' put: 'codex-acp';
						at: 'model' put: 'gpt-5.5';
						at: 'permissionMode' put: 'workspace-write';
						at: 'configOptions'
							put: {Dictionary new
										at: 'id' put: 'reasoning_effort';
										at: 'value' put: 'high';
										yourself};
						yourself)).
	aState := self stateOf: 'run1' in: aDriver.
	self assert: (aState at: 'state') equals: 'ready'.
	aSession := aDriver sessionAt: 'run1'.
	self assert: aSession client class name equals: #GtLACPCodexClient.
	self
		assert: aSession remoteSessionId
		equals: '019a2b3c-4d5e-7f60-8a9b-0c1d2e3f4a5b'.
	self
		assert: (self setConfigOptionsSentBy: aTransport)
		equals: {'model' -> 'gpt-5.5'.
				'reasoning_effort' -> 'high'}.
	self
		assert: ((aTransport sentMessages
				select: [ :each | (each at: 'method' ifAbsent: [ '' ]) = 'session/set_mode' ])
				collect: [ :each | (each at: 'params') at: 'modeId' ]) asArray
		equals: #('workspace-write').
	aDriver stop: 'run1'.
	aDriver
		startFromSton: (self
				requestFor: 'run2'
				resume: nil
				with: Dictionary new).
	self assert: ((self stateOf: 'run2' in: aDriver) at: 'state') equals: 'ready'.
	self
		assert: (aDriver sessionAt: 'run2') client class name
		equals: #GtLACPClaudeCodeClient.
	aDriver stop: 'run2'.
	aDriver
		startFromSton: (self
				requestFor: 'run3'
				resume: nil
				with: (Dictionary new
						at: 'client' put: 'GtLACPNoSuchClient';
						yourself)).
	aState := self stateOf: 'run3' in: aDriver.
	self assert: (aState at: 'state') equals: 'failed'.
	self
		assert: ((aState at: 'message')
				includesSubstring: 'this agent image has no ACP client GtLACPNoSuchClient').
	^ aDriver
]

{ #category : 'fixtures' }
GtLAcpSessionDriverExamples >> driverWithTransport: aBlock [
	| aDriver |
	aDriver := GtLAcpSessionDriver new
			registry: GtLACPSessionRegistry new;
			transportFactory: aBlock;
			yourself.
	aDriver tabs world: BlSpace new.
	^ aDriver
]

{ #category : 'examples' }
GtLAcpSessionDriverExamples >> failedStartIsAState [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-9 a failed ACP start in the agent image is a state with its message, never an error in the channel''s evaluation'>
	| aDriver aState |
	aDriver := self
			driverWithTransport: [ :aConfiguration :aDirectory | self error: 'the adapter is missing' ].
	self
		assert: (aDriver startFromSton: (self requestFor: 'run1' resume: nil))
		equals: 'starting'.
	aState := self stateOf: 'run1' in: aDriver.
	self assert: (aState at: 'state') equals: 'failed'.
	self assert: (aState at: 'message') equals: 'the adapter is missing'.
	self assert: (aDriver isRunning: 'run1') not.
	self
		assert: ((STON fromString: (aDriver stateOf: 'other')) at: 'state')
		equals: 'unknown'.
	^ aDriver
]

{ #category : 'examples' }
GtLAcpSessionDriverExamples >> failureAfterTheSessionExistsClosesIt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 a start that fails after the ACP session exists (here: the tab cannot open) closes that session and its adapter; the state is failed'>
	| aDriver aState aSession |
	aDriver := self
			driverWithTransport: [ :aConfiguration :aDirectory | GtLACPExamples new transport ].
	aDriver tabs world: Object new.
	aDriver startFromSton: (self requestFor: 'run1' resume: nil).
	aState := self stateOf: 'run1' in: aDriver.
	self assert: (aState at: 'state') equals: 'failed'.
	aSession := aDriver sessionAt: 'run1'.
	self assert: aSession notNil.
	self assert: (aSession isClosed or: [ aSession isDisconnected ]).
	self assert: (aDriver isRunning: 'run1') not.
	^ aDriver
]

{ #category : 'examples' }
GtLAcpSessionDriverExamples >> noMarkedWorldIsReportedAndTheSessionStillStarts [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 agent-workbench/client-8.2 the tab goes only to the world the startup marked; without one (after the wait) the launch state says so, and the session still starts'>
	| aDriver aState |
	aDriver := self
			driverWithTransport: [ :aConfiguration :aDirectory | GtLACPExamples new transport ].
	aDriver tabs world: nil.
	self assert: aDriver tabs markedWorld isNil.
	aDriver
		startFromSton: (self
				requestFor: 'run1'
				resume: nil
				with: (Dictionary new
						at: 'worldTimeoutSeconds' put: 0.2;
						yourself)).
	aState := self stateOf: 'run1' in: aDriver.
	self assert: (aState at: 'state') equals: 'ready'.
	self
		assert: (aState at: 'tab' ifAbsent: [ nil ])
		equals: 'no world: the ACP tab was not opened'.
	aDriver stop: 'run1'.
	^ aDriver
]

{ #category : 'examples' }
GtLAcpSessionDriverExamples >> openToolsInMarkedWorldOpensTheTabsOfLiveSessions [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.8 when a GT window opens later, the agent image asks for the ACP tab of every live session that shows none, in the marked world: the tab is requested before the call answers, so the workbench image never reads an older tab state; a request in flight is not made twice, another world asks again, and an ended session gets none and keeps no world'>
	| aDriver aWorld anotherWorld |
	aDriver := self
			driverWithTransport: [ :aConfiguration :aDirectory | GtLACPExamples new transport ].
	aDriver tabs world: nil.
	#('run1' 'run2')
		do: [ :each | 
			aDriver
				startFromSton: (self
						requestFor: each
						resume: nil
						with: (Dictionary new
								at: 'worldTimeoutSeconds' put: 0;
								yourself)).
			self stateOf: each in: aDriver ].
	aDriver stop: 'run2'.
	aWorld := BlSpace new.
	aDriver tabs world: aWorld.
	self
		assert: (STON fromString: (aDriver openToolsInMarkedWorldWithin: 1))
		equals: #('run1').
	self
		assert: ((STON fromString: (aDriver stateOf: 'run1')) at: 'tab')
		equals: 'requested'.
	self
		assert: ((STON fromString: (aDriver stateOf: 'run2')) at: 'tab')
		equals: 'deferred: opens with the next world'.
	self assert: (self tasksOf: aWorld atLeast: 1) equals: 1.
	self
		assert: (STON fromString: (aDriver openToolsInMarkedWorldWithin: 1)) isEmpty.
	self assert: aWorld taskQueue tasks size equals: 1.
	anotherWorld := BlSpace new.
	aDriver tabs world: anotherWorld.
	self
		assert: (STON fromString: (aDriver openToolsInMarkedWorldWithin: 1))
		equals: #('run1').
	self assert: (self tasksOf: anotherWorld atLeast: 1) equals: 1.
	self assert: (aDriver tabs worldOf: 'run1') == anotherWorld.
	aDriver stop: 'run1'.
	self
		assert: (#('run1' 'run2') collect: [ :each | aDriver tabs worldOf: each ])
		equals: #(nil nil).
	^ aDriver
]

{ #category : 'examples' }
GtLAcpSessionDriverExamples >> pendingPermissionIsAnsweredThroughTheDriver [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.8 the agent image lists the permission requests a run''s ACP session waits for, with their options, and answers one by option id as the ACP tab does; an answer it cannot give is a text, never an error in the channel'>
	| aDriver aSession thePermissions aReply |
	aDriver := self
			driverWithTransport: [ :aConfiguration :aDirectory | GtLACPExamples new transport ].
	aDriver startFromSton: (self requestFor: 'run1' resume: nil).
	self assert: ((self stateOf: 'run1' in: aDriver) at: 'state') equals: 'ready'.
	self assert: (STON fromString: (aDriver pendingRequestsOf: 'run1')) isEmpty.
	aSession := aDriver sessionAt: 'run1'.
	self askPermissionIn: aSession.
	self
		assert: ((STON fromString: (aDriver stateOf: 'run1')) at: 'needsPermission').
	thePermissions := STON fromString: (aDriver pendingRequestsOf: 'run1').
	self assert: thePermissions size equals: 1.
	self assert: (thePermissions first at: 'kind') equals: 'permission'.
	self assert: (thePermissions first at: 'requestId') equals: 'permission-1'.
	self assert: (thePermissions first at: 'title') equals: 'Read directory'.
	self assert: (thePermissions first at: 'agent') isNil.
	self
		assert: ((thePermissions first at: 'options')
				collect: [ :each | (each at: 'id') -> (each at: 'kind') ]) asArray
		equals: {'allow' -> 'allow_once'.
				'deny' -> 'reject_once'}.
	self
		assert: (aDriver
				answerPermission: 'permission-1'
				with: 'always'
				of: 'run1')
		equals: 'the permission request has no option ''always'''.
	self
		assert: (aDriver
				answerPermission: 'permission-1'
				with: 'allow'
				of: 'run9')
		equals: 'the agent image has no ACP session for run run9'.
	self
		assert: (aDriver
				answerPermission: 'permission-1'
				with: 'allow'
				of: 'run1')
		equals: 'answered'.
	aReply := aSession connection transport sentMessages last.
	self assert: (aReply at: 'id') equals: 'permission-1'.
	self
		assert: ((aReply at: 'result') at: 'outcome')
		equals: {'outcome' -> 'selected'.
				'optionId' -> 'allow'} asDictionary.
	self assert: (STON fromString: (aDriver pendingRequestsOf: 'run1')) isEmpty.
	self
		assert: (aDriver
				answerPermission: 'permission-1'
				with: 'allow'
				of: 'run1')
		equals: 'not pending'.
	self assert: (STON fromString: (aDriver pendingRequestsOf: 'run9')) isEmpty.
	aDriver stop: 'run1'.
	^ aDriver
]

{ #category : 'fixtures' }
GtLAcpSessionDriverExamples >> requestFor: aLaunchId resume: aConversationId [
	^ self
		requestFor: aLaunchId
		resume: aConversationId
		with: Dictionary new
]

{ #category : 'fixtures' }
GtLAcpSessionDriverExamples >> requestFor: aLaunchId resume: aConversationId with: aDictionary [
	^ STON
		toString: (Dictionary new
				at: 'launchId' put: aLaunchId;
				at: 'directory' put: FileLocator temp fullName;
				at: 'environment' put: Dictionary new;
				at: 'mcpServers' put: #();
				at: 'executable' put: 'claude-agent-acp';
				at: 'arguments' put: #();
				at: 'prompt' put: '';
				at: 'resume' put: aConversationId;
				addAll: aDictionary;
				yourself)
]

{ #category : 'fixtures' }
GtLAcpSessionDriverExamples >> setConfigOptionsSentBy: aTransport [
	^ ((aTransport sentMessages
		select: [ :each | (each at: 'method' ifAbsent: [ '' ]) = 'session/set_config_option' ])
		collect: [ :each | ((each at: 'params') at: 'configId') -> ((each at: 'params') at: 'value') ])
		asArray
]

{ #category : 'fixtures' }
GtLAcpSessionDriverExamples >> settingsTransportOffering: theOptionIds [
	"An adapter that takes system prompts and offers the configuration options named, and answers each change."

	^ GtLACPMemoryTransport new
		responder: [ :aMessage :aTransport | 
			| aMethod |
			aMethod := aMessage at: 'method' ifAbsent: [ '' ].
			aMethod = 'initialize'
				ifTrue: [ aTransport
						replyTo: aMessage
						result: {'protocolVersion' -> 1.
								'agentCapabilities'
									-> {'loadSession' -> true.
											'sessionCapabilities'
												-> {'systemPrompt' -> Dictionary new} asDictionary} asDictionary.
								'authMethods' -> #()} asDictionary ].
			aMethod = 'session/new'
				ifTrue: [ aTransport
						replyTo: aMessage
						result: {'sessionId' -> ('session-' , (aMessage at: 'id') asString).
								'configOptions' -> (self configOptions: theOptionIds)} asDictionary ].
			aMethod = 'session/set_config_option'
				ifTrue: [ aTransport
						replyTo: aMessage
						result: {'configOptions' -> (self configOptions: theOptionIds)} asDictionary ].
			aMethod = 'session/set_mode'
				ifTrue: [ aTransport replyTo: aMessage result: Dictionary new ] ];
		yourself
]

{ #category : 'examples' }
GtLAcpSessionDriverExamples >> startWithoutAWorldDefersTheTab [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.8 an ACP start told not to wait for a world (no window at start) does not wait: its tab is deferred until a GT window opens, and the session starts'>
	| aDriver aState |
	aDriver := self
			driverWithTransport: [ :aConfiguration :aDirectory | GtLACPExamples new transport ].
	aDriver tabs world: nil.
	aDriver
		startFromSton: (self
				requestFor: 'run1'
				resume: nil
				with: (Dictionary new
						at: 'worldTimeoutSeconds' put: 0;
						yourself)).
	aState := self stateOf: 'run1' in: aDriver.
	self assert: (aState at: 'state') equals: 'ready'.
	self
		assert: (aState at: 'tab' ifAbsent: [ nil ])
		equals: 'deferred: opens with the next world'.
	aDriver stop: 'run1'.
	^ aDriver
]

{ #category : 'examples' }
GtLAcpSessionDriverExamples >> startedSessionAnswersTheAdaptersId [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 the agent image starts the ACP session in a protected process; its state carries the adapter''s session id; stop closes it'>
	| aDriver aState |
	aDriver := self
			driverWithTransport: [ :aConfiguration :aDirectory | GtLACPExamples new transport ].
	self
		assert: (aDriver startFromSton: (self requestFor: 'run1' resume: nil))
		equals: 'starting'.
	aState := self stateOf: 'run1' in: aDriver.
	self assert: (aState at: 'state') equals: 'ready'.
	self assert: (aState at: 'conversationId') notNil.
	self
		assert: (aState at: 'conversationId')
		equals: (aDriver sessionAt: 'run1') remoteSessionId.
	self assert: (aDriver isRunning: 'run1').
	self assert: (aDriver stop: 'run1') equals: 'stopped'.
	self assert: (aDriver isRunning: 'run1') not.
	self assert: (aDriver stop: 'run1') equals: 'notRunning'.
	^ aDriver
]

{ #category : 'fixtures' }
GtLAcpSessionDriverExamples >> stateOf: aLaunchId in: aDriver [
	"The start runs in its own process: wait until it left the starting state."

	| aState |
	50
		timesRepeat: [ aState := STON fromString: (aDriver stateOf: aLaunchId).
			(aState at: 'state') = 'starting' ifFalse: [ ^ aState ].
			(Delay forMilliseconds: 100) wait ].
	^ aState
]

{ #category : 'fixtures' }
GtLAcpSessionDriverExamples >> stateOf: aLaunchId in: aDriver until: aBlock [
	| aState |
	50
		timesRepeat: [ aState := STON fromString: (aDriver stateOf: aLaunchId).
			(aBlock value: (aState at: 'state')) ifTrue: [ ^ aState ].
			(Delay forMilliseconds: 100) wait ].
	^ aState
]

{ #category : 'examples' }
GtLAcpSessionDriverExamples >> stopWhileStartingClosesTheSessionOnceCreated [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 stop: of a launch that is still starting is not ''notRunning'': the session is closed as soon as the start created it'>
	| aDriver aReached aGate aState |
	aReached := Semaphore new.
	aGate := Semaphore new.
	aDriver := self
			driverWithTransport: [ :aConfiguration :aDirectory | 
				aReached signal.
				aGate waitTimeoutSeconds: 5.
				GtLACPExamples new transport ].
	aDriver startFromSton: (self requestFor: 'run1' resume: nil).
	self
		assert: (aReached waitTimeoutSeconds: 5) not
		description: 'the start did not reach the transport'.
	self assert: (aDriver stop: 'run1') equals: 'stopped while starting'.
	self assert: (aDriver isRunning: 'run1').
	aGate signal.
	aState := self
			stateOf: 'run1'
			in: aDriver
			until: [ :aName | aName = 'ended' ].
	self assert: (aState at: 'state') equals: 'ended'.
	self assert: (aDriver sessionAt: 'run1') isClosed.
	self assert: (aDriver isRunning: 'run1') not.
	^ aDriver
]

{ #category : 'fixtures' }
GtLAcpSessionDriverExamples >> strictRequestFor: aLaunchId [
	^ self
		requestFor: aLaunchId
		resume: nil
		with: (Dictionary new
				at: 'claudeCodeOptions' put: {'strictMcpConfig' -> true} asDictionary;
				at: 'nonStrictDeliveryLabel' put: 'The run''s servers and the folder''s .mcp.json';
				yourself)
]

{ #category : 'examples' }
GtLAcpSessionDriverExamples >> strictThroughAnotherAcpAdapterFailsWithTheReason [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 Claude Code options reach only claude-agent-acp: a strict start through an adapter of another name fails, before any prompt, saying why and which delivery runs without strict'>
	| aDriver aState |
	self
		assert: GtLAcpSessionDriver readsClaudeCodeOptions
		description: 'this image''s gt4llm takes no Claude Agent SDK options (GtLACPClaudeCodeClientConfiguration>>#sdkOptions:): strict through ACP cannot be checked here, and an agent image like it runs not strict'.
	aDriver := self
			driverWithTransport: [ :aConfiguration :aDirectory | self claudeTransportNamed: 'other-acp' recordingIn: OrderedCollection new ].
	aDriver startFromSton: (self strictRequestFor: 'run1').
	aState := self stateOf: 'run1' in: aDriver.
	self assert: (aState at: 'state') equals: 'failed'.
	self
		assert: (aState at: 'message')
		equals: 'the ACP adapter other-acp takes no Claude Code options, so it cannot run with only the run''s MCP servers: use @agentclientprotocol/claude-agent-acp, or the MCP delivery The run''s servers and the folder''s .mcp.json'.
	self assert: (aDriver isRunning: 'run1') not.
	^ aDriver
]

{ #category : 'examples' }
GtLAcpSessionDriverExamples >> subAgentRequestsAndQuestionsAreListedAndAnswered [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.8 the agent image lists what the agent waits for from the same source as needs permission: the permission requests of its subagents too, named by the subagent, and its questions (AskUserQuestion forms) with their fields and options; a question is answered by field or skipped, as in the ACP tab, and an answer the form refuses is a text and leaves it pending'>
	| aDriver aSession aHelper aChild theRequests aQuestion aReply |
	aDriver := self
			driverWithTransport: [ :aConfiguration :aDirectory | GtLACPExamples new transport ].
	aDriver startFromSton: (self requestFor: 'run1' resume: nil).
	self assert: ((self stateOf: 'run1' in: aDriver) at: 'state') equals: 'ready'.
	aSession := aDriver sessionAt: 'run1'.
	aSession prompt: 'Delegate the layout'.
	aHelper := GtLACPSubagentExamples new.
	aChild := aHelper
			announce: 'child-1'
			title: 'Designer'
			in: aSession.
	aHelper
		task: 'Choose a layout'
		from: aSession
		to: aChild
		id: 'child-task'.
	GtLACPPermissionScripterExamples new
		receivePermissionIn: aChild
		requestId: 'sub-permission'.
	GtLACPElicitationExamples new
		receive: (GtLACPElicitationExamples new questionParametersFor: aSession)
		id: 'question-1'
		in: aSession.
	self
		assert: ((STON fromString: (aDriver stateOf: 'run1')) at: 'needsPermission').
	theRequests := STON fromString: (aDriver pendingRequestsOf: 'run1').
	self
		assert: (theRequests collect: [ :each | (each at: 'kind') -> (each at: 'requestId') ])
				asArray
		equals: {'permission' -> 'sub-permission'.
				'question' -> 'question-1'}.
	self assert: (theRequests first at: 'agent') equals: 'Designer'.
	aQuestion := theRequests second.
	self assert: (aQuestion at: 'agent') isNil.
	self
		assert: (aQuestion at: 'message')
		equals: 'How should we build the interface?'.
	self
		assert: ((aQuestion at: 'fields') collect: [ :each | each at: 'key' ]) asArray
		equals: #('question_0' 'question_0_custom' 'question_1').
	self
		assert: (((aQuestion at: 'fields') first at: 'options')
				collect: [ :each | each at: 'value' ]) asArray
		equals: #('List' 'Cards').
	self
		assert: (aDriver
				answerPermission: 'sub-permission'
				with: 'allow'
				of: 'run1')
		equals: 'answered'.
	self
		assert: (aDriver
				answerQuestion: 'question-1'
				with: (STON
						toString: {'action' -> 'accept'.
								'answers' -> {'question_0' -> 'Grid'} asDictionary} asDictionary)
				of: 'run1')
		equals: 'not answered: Invalid selection'.
	self
		assert: (aDriver
				answerQuestion: 'question-1'
				with: (STON
						toString: {'action' -> 'accept'.
								'answers' -> {'question_0' -> 'Cards'} asDictionary} asDictionary)
				of: 'run1')
		equals: 'answered'.
	aReply := aSession connection transport sentMessages last.
	self assert: (aReply at: 'id') equals: 'question-1'.
	self
		assert: (aReply at: 'result')
		equals: {'action' -> 'accept'.
				'content' -> {'question_0' -> 'Cards'} asDictionary} asDictionary.
	GtLACPElicitationExamples new
		receive: (GtLACPElicitationExamples new questionParametersFor: aSession)
		id: 'question-2'
		in: aSession.
	self
		assert: (aDriver
				answerQuestion: 'question-2'
				with: (STON toString: {'action' -> 'decline'} asDictionary)
				of: 'run1')
		equals: 'answered'.
	self
		assert: ((aSession connection transport sentMessages last at: 'result') at: 'action')
		equals: 'decline'.
	self assert: (STON fromString: (aDriver pendingRequestsOf: 'run1')) isEmpty.
	self
		assert: ((STON fromString: (aDriver stateOf: 'run1')) at: 'needsPermission') not.
	aDriver stop: 'run1'.
	^ aDriver
]

{ #category : 'examples' }
GtLAcpSessionDriverExamples >> tabInTheWorldIsPartOfTheLaunchState [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.7 the ACP tab is opened in the world, and the launch state reports it, so the workbench image sees whether the worker can answer permission requests'>
	| aDriver aState |
	aDriver := self
			driverWithTransport: [ :aConfiguration :aDirectory | GtLACPExamples new transport ].
	aDriver startFromSton: (self requestFor: 'run1' resume: nil).
	aState := self stateOf: 'run1' in: aDriver.
	self assert: (aState at: 'state') equals: 'ready'.
	self assert: (aState at: 'tab' ifAbsent: [ nil ]) equals: 'requested'.
	aDriver stop: 'run1'.
	^ aDriver
]

{ #category : 'fixtures' }
GtLAcpSessionDriverExamples >> tasksOf: aWorld atLeast: aNumber [
	"openToolsInMarkedWorld runs in its own process: wait until it asked the world for the tabs."

	50
		timesRepeat: [ aWorld taskQueue tasks size >= aNumber
				ifTrue: [ ^ aWorld taskQueue tasks size ].
			(Delay forMilliseconds: 100) wait ].
	^ aWorld taskQueue tasks size
]

{ #category : 'examples' }
GtLAcpSessionDriverExamples >> theLanguageAndTheMemoryShareTheSettingsOfTheClaudeCodeOptions [
	<gtExample>
	<return: #Dictionary>
	<gtLRequirement: 'agent-workbench/request-6.10 agent-workbench/request-9.3 through ACP the language and the memory choice reach Claude Code together, in the one settings of the Claude Code options in the _meta of session/new: the language is added to the memory''s settings, never in their place'>
	| theMessages aDriver aState aNew |
	self
		assert: GtLAcpSessionDriver readsClaudeCodeOptions
		description: 'this image''s gt4llm takes no Claude Agent SDK options (GtLACPClaudeCodeClientConfiguration>>#sdkOptions:): the memory cannot reach Claude Code through ACP here'.
	theMessages := OrderedCollection new.
	aDriver := self
			driverWithTransport: [ :aConfiguration :aDirectory | 
				self
					claudeTransportNamed: GtLAcpSessionDriver strictAdapterName
					recordingIn: theMessages ].
	aDriver
		startFromSton: (self
				requestFor: 'run1'
				resume: nil
				with: (Dictionary new
						at: 'claudeCodeOptions'
							put: {'settings' -> {'autoMemoryEnabled' -> false} asDictionary} asDictionary;
						at: 'language' put: 'German';
						yourself)).
	aState := self stateOf: 'run1' in: aDriver.
	self assert: (aState at: 'state') = 'ready' description: [ aState printString ].
	aNew := theMessages
			detect: [ :each | (each at: 'method' ifAbsent: [ nil ]) = 'session/new' ].
	self
		assert: ((((aNew at: 'params') at: '_meta') at: 'claudeCode') at: 'options')
		equals: {'settings'
					-> {'autoMemoryEnabled' -> false.
							'language' -> 'German'} asDictionary} asDictionary.
	aDriver stop: 'run1'.
	^ aNew
]
