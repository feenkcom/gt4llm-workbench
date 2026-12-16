"
I am the examples of the session image's ACP driver, with the ACP protocol in memory (GtLACPExamples new transport), its own registry and an unshown world: no adapter process starts and nothing is registered in the image's ACP registry.
"
Class {
	#name : 'GtLAcpSessionDriverExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Session-Examples',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Examples'
}

{ #category : 'examples' }
GtLAcpSessionDriverExamples >> acpDriverAppliesTheSettingsOnceTheSessionExists [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.5 the session image applies the Claude settings of the request: the model when the session is created, the language as an appended system prompt, then effort and ultracode once the session exists; an option the adapter does not offer is skipped with a note, never a failure'>
	| aTransport aDriver anOlderDriver aConfiguration aNew aState |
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
	self
		assert: aConfiguration systemPrompt instructions children first instructionString
		equals: 'Always respond in German.'.
	aNew := aTransport sentMessages
			detect: [ :each | (each at: 'method' ifAbsent: [ '' ]) = 'session/new' ].
	self assert: ((aNew at: 'params') at: 'systemPrompt') notNil.
	self
		assert: (self setConfigOptionsSentBy: aTransport)
		equals: {'model' -> 'opus[1m]'.
				'effort' -> 'high'.
				'ultracode' -> 'on'}.
	self assert: (aState includesKey: 'notes') not.
	aDriver stop: 'run1'.
	anOlderDriver := self
			driverWithTransport: [ :aClientConfiguration :aDirectory | aTransport := self settingsTransportOffering: #('effort') ].
	anOlderDriver
		startFromSton: (self
				requestFor: 'run2'
				resume: nil
				with: (Dictionary new
						at: 'effort' put: 'high';
						at: 'ultracode' put: 'on';
						yourself)).
	aState := self stateOf: 'run2' in: anOlderDriver.
	self assert: (aState at: 'state') equals: 'ready'.
	self
		assert: (self setConfigOptionsSentBy: aTransport)
		equals: {'effort' -> 'high'}.
	self
		assert: (aState at: 'notes')
		equals: 'ultracode on skipped: the adapter does not offer it'.
	anOlderDriver stop: 'run2'.
	^ aDriver
]

{ #category : 'examples' }
GtLAcpSessionDriverExamples >> acpDriverCountsTheEndedPromptsWithTheLatestStopReason [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.4 the session image''s state of an ACP run says how many of its prompts ended and the ACP stop reason of the latest, so that the manager sees every end of a turn, also one between its probes; a turn replayed from a loaded conversation and the turn in progress did not end'>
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
	<gtLRequirement: 'agent-workbench/request-6.12 an MCP server of the ACP session names its secrets as ${NAME}: the session image expands them in the URL, the command, the arguments, the headers and env from the environment of the request it is started with; a name the environment does not set stays as written'>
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
	<gtLRequirement: 'agent-workbench/request-6.14 the session image answers the ACP tool call of a run''s session by the tool use id, for the manager''s inspector; none once the call or the session is gone'>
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
	<gtLRequirement: 'agent-workbench/request-9.10 the session image''s ACP driver reads the request''s format: a request a newer manager wrote fails its start at once with the reason, and no adapter starts; a request of its own format starts'>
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
	<gtLRequirement: 'agent-workbench/request-6.7 agent-workbench/request-4.4 the session image reports the live configuration options of a run''s ACP session and applies a change from the manager''s header; a change it cannot apply is an answer, never an error; the session image reports the context the ACP session uses, once the adapter reported it'>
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
		equals: 'the session image has no ACP session for run run9'.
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
	<gtLRequirement: 'agent-workbench/request-1.7 the adapter does not inherit the agent harness variables of the session image: the named ones and the prefixed ones are removed (env -u), the ones the run sets are kept'>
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
		startFromSton: (self requestFor: 'run2' resume: (aFirst at: 'conversationId')).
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
	<gtLRequirement: 'agent-workbench/request-12.1 the session image creates the ACP client the request names: for Codex its client with the mode, the model and then the reasoning effort as an option of the adapter; a request without a client, of an older manager, gets Claude Code as before; a client the image does not have fails the start with the reason'>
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
				includesSubstring: 'this session image has no ACP client GtLACPNoSuchClient').
	^ aDriver
]

{ #category : 'fixtures' }
GtLAcpSessionDriverExamples >> driverWithTransport: aBlock [
	^ GtLAcpSessionDriver new
		registry: GtLACPSessionRegistry new;
		transportFactory: aBlock;
		world: BlSpace new;
		yourself
]

{ #category : 'examples' }
GtLAcpSessionDriverExamples >> failedStartIsAState [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-9 a failed ACP start in the session image is a state with its message, never an error in the channel''s evaluation'>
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
	aDriver world: Object new.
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
	aDriver world: nil.
	self assert: aDriver markedWorld isNil.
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
	<gtLRequirement: 'agent-workbench/request-9.8 when a GT window opens later, the session image asks for the ACP tab of every live session that shows none, in the marked world: the tab is requested before the call answers, so the manager never reads an older tab state; a request in flight is not made twice, another world asks again, and an ended session gets none and keeps no world'>
	| aDriver aWorld anotherWorld |
	aDriver := self
			driverWithTransport: [ :aConfiguration :aDirectory | GtLACPExamples new transport ].
	aDriver world: nil.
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
	aDriver world: aWorld.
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
	aDriver world: anotherWorld.
	self
		assert: (STON fromString: (aDriver openToolsInMarkedWorldWithin: 1))
		equals: #('run1').
	self assert: (self tasksOf: anotherWorld atLeast: 1) equals: 1.
	self assert: (aDriver tabWorlds at: 'run1') == anotherWorld.
	aDriver stop: 'run1'.
	self assert: aDriver tabWorlds isEmpty.
	^ aDriver
]

{ #category : 'examples' }
GtLAcpSessionDriverExamples >> pendingPermissionIsAnsweredThroughTheDriver [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.8 the session image lists the permission requests a run''s ACP session waits for, with their options, and answers one by option id as the ACP tab does; an answer it cannot give is a text, never an error in the channel'>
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
		equals: 'the session image has no ACP session for run run9'.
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
	aDriver world: nil.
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
	<gtLRequirement: 'agent-workbench/request-1.7 the session image starts the ACP session in a protected process; its state carries the adapter''s session id; stop closes it'>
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

{ #category : 'examples' }
GtLAcpSessionDriverExamples >> subAgentRequestsAndQuestionsAreListedAndAnswered [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.8 the session image lists what the agent waits for from the same source as needs permission: the permission requests of its sub-agents too, named by the sub-agent, and its questions (AskUserQuestion forms) with their fields and options; a question is answered by field or skipped, as in the ACP tab, and an answer the form refuses is a text and leaves it pending'>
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
	<gtLRequirement: 'agent-workbench/request-1.7 the ACP tab is opened in the world, and the launch state reports it, so the manager sees whether the worker can answer permission requests'>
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
