"
I test the scripts a user copies to drive the workbench from code, one script per example, from a request to the deletion of its work session.

Each example reads as the script it stands for: {{gtMethod:GtLWorkbenchScriptingExamples>>#workbench}} stands for `GtLWorkbenchActivation workbench` (a workbench in memory with fakes), a wait runs in a process of its own as a script's does ({{gtMethod:GtLWorkbenchScriptingExamples>>#inAProcessOfItsOwn:}}), and the image's own workbench is never enabled ({{gtMethod:GtLWorkbenchScriptingExamples>>#asTheImagesWorkbench:during:}}). The scripts:
- a request is made from a profile or configured part by part, with the agent and where it runs as two choices, the Claude folder and the choices each part offers ({{gtMethod:GtLWorkbenchScriptingExamples>>#requestConfiguredPartByPart}})
- a conversation is continued in a new work session
- every refused edit says why and is kept as a problem of its part, which a corrected edit clears and replacing or removing the part drops ({{gtMethod:GtLWorkbenchScriptingExamples>>#everyRefusedEditSaysWhy}})
- a script validates the request, inspects the Create plan and runs it, and a request with problems is refused with them ({{gtMethod:GtLWorkbenchScriptingExamples>>#validatePreviewAndCreate}})
- a script reacts to the end of an operation with whenEnded: or waits for it, and a wait that times out or can never end says so ({{gtMethod:GtLWorkbenchScriptingExamples>>#waitsRefuseWhatCanNeverCome}})
- a script sends a prompt, waits for the agent and reads the answer ({{gtMethod:GtLWorkbenchScriptingExamples>>#waitForTheAnswerOfAPrompt}})
- a script answers a permission, and a work session without an agent says so
- a script stops and deletes a work session, Delete of a running one is refused, and a deleted one refuses every operation ({{gtMethod:GtLWorkbenchScriptingExamples>>#stopAndDelete}})
- a script takes the image's workbench or one on another root, lists and finds work sessions, and changes a setting or the setup types offered
- the monitor probes a row only once its Create wrote its `session.json`

{{gtExample:GtLWorkbenchScriptingExamples>>#validatePreviewAndCreate|codeExpanded=false|previewExpanded=true|previewShow=#gtStepsFor:|previewHeight=300}}

{{gtExample:GtLWorkbenchScriptingExamples>>#waitForTheAnswerOfAPrompt|codeExpanded=false|previewExpanded=true|previewShow=#gtLastAnswerFor:|previewHeight=150}}
"
Class {
	#name : 'GtLWorkbenchScriptingExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Model',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Model'
}

{ #category : 'examples - request' }
GtLWorkbenchScriptingExamples >> aCorrectedEditClearsItsRefusal [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 a refusal is kept by the part it concerns, not by the argument: the corrected edit of that part clears it (an MCP server, a port, an agent environment variable, a setting left to the agent folder, the effort), a refusal about another part stays, and forgetRefusals clears them all'>
	| aRequest |
	aRequest := self workbench newRequest.
	aRequest
		enableMcpServer: 'mcpp';
		port: 8345 forService: 'mpc';
		inheritAgentEnvironmentVariable: '';
		leaveClaudeSettingToAgentFolder: 'permisionMode';
		claudeEffort: 'ultra';
		port: 99999 forService: 'control'.
	self assert: aRequest validate size equals: 6.
	aRequest
		enableMcpServer: 'mcp';
		port: 8345 forService: 'mcp';
		inheritAgentEnvironmentVariable: 'DOCS_TOKEN';
		leaveClaudeSettingToAgentFolder: 'permissionMode';
		claudeEffort: 'high'.
	self
		assert: (aRequest validate collect: [ :each | each printString ]) asArray
		equals: #('Ports: a port is a whole number from 1 to 65535, not 99999').
	self assert: aRequest validate first edit equals: 'port:forService: control'.
	aRequest forgetRefusals.
	self assert: aRequest validate isEmpty.
	self assert: (aRequest explicitPortForService: 'mcp') equals: 8345.
	^ aRequest
]

{ #category : 'examples - lifecycle' }
GtLWorkbenchScriptingExamples >> aDeletedWorkSessionRefusesEveryOperation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 a script that keeps a work session after its Delete gets "this work session was deleted" from every operation and every wait, never a step that fails on a path'>
	| aWorkSession theReasons aFailure |
	aWorkSession := self runningWorkSession.
	aWorkSession shutdown
		whenEnded: [ :aShutdown | aShutdown isDone ifTrue: [ aWorkSession delete ] ].
	theReasons := ({[ aWorkSession startImage ].
			[ aWorkSession refreshImage ].
			[ aWorkSession sendPrompt: 'Go on.' ].
			[ aWorkSession launchAgent: 'A new task.' ].
			[ aWorkSession delete ].
			[ aWorkSession deleteWithAgentFolder ]}
			collect: [ :anOperation | anOperation value refusalReason ]) asSet.
	aFailure := self
			inAProcessOfItsOwn: [ self failureOf: [ aWorkSession waitUntilState: #running within: 1 minute ] ].
	self assert: aWorkSession workbench workSessions isEmpty.
	self assert: theReasons asArray equals: #('this work session was deleted').
	self assert: aFailure messageText equals: 'this work session was deleted'.
	^ aWorkSession
]

{ #category : 'examples - operations' }
GtLWorkbenchScriptingExamples >> aFailingReactionIsNoted [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 a block given to whenEnded: that fails is handled one way, whether it was given before or after the end: its failure is noted on the operation (reactionFailures, with the error''s description) and in the monitor''s errors, never re-signalled, and the operation''s outcome and summary stay as they were'>
	| aWorkSession aStop |
	aWorkSession := self inTheBackground: self runningWorkSession.
	self
		inAProcessOfItsOwn: [ aStop := aWorkSession stopAgent whenEnded: [ :anOperation | 1 / 0 ] ].
	self waitUntil: [ aStop reactionFailures notEmpty ].
	aStop whenEnded: [ :anOperation | nil foo ].
	self
		assert: aStop reactionFailures asArray
		equals: #('a block given to whenEnded: failed: ZeroDivide' 'a block given to whenEnded: failed: #foo was sent to nil').
	self assert: aStop summary equals: 'Stop agent done'.
	self
		assert: (aWorkSession workbench monitor errors
				anySatisfy: [ :each | 
					each value
						includesSubstring: 'Stop agent: a block given to whenEnded: failed: ZeroDivide' ]).
	^ aStop
]

{ #category : 'examples - operations' }
GtLWorkbenchScriptingExamples >> aReactionSeesWhenTheProbeAfterTheEndFailed [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 when the probe after an end fails, the whenEnded: blocks are still told, and the status they read says it was not refreshed (isStale, staleReason); a wait tests only a refreshed status and names the failure when its time runs out; with the real background scheduler'>
	| aWorkSession aPortProbe aSeen aTimeout |
	aWorkSession := self inTheBackground: self runningWorkSession.
	aPortProbe := aWorkSession environment portProbe.
	[ aWorkSession environment portProbe: Object new.
	self
		inAProcessOfItsOwn: [ aWorkSession stopAgent
				whenEnded: [ :aStop | aSeen := aStop workSession status ] ].
	self waitUntil: [ aSeen notNil ].
	aTimeout := self
			inAProcessOfItsOwn: [ [ aWorkSession waitUntilAgentState: #ended within: 100 milliSeconds ]
					on: GtLWaitTimedOut
					do: [ :aFailure | aFailure ] ] ]
		ensure: [ aWorkSession environment portProbe: aPortProbe ].
	self assert: aSeen isStale.
	self
		assert: (aSeen staleReason beginsWith: 'not refreshed: the last probe failed: ').
	self
		assert: (aTimeout messageText
				includesSubstring: '(not refreshed: the last probe failed: ').
	aWorkSession workbench monitor probe: aWorkSession.
	self assert: aWorkSession status isStale not.
	^ aSeen
]

{ #category : 'examples - operations' }
GtLWorkbenchScriptingExamples >> aWaitAcrossADisableEndsWithTheDisabling [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 agent-workbench/request-10.5 a wait that runs while the user disables the workbench ends at once with GtLWaitFailed, whose reason says that the workbench is disabled and how to enable it again, rather than at its timeout with a stale state'>
	| aWorkSession aWorkbench anEnablement aWaiter aFailure |
	aWorkSession := self runningWorkSession.
	aWorkbench := aWorkSession workbench.
	anEnablement := self enablementOf: aWorkbench.
	aWaiter := aWorkbench environment waiter.
	[ anEnablement enable.
	aWorkbench environment
		waiter: (GtLInterleavingWaiter
				clock: aWorkbench environment clock
				atFirstWait: [ anEnablement disable ]).
	aFailure := self
			inAProcessOfItsOwn: [ self
					failureOf: [ aWorkSession waitUntilAgentState: #waitingForYou within: 3 seconds ] ] ]
		ensure: [ aWorkbench environment waiter: aWaiter.
			aWorkbench monitor stop.
			aWorkbench lease release ].
	self assert: anEnablement isEnabled not.
	self
		assert: aFailure messageText
		equals: 'the work session cannot reach waitingForYou: ' , aWorkbench deactivationReason.
	self
		assert: aWorkbench deactivationReason
		equals: 'the workbench is disabled in this image: GtLWorkbenchActivation enable enables it'.
	^ aFailure
]

{ #category : 'examples - agent' }
GtLWorkbenchScriptingExamples >> aWorkSessionWithoutAnAgentSaysSo [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 no agent is one object, GtLNoAgentLaunchMode, also for the Image only profile; every agent call of a work session without an agent answers that it has no agent, in every state: pendingRequestsThen: sendPrompt: continueConversationWith: answerPermission: stopAgent, Start and continue, and the waits for an agent state; its request offers none of the choices of Claude Code'>
	| aWorkbench aRequest aWorkSession aReason theRunning theStopped |
	aWorkbench := self workbench.
	aRequest := aWorkbench newRequest
			profile: (aWorkbench profileNamed: 'Image only').
	aWorkSession := (aWorkbench create: aRequest) workSession.
	aWorkSession
		pendingRequestsThen: [ :theRequests :aRefusal | aReason := aRefusal ].
	theRunning := ({[ aWorkSession sendPrompt: 'Hello' ].
			[ aWorkSession continueConversationWith: 'Go on.' ].
			[ aWorkSession answerPermission: nil ].
			[ aWorkSession stopAgent ]}
			collect: [ :anOperation | anOperation value refusalReason ]) asSet.
	aWorkSession shutdown.
	theStopped := ({[ aWorkSession sendPrompt: 'Hello' ].
			[ aWorkSession submitOperation: #continueFromStopped ].
			[ aWorkSession stopAgent ]}
			collect: [ :anOperation | anOperation value refusalReason ]) asSet.
	self
		assert: (aWorkbench profileNamed: 'Image only') template launchMode class
		equals: GtLNoAgentLaunchMode.
	self assert: aWorkSession launchMode class equals: GtLNoAgentLaunchMode.
	self assert: aReason equals: 'this work session has no agent'.
	self assert: theRunning asArray equals: #('this work session has no agent').
	self assert: theStopped asArray equals: #('this work session has no agent').
	self
		assert: (#(#claudeSetup #mcpDelivery #permissionMode)
				collect: [ :aRole | aRequest offeredChoicesOf: aRole ])
		equals: #(#() #() #()).
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchScriptingExamples >> acpWorkSessionThatAnswered: aString [
	"Claude through ACP (fakes), waiting for you with aString as its last answer."

	| anAcpExamples aWorkSession |
	anAcpExamples := GtLWorkbenchAcpExamples new.
	aWorkSession := anAcpExamples acpLaunchCapturesTheIdentity.
	GtLWorkbenchExamples new
		writeHookRecord: 'stop'
		of: aWorkSession
		data: {'last_assistant_message' -> aString} asDictionary.
	aWorkSession workbench monitor tick.
	^ aWorkSession
]

{ #category : 'examples - workbench' }
GtLWorkbenchScriptingExamples >> activationSaysWhenAnotherWorkbenchImageHoldsTheRoot [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 GtLWorkbenchActivation workbench and activate: signal GtLWorkbenchNotActivated with the lease''s reason when another live workbench image holds the root, instead of answering a workbench whose every write is refused'>
	| aWorkbench anOther aRefusal aSecond aSecondRefusal |
	aWorkbench := self workbench.
	anOther := GtLWorkbench
			root: aWorkbench layout root
			environment: aWorkbench environment.
	[ self assert: anOther lease acquire.
	self
		asTheImagesWorkbench: aWorkbench
		during: [ aRefusal := [ GtLWorkbenchActivation enable.
				GtLWorkbenchActivation workbench ]
					on: GtLWorkbenchNotActivated
					do: [ :aSignal | aSignal messageText ] ] ]
		ensure: [ anOther lease release ].
	aSecond := self workbenchOnAnotherRoot: 'shared-root'.
	[ GtLWorkbenchActivation activate: aSecond.
	aSecondRefusal := [ GtLWorkbenchActivation
			activate: (GtLWorkbench root: aSecond layout root environment: aSecond environment) ]
			on: GtLWorkbenchNotActivated
			do: [ :aSignal | aSignal messageText ] ]
		ensure: [ GtLWorkbenchActivation deactivate: aSecond ].
	self
		assert: (aRefusal beginsWith: 'not activated: another GT image manages these sessions').
	self assert: (aRefusal includesSubstring: 'one workbench image per root').
	self
		assert: (aSecondRefusal
				beginsWith: 'not activated: another GT image manages these sessions').
	^ aRefusal
]

{ #category : 'fixtures' }
GtLWorkbenchScriptingExamples >> agentOf: aWorkSession answers: aString after: aDuration [
	"The fake agent, in a process of its own: after aDuration its Stop hook reports aString, which the monitor consumes, then it probes. Answers a semaphore signalled when it is done."

	| aDone |
	aDone := Semaphore new.
	[ [ (Delay forMilliseconds: aDuration asMilliSeconds) wait.
	GtLWorkbenchExamples new
		writeHookRecord: 'stop'
		of: aWorkSession
		data: {'last_assistant_message' -> aString} asDictionary.
	aWorkSession workbench monitor
		consumeRegistry;
		probeInBackground: aWorkSession ]
		on: Error
		do: [ :anError | aWorkSession workbench monitor noteError: 'fake agent: ' , anError description ].
	aDone signal ]
		forkAt: Processor userBackgroundPriority
		named: 'GtL fake agent of an example'.
	^ aDone
]

{ #category : 'examples - agent' }
GtLWorkbenchScriptingExamples >> anEarlierRefusalNeverDecidesAWait [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 a wait follows the last operation only while its end is not told yet: a refused or failed operation told before the wait started never makes the target unreachable, for the wait of a script and for the MCP tool waitUntilWorkSession; with the real background scheduler'>
	| aWorkSession anAgent aRefusedDelete aRefusedStart theSeen aSummary |
	aWorkSession := self inTheBackground: self runningWorkSession.
	theSeen := self
			inAProcessOfItsOwn: [ aRefusedDelete := aWorkSession delete.
				anAgent := self
						agentOf: aWorkSession
						answers: 'DONE'
						after: 200 milliSeconds.
				(aWorkSession waitUntilAgentState: #waitingForYou within: 1 minute) label ].
	(anAgent waitTimeoutMilliseconds: 10000)
		ifTrue: [ self error: 'the fake agent did not answer' ].
	aRefusedStart := aWorkSession startImage.
	aSummary := self
			inAProcessOfItsOwn: [ GtLWorkbenchToolsExamples new
					jsonOf: (GtLWorkbenchToolsExamples new
							call: (GtLWaitUntilWorkSessionTool new workbench: aWorkSession workbench)
							with: {'workSessionId' -> aWorkSession id.
									'agentState' -> 'waitingForYou'.
									'timeoutSeconds' -> 60} asDictionary) ].
	self assert: aRefusedDelete isRefused.
	self assert: aRefusedStart isRefused.
	self assert: theSeen equals: 'Running · agent waiting for your prompt'.
	self assert: (aSummary at: 'agentState') equals: 'waitingForYou'.
	self assert: (aSummary at: 'lastAnswer') equals: 'DONE'.
	^ aSummary
]

{ #category : 'examples - agent' }
GtLWorkbenchScriptingExamples >> answerAPermission [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 a script reads what the agent waits for with pendingRequestsThen: (permission requests and questions, through the workbench''s scheduler) and answers one with answerPermission:'>
	| anAcpExamples aWorkSession anAcpImage theRequests aRefusal anOperation |
	anAcpExamples := GtLWorkbenchAcpExamples new.
	aWorkSession := anAcpExamples acpLaunchCapturesTheIdentity.
	anAcpImage := anAcpExamples acpImageOf: aWorkSession workbench.
	anAcpImage ask: (anAcpImage permissionRequestOf: nil).
	aWorkSession workbench monitor probeAll.
	aWorkSession
		pendingRequestsThen: [ :theFound :aReason | 
			theRequests := theFound.
			aRefusal := aReason.
			theFound
				ifNotEmpty: [ anOperation := aWorkSession
							answerPermission: (theFound first answerWith: 'allow') ] ].
	self assert: aRefusal isNil.
	self
		assert: (theRequests first options collect: [ :each | each id ]) asArray
		equals: #('allow' 'deny').
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: anAcpImage permissionAnswers asArray
		equals: {'permission-1' -> 'allow'}.
	^ anOperation
]

{ #category : 'fixtures' }
GtLWorkbenchScriptingExamples >> asTheImagesWorkbench: aWorkbench during: aBlock [
	"aWorkbench stands for the image's own workbench while aBlock runs; what the script enabled is disabled at the end."

	^ GtLWorkbenchActivation
		useEnablement: (self enablementOf: aWorkbench)
		during: [ [ aBlock value ] ensure: [ GtLWorkbenchActivation disable ] ]
]

{ #category : 'examples - workbench' }
GtLWorkbenchScriptingExamples >> changeASettingOfTheWorkbench [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 a script changes a setting of the workbench by its key, with the text the Settings view takes; a value the setting cannot take or an unknown key is refused with the reason, and settings.json is written'>
	| aWorkbench |
	aWorkbench := self workbench.
	self assert: (aWorkbench changeSettingAt: #maxRunningImages to: '4') isNil.
	self assert: aWorkbench settings maxRunningImages equals: 4.
	self assert: aWorkbench settingsFile exists.
	self
		assert: (aWorkbench changeSettingAt: #maxRunningImages to: 'many')
		equals: 'Running images at most: a whole number above 0'.
	self
		assert: (aWorkbench changeSettingAt: #maxImages to: '4')
		equals: 'no setting named #maxImages'.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchScriptingExamples >> chooseTheAgentAndWhereItRuns [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 agent-workbench/request-12.4 a script chooses the agent and where it runs as two choices: Codex in a Terminal from its profile with its own settings, then through ACP, then Claude Code with its defaults, then Codex again with its edits; an edit of the other agent is refused with the reason'>
	| aWorkbench aRequest |
	aWorkbench := self workbench.
	aRequest := aWorkbench newRequest.
	self
		assert: ((aRequest offeredChoicesOf: #agentKind) collect: [ :each | each key ])
		equals: #(#claudeCode #codex #noAgent).
	self
		assert: ((aRequest offeredChoicesOf: #runMode) collect: [ :each | each key ])
		equals: #(#terminal #acp #noAgent).
	aRequest := aWorkbench newRequest
			profile: (aWorkbench profileNamed: 'GT release + Codex in Terminal');
			title: 'Parser fix';
			prompt: 'Make the parser examples green.';
			useCodexSetupChoice: #plain;
			codexModel: 'gpt-5.5';
			codexReasoningEffort: 'high';
			codexApprovalPolicy: 'on-request';
			codexSandbox: 'workspace-write';
			codexWebSearch: true.
	self assert: aRequest validate isEmpty.
	self assert: aRequest spec launchMode class equals: GtLTerminalLaunchMode.
	self assert: aRequest agentKind setup class equals: GtLPlainCodexSetup.
	self
		assert: (aRequest agentKind settings commandLineArgumentsFor: aRequest agentKind setup)
		equals: #('-m' 'gpt-5.5' '-a' 'on-request' '-s' 'workspace-write' '-c' 'model_reasoning_effort="high"' '--search').
	self assert: (aRequest useRunModeChoice: #acp) lastRefusal isNil.
	self assert: aRequest agentKindChoice equals: #codex.
	self assert: aRequest runModeChoice equals: #acp.
	self assert: (aRequest useAgentKindChoice: #claudeCode) lastRefusal isNil.
	self assert: aRequest agentKindChoice equals: #claudeCode.
	self assert: aRequest runModeChoice equals: #acp.
	self assert: aRequest title equals: 'Parser fix'.
	self assert: (aRequest useAgentKindChoice: #codex) lastRefusal isNil.
	self assert: aRequest agentKind settings model equals: 'gpt-5.5'.
	self assert: aRequest agentKind settings reasoningEffort equals: 'high'.
	self
		assert: (aRequest claudeModel: 'opus') lastRefusal text
		equals: 'the agent of this request is not Claude Code: it has no Claude settings'.
	aRequest forgetRefusals.
	self assert: aRequest validate isEmpty.
	self
		assert: aWorkbench newRequest useCodexThroughAcp runModeChoice
		equals: #acp.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchScriptingExamples >> chooseTheClaudeFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.4 a script sets the Claude folder new requests start from (claudeFolder; ~ is the agent home) and puts the previous one back; a request can choose another folder'>
	| aWorkbench aPrevious aRequest |
	aWorkbench := self workbench.
	aPrevious := aWorkbench settings claudeFolder.
	self
		assert: (aWorkbench changeSettingAt: #claudeFolder to: '~/.claude-bedrock') isNil.
	aRequest := aWorkbench newRequest.
	self assert: aRequest claudeFolderText equals: '~/.claude-bedrock'.
	aRequest claudeFolder: '~/.claude-custom'.
	self assert: aRequest claudeFolderText equals: '~/.claude-custom'.
	self
		assert: (aWorkbench changeSettingAt: #claudeFolder to: (aPrevious ifNil: [ '' ])) isNil.
	self assert: aWorkbench newRequest claudeFolderText equals: '~/.claude'.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchScriptingExamples >> chooseTheSetupTypesAWorkbenchOffers [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.5 a script sets the types a workbench offers per agent: for Claude Code the Claude settings types, the Claude settings it writes, Bedrock offered after None, a Bedrock-only workbench whose new request is Bedrock and refuses None with the reason, the Codex sign-in types, and the Codex hook settings, which a new work session records'>
	| aWorkbench |
	aWorkbench := self workbench.
	self
		assert: (aWorkbench changeSettingAt: #claudeSignInTypes to: 'none, bedrock')
		equals: nil.
	self
		assert: ((aWorkbench newRequest offeredChoicesOf: #claudeSetup)
				collect: [ :each | each key ])
		equals: #(#none #bedrock).
	self
		assert: aWorkbench newRequest agentKind setup class
		equals: GtLNoSettingsClaudeSetup.
	self
		assert: (aWorkbench changeSettingAt: #claudeSignInTypes to: 'bedrock')
		equals: nil.
	self
		assert: aWorkbench newRequest agentKind setup class
		equals: GtLBedrockClaudeSetup.
	self
		assert: ((aWorkbench newRequest useClaudeSetupChoice: #none) lastRefusal text
				includesSubstring: '(none) is not offered by this workbench').
	self
		assert: (aWorkbench changeSettingAt: #codexSignInTypes to: 'plain')
		equals: nil.
	self
		assert: ((aWorkbench newRequest useCodexInTerminal offeredChoicesOf: #codexSetup)
				collect: [ :each | each key ])
		equals: #(#plain).
	self
		assert: (aWorkbench changeSettingAt: #codexWritesHooks to: 'true')
		equals: nil.
	self
		assert: aWorkbench newRequest useCodexInTerminal spec agentKind settings writesHooks.
	^ aWorkbench
]

{ #category : 'examples - request' }
GtLWorkbenchScriptingExamples >> continueAConversationInANewWorkSession [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 a script continues a conversation of the Claude folder in a new work session: it lists the conversations the request can continue, chooses one by its id, and Create brings it into the new agent folder'>
	| aContinueExamples aWorkbench aRequest theConversations anOperation |
	aContinueExamples := GtLWorkbenchContinueConversationExamples new.
	aWorkbench := self workbench.
	aContinueExamples addConversationsTo: aWorkbench.
	aRequest := aWorkbench newRequest.
	theConversations := aRequest continuableConversations.
	aRequest continueConversationWithId: aContinueExamples conversationId.
	anOperation := aWorkbench create: aRequest.
	self
		assert: (theConversations conversations collect: [ :each | each title ]) asSet
		equals: #('Debugger stack filter' 'Live folder work') asSet.
	self assert: aRequest title equals: 'Debugger stack filter'.
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: anOperation workSession currentConversation conversationId
		equals: aContinueExamples conversationId.
	^ anOperation workSession
]

{ #category : 'examples - create' }
GtLWorkbenchScriptingExamples >> createIsRefusedWithTheProblems [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 create: of a request with problems answers a refused Create whose reason lists them, and makes no work session'>
	| aWorkbench aRequest anOperation |
	aWorkbench := self workbench.
	aRequest := aWorkbench newRequest useExistingAgentFolder: ''.
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isRefused.
	self assert: anOperation outcome kind equals: #refused.
	self
		assert: anOperation outcome reason
		equals: (aRequest validate collect: [ :each | each text ]) first.
	self assert: aWorkbench workSessions isEmpty.
	^ anOperation
]

{ #category : 'examples - lifecycle' }
GtLWorkbenchScriptingExamples >> deleteIsRefusedWhileTheImageRuns [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 Delete of a running work session is refused with the reason, so a script shuts it down first'>
	| aWorkSession aRefused |
	aWorkSession := self runningWorkSession.
	aRefused := aWorkSession delete.
	self assert: aRefused isRefused.
	self assert: (aRefused refusalReason beginsWith: 'Delete needs Stopped').
	self assert: aWorkSession shutdown isDone.
	self assert: aWorkSession delete isDone.
	^ aRefused
]

{ #category : 'fixtures' }
GtLWorkbenchScriptingExamples >> enablementOf: aWorkbench [
	"Stands for the image's enablement: the examples never enable the image's own workbench."

	^ GtLWorkbenchEnablement
		activation: ((GtLWorkbenchActivation
				workbench: aWorkbench
				imageDirectory: aWorkbench layout root parent / 'workbench-image')
				environmentVariables: Dictionary new;
				yourself)
		sessionManager: SessionManager new
		homes: #()
]

{ #category : 'examples - request' }
GtLWorkbenchScriptingExamples >> everyRefusedEditSaysWhy [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 an edit that cannot apply is refused with the reason, never a DNU, an Error or a silent no-op: an unknown choice of any kind lists the choices; an unknown permission mode, effort or context size; a port outside 1-65535 or of a service that does not exist; an unknown MCP server; an agent environment variable without a name; the instructions part; a Claude setting that cannot be left to the agent folder; and the agent''s parts of a request without an agent. A part added twice is kept once, without a refusal'>
	| aWorkbench aRequest aPart theRefusals |
	aWorkbench := self workbench.
	aRequest := aWorkbench newRequest.
	aPart := GtLExampleClientPart new.
	theRefusals := {[ aRequest useRunModeChoice: #claudeInTheCloud ].
			[ aRequest useImageChoice: #nightly text: '' ].
			[ aRequest useWindowChoice: #fullScreen ].
			[ aRequest useMcpDeliveryChoice: #email ].
			[ aRequest usePermissionModeChoice: #yolo ].
			[ aRequest claudeEffort: 'ultra' ].
			[ aRequest claudeContextSize: #huge ].
			[ aRequest leaveClaudeSettingToAgentFolder: 'model' ].
			[ aRequest port: 99999 forService: 'mcp' ].
			[ aRequest port: 8345 forService: 'nosuch' ].
			[ aRequest enableMcpServer: 'nosuch' ].
			[ aRequest inheritAgentEnvironmentVariable: '' ].
			[ aRequest removeConfigurationPart: aRequest instructionsPart ]}
			collect: [ :anEdit | anEdit value lastRefusal text ].
	aRequest
		addConfigurationPart: aPart;
		addConfigurationPart: aPart.
	self
		assert: theRefusals
		equals: {'no run mode is offered as claudeInTheCloud: choose one of terminal, acp, noAgent'.
				'no image source is offered as nightly: choose one of localBuild, release, copyOfInstallation, existingInstallation, profile'.
				'no window is offered as fullScreen: choose one of gtWindow, windowLater, headless'.
				'no MCP delivery is offered as email: choose one of strictRunFile, runFile, agentFolder'.
				'no permission mode is yolo: choose one of manual, acceptEdits, auto, plan, dontAsk, bypassPermissions'.
				'no effort is ''ultra'': choose one of low, medium, high, xhigh, max'.
				'no context size is huge: choose one of modelDefault, extended, standard'.
				'no Claude setting named ''model'' can be left to the agent folder: permissionMode, language'.
				'a port is a whole number from 1 to 65535, not 99999'.
				'no service is named ''nosuch'': one of mcp, control'.
				'no MCP server is named ''nosuch'': one of mcp'.
				'an agent environment variable needs a name'.
				'the instructions are set with useInstructionsText: or useInstructionsPage:'}.
	self assert: aRequest lastRefusal isNil.
	self
		assert: (aRequest configurationParts select: [ :each | each = aPart ]) size
		equals: 1.
	aRequest useNoAgent.
	self
		assert: (aRequest claudeModel: 'opus') lastRefusal text
		equals: 'the agent of this request is not Claude Code: it has no Claude settings'.
	self
		assert: (aRequest addConfigurationPart: GtLExampleClientPart new) lastRefusal text
		equals: 'a request without an agent has no agent folder to configure'.
	self
		assert: (aRequest inheritAgentEnvironmentVariable: 'DOCS_TOKEN') lastRefusal text
		equals: 'a request without an agent has no agent environment'.
	^ aRequest
]

{ #category : 'fixtures' }
GtLWorkbenchScriptingExamples >> failureOf: aBlock [
	"The GtLWaitFailed aBlock signals, or nil."

	^ [ aBlock value.
	nil ] on: GtLWaitFailed do: [ :aFailure | aFailure ]
]

{ #category : 'fixtures' }
GtLWorkbenchScriptingExamples >> inAProcessOfItsOwn: aBlock [
	"As a script that waits runs: in a process of its own that handles Error, at the priority of a playground, above the workbench's background work. The example waits for it, at most a minute, and answers what aBlock answered."

	| aSemaphore aResult aFailure |
	aSemaphore := Semaphore new.
	[ [ aResult := aBlock value ]
		on: Error
		do: [ :anError | aFailure := anError description ].
	aSemaphore signal ]
		forkAt: Processor userSchedulingPriority
		named: 'GtL script of an example'.
	(aSemaphore waitTimeoutMilliseconds: 60000)
		ifTrue: [ ^ self error: 'the script did not end within a minute' ].
	aFailure ifNotNil: [ ^ self error: 'the script failed: ' , aFailure ].
	^ aResult
]

{ #category : 'fixtures' }
GtLWorkbenchScriptingExamples >> inTheBackground: aWorkSession [
	"As in the workbench image: operations and probes run in processes of their own, and waits poll in real time."

	aWorkSession environment
		scheduler: GtLBackgroundScheduler new;
		waiter: (GtLWaiter new
				pollInterval: 10 milliSeconds;
				yourself).
	^ aWorkSession
]

{ #category : 'examples - workbench' }
GtLWorkbenchScriptingExamples >> listAndFindWorkSessions [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 a script lists the work sessions, finds one by its folder name, its id or its title, and selects them by state and by agent state (isInState: isInAgentState: with the keys the waits take)'>
	| aWorkbench aParser aDocs |
	aWorkbench := self workbench.
	aParser := (aWorkbench create: (aWorkbench newRequest title: 'Parser fix'))
			workSession.
	aDocs := (aWorkbench create: (aWorkbench newRequest title: 'Docs')) workSession.
	aDocs stopAgent.
	self
		assert: (aWorkbench workSessions collect: [ :each | each title ]) asArray
		equals: #('Parser fix' 'Docs').
	self assert: (aWorkbench workSessionNamed: aParser name) == aParser.
	self assert: (aWorkbench workSessionWithId: aDocs id ifNone: [ nil ]) == aDocs.
	self
		assert: (aWorkbench workSessions detect: [ :each | each title = 'Docs' ]) == aDocs.
	self
		assert: (aWorkbench workSessions select: [ :each | each status isInState: #running ])
				asArray
		equals: {aParser.
				aDocs}.
	self
		assert: (aWorkbench workSessions select: [ :each | each status isInAgentState: #ended ])
				asArray
		equals: {aDocs}.
	^ aWorkbench
]

{ #category : 'examples - request' }
GtLWorkbenchScriptingExamples >> offeredChoicesOfEachPart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 a client''s UI lists what each choice edit takes (offeredChoicesOf: #runMode, #imageSource, #window, #claudeSetup, #mcpDelivery, #codePolicy, #permissionMode), as key -> label in the form''s order, instead of hard-coding the keys'>
	| aRequest |
	aRequest := self workbench newRequest.
	self
		assert: ((aRequest offeredChoicesOf: #window) collect: [ :each | each key ]) asArray
		equals: #(#gtWindow #windowLater #headless).
	self
		assert: ((aRequest offeredChoicesOf: #runMode) collect: [ :each | each key ]) asArray
		equals: #(#terminal #acp #noAgent).
	self
		assert: (((aRequest offeredChoicesOf: #claudeSetup) collect: [ :each | each key ])
				includesAll: #(#bedrock #none)).
	self
		assert: ((aRequest offeredChoicesOf: #codePolicy) collect: [ :each | each key ]) asArray
		equals: #(#workbenchImage #newer #own).
	self
		assert: (((aRequest offeredChoicesOf: #permissionMode) collect: [ :each | each key ])
				includes: #plan).
	(aRequest offeredChoicesOf: #claudeSetup)
		do: [ :aChoice | self assert: (aRequest useClaudeSetupChoice: aChoice key) lastRefusal isNil ].
	self
		assert: ([ aRequest offeredChoicesOf: #colour ]
				on: Error
				do: [ :anError | anError messageText ])
		equals: 'no choice role #colour: one of #agentKind, #runMode, #imageSource, #window, #claudeSetup, #mcpDelivery, #codePolicy, #permissionMode, #codexSetup, #codexReasoningEffort, #codexApprovalPolicy, #codexSandbox'.
	^ aRequest
]

{ #category : 'fixtures' }
GtLWorkbenchScriptingExamples >> operationOf: aWorkSession runByTheLeaseHolder: aVmSessionId [
	"A Stop agent that another workbench image started on aWorkSession: its started line, as that image writes it, then that image noted as the lease holder."

	| anOperation anId |
	anOperation := aWorkSession newOperation: #stopAgent with: nil.
	anOperation prepareToSubmit.
	anId := aVmSessionId , '-operation'.
	aWorkSession journal
		append: (OrderedDictionary new
				at: 'operation' put: anId;
				at: 'seq' put: 1;
				at: 'event' put: 'started';
				at: 'time' put: aWorkSession now printString;
				at: 'step' put: nil;
				at: 'data'
					put: (OrderedDictionary new
							at: 'plan' put: anOperation plan asRecord;
							at: 'image' put: (OrderedDictionary new at: 'vmSession' put: aVmSessionId; yourself);
							yourself);
				yourself).
	aWorkSession workbench operationEnvironment noteLease: (GtLLeaseFact holder: aVmSessionId stale: false).
	^ aWorkSession operations detect: [ :each | each id = anId ]
]

{ #category : 'examples - operations' }
GtLWorkbenchScriptingExamples >> reactToTheEndOfAnOperation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 whenEnded: gives a script the operation once it ended and the probe after its end ran, so the work session''s status shows its effect and the block may submit the next operation (here Delete after Shut down, whose gate needs Stopped), with the real background scheduler'>
	| aWorkSession aShutdown aDelete |
	aWorkSession := self inTheBackground: self runningWorkSession.
	self
		inAProcessOfItsOwn: [ aShutdown := aWorkSession shutdown
					whenEnded: [ :anOperation | anOperation isDone ifTrue: [ aDelete := aWorkSession delete ] ] ].
	self waitUntil: [ aDelete notNil and: [ aDelete isEnded ] ].
	self assert: aShutdown isDone description: [ aShutdown summary ].
	self assert: aDelete isDone description: [ aDelete summary ].
	self assert: aWorkSession workbench workSessions isEmpty.
	^ aDelete
]

{ #category : 'examples - request' }
GtLWorkbenchScriptingExamples >> refusedEditsAreKeptAsProblems [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 a refused edit changes nothing and is never lost: the request keeps it as a problem whose source is the label of its part, as the form names it, and whose edit is the edit, so validate and Create report it, until an edit of that part is done or another profile is chosen; lastRefusal answers it at once'>
	| aWorkbench aRequest aRefused aCreate |
	aWorkbench := self workbench.
	aRequest := aWorkbench newRequest.
	aRequest
		title: 'Parser fix';
		useClaudeSetupChoice: #plian;
		claudeModel: 'opus'.
	self assert: aRequest lastRefusal isNil.
	self
		assert: (aRequest validate
				collect: [ :each | 
					{each source.
						each edit.
						each text} ]) asArray
		equals: {{'Claude Code'.
					'useClaudeSetupChoice:'.
					'no Claude settings type is offered as plian: choose one of bedrock, none'}}.
	self
		assert: aRequest validate first printString
		equals: 'Claude Code: no Claude settings type is offered as plian: choose one of bedrock, none'.
	aRefused := aWorkbench create: aRequest.
	self assert: aRefused isRefused.
	self
		assert: (aRefused refusalReason
				beginsWith: 'no Claude settings type is offered as plian').
	self assert: (aRequest useClaudeSetupChoice: #none) lastRefusal isNil.
	self assert: aRequest validate isEmpty.
	aCreate := aWorkbench create: aRequest.
	self assert: aCreate isDone description: [ aCreate summary ].
	self assert: (aRequest useCodePolicyChoice: #workbenchImagee) lastRefusal notNil.
	aRequest profile: aRequest profile.
	self assert: aRequest validate isEmpty.
	^ aCreate
]

{ #category : 'examples - request' }
GtLWorkbenchScriptingExamples >> replacingOrRemovingAPartDropsItsRefusals [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 a choice edit that replaces or removes a part drops the refusals of that part: another Claude setup drops a refused Bedrock model ids text, no agent drops a refused effort, removing a configuration part drops its refusal; so Create is never refused for a part the request no longer has'>
	| aRequest aPart |
	aRequest := self workbench newRequest.
	aRequest
		useClaudeSetupChoice: #bedrock;
		bedrockModelIdsText: 'xyz';
		useClaudeSetupChoice: #none.
	self assert: aRequest validate isEmpty.
	aRequest
		claudeEffort: 'ultra';
		useNoAgent.
	self assert: aRequest validate isEmpty.
	aPart := GtLExampleClientPart new.
	aRequest addConfigurationPart: aPart.
	self assert: aRequest validate size equals: 1.
	aRequest removeConfigurationPart: aPart.
	self assert: aRequest validate isEmpty.
	^ aRequest
]

{ #category : 'examples - request' }
GtLWorkbenchScriptingExamples >> requestConfiguredPartByPart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 every part the New session form configures has an edit of the request, and every edit answers the request, so one cascade configures them: image source, window, agent kind and launch mode, Claude setup and settings, MCP servers and their delivery, agent folder, code policy, instructions, folder name, ports, a client''s configuration part and the agent environment, inherited or given; the spec shows them'>
	| aRequest aSpec aClaudeKind |
	aRequest := self workbench newRequest.
	aRequest
		title: 'Parser fix';
		prompt: 'Make the parser examples green.';
		useReleaseImage: 'v1.1.721';
		useWindowChoice: #windowLater;
		useClaudeInTerminal;
		useClaudeSetupChoice: #none;
		claudeModel: 'opus';
		claudeEffort: 'high';
		usePermissionModeChoice: #acceptEdits;
		claudeLanguage: 'English';
		addMcpServerConfiguration: (GtLHttpMcpServer new
				name: 'docs';
				url: 'https://docs.example.com/mcp';
				yourself);
		useMcpDeliveryChoice: #runFile;
		useAgentFolderInsideTheWorkSession;
		useCodePolicyChoice: #newer;
		useInstructionsText: 'Work only in the parser package.';
		folderName: 'parser-fix';
		port: 8345 forService: 'mcp';
		addConfigurationPart: GtLExampleClientPart new;
		inheritAgentEnvironmentVariable: 'DOCS_TOKEN';
		agentEnvironmentVariable: 'DOCS_URL' value: 'https://docs.example.com'.
	self assert: aRequest validate isEmpty.
	aSpec := aRequest spec.
	aClaudeKind := aSpec agentKind.
	self assert: aSpec imageSource tag equals: 'v1.1.721'.
	self assert: aRequest windowChoice key equals: #windowLater.
	self assert: aRequest runModeChoice equals: #terminal.
	self assert: aClaudeKind setup class equals: GtLNoSettingsClaudeSetup.
	self assert: aClaudeKind settings model equals: 'opus'.
	self
		assert: aClaudeKind settings permissionMode
		equals: GtLClaudePermissionMode acceptEdits.
	self assert: aClaudeKind mcpDelivery class equals: GtLRunMcpDelivery.
	self
		assert: (aRequest mcpServers collect: [ :each | each key ]) asArray
		equals: #('mcp' 'docs').
	self
		assert: aSpec agentFolderPolicy class
		equals: GtLInsideWorkSessionAgentFolderPolicy.
	self assert: aSpec codePolicy class equals: GtLNewerCodePolicy.
	self assert: aRequest instructions equals: 'Work only in the parser package.'.
	self assert: (aSpec serviceNamed: 'mcp') port equals: 8345.
	self
		assert: (aRequest configurationParts
				anySatisfy: [ :each | each class = GtLExampleClientPart ]).
	self assert: (aSpec agentEnvironment variables includesKey: 'DOCS_TOKEN').
	self assert: (aSpec agentEnvironment variables includesKey: 'DOCS_URL').
	^ aRequest
]

{ #category : 'examples - request' }
GtLWorkbenchScriptingExamples >> requestFromAProfile [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 a request starts from a profile: newRequest takes the first one, profile: another, named as the form lists them; the smallest start is Image only, without an agent'>
	| aWorkbench aRequest |
	aWorkbench := self workbench.
	aRequest := aWorkbench newRequest.
	self assert: aRequest profile == aWorkbench defaultProfile.
	aRequest profile: (aWorkbench profileNamed: 'GT release + Claude in Terminal').
	self assert: aRequest runModeChoice equals: #terminal.
	aRequest profile: (aWorkbench profileNamed: 'Image only').
	self assert: aRequest hasAgent not.
	self
		assert: ((aWorkbench profiles collect: [ :each | each name ]) includes: 'Image only').
	self
		assert: ([ aWorkbench profileNamed: 'No such profile' ]
				on: Error
				do: [ :anError | anError messageText ])
		equals: 'no profile named No such profile'.
	^ aRequest
]

{ #category : 'fixtures' }
GtLWorkbenchScriptingExamples >> runningWorkSession [
	"A created work session: its image runs and its agent works (Claude in Terminal, fakes)."

	^ GtLWorkbenchExamples new createdWorkSession
]

{ #category : 'examples - agent' }
GtLWorkbenchScriptingExamples >> sendAPromptAndContinue [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 sendPrompt: is what sending a prompt to a work session means: it continues the current conversation when the state allows it, starting a stopped image first (Start and continue), and is refused with the reason while a Claude in Terminal run is alive'>
	| aWorkSession aRefused aResume aContinue |
	aWorkSession := self runningWorkSession.
	aRefused := aWorkSession sendPrompt: 'Also run the parser examples.'.
	aWorkSession stopAgent.
	aResume := aWorkSession sendPrompt: 'Also run the parser examples.'.
	aWorkSession shutdown.
	aContinue := aWorkSession sendPrompt: 'And commit.'.
	self assert: aRefused refusalReason equals: 'an agent run is alive'.
	self assert: aResume kindKey equals: #resumeAgent.
	self assert: aResume isDone description: [ aResume summary ].
	self assert: aContinue kindKey equals: #continueFromStopped.
	self assert: aContinue isDone description: [ aContinue summary ].
	self assert: (aWorkSession status isInState: #running).
	self assert: aWorkSession currentConversation runs size equals: 3.
	self assert: aWorkSession currentRun prompt equals: 'And commit.'.
	^ aWorkSession
]

{ #category : 'examples - lifecycle' }
GtLWorkbenchScriptingExamples >> stopAndDelete [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 a script stops the agent and then the image, or shuts both down, then deletes the work session, each step in a whenEnded: block of the one before; Delete keeps the agent folder and Delete with agent folder removes it'>
	| aWorkbench aKept aRemoved aKeptFolder aRemovedFolder |
	aWorkbench := self workbench.
	aKept := (aWorkbench create: (aWorkbench newRequest title: 'Kept folder'))
			workSession.
	aRemoved := (aWorkbench create: (aWorkbench newRequest title: 'Removed folder'))
			workSession.
	aKeptFolder := aKept agentFolder directory.
	aRemovedFolder := aRemoved agentFolder directory.
	aKept stopAgent
		whenEnded: [ :aStopAgent | 
			aStopAgent isDone
				ifTrue: [ aKept stopImage
						whenEnded: [ :aStopImage | aStopImage isDone ifTrue: [ aKept delete ] ] ] ].
	aRemoved shutdown
		whenEnded: [ :aShutdown | aShutdown isDone ifTrue: [ aRemoved deleteWithAgentFolder ] ].
	self assert: aWorkbench workSessions isEmpty.
	self assert: aKeptFolder exists.
	self assert: aRemovedFolder exists not.
	^ aWorkbench
]

{ #category : 'examples - workbench' }
GtLWorkbenchScriptingExamples >> theImagesWorkbenchIsDisabledNotDeactivated [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 deactivate: ends only what activate: started on another root; the image''s own workbench is disabled instead, and deactivate: says so'>
	| aWorkbench aRefusal |
	aWorkbench := self workbench.
	self
		asTheImagesWorkbench: aWorkbench
		during: [ GtLWorkbenchActivation enable.
			aRefusal := [ GtLWorkbenchActivation deactivate: aWorkbench ]
					on: Error
					do: [ :anError | anError messageText ].
			self assert: aWorkbench isActive ].
	self
		assert: aRefusal
		equals: 'the image''s own workbench is not deactivated by a script: GtLWorkbenchActivation disable disables it'.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchScriptingExamples >> theMonitorProbesARowOnlyOnceItsCreateWroteIt [
	"A Create adds its row before it is submitted. A probe of that row there would change every fact of its target while the Create is judged, and the Create would be refused as stale: the monitor probes a row only once its session.json is written."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 a Create is never refused as stale because the monitor probed its new row while it was admitted: a row is probed once its Create wrote its session.json'>
	| aWorkbench aSubscriber theGenerations aCreate aWorkSession |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aSubscriber := Object new.
	theGenerations := OrderedCollection new.
	aWorkbench announcer
		when: GtLWorkbenchWorkSessionsChanged
		do: [ :anEvent | 
			theGenerations isEmpty
				ifTrue: [ aWorkSession := aWorkbench workSessions last.
					aWorkbench monitor probeAll.
					theGenerations add: aWorkSession operationTarget factsGeneration ] ]
		for: aSubscriber.
	[ aCreate := aWorkbench
			create: (GtLWorkbenchExamples new requestIn: aWorkbench) ]
		ensure: [ aWorkbench announcer unsubscribe: aSubscriber ].
	self assert: aCreate isDone description: [ aCreate summary ].
	self assert: theGenerations asArray equals: #(0).
	self assert: aWorkSession == aCreate workSession.
	aWorkbench monitor probeAll.
	self assert: aWorkSession operationTarget factsGeneration > 0.
	^ aCreate
]

{ #category : 'examples' }
GtLWorkbenchScriptingExamples >> theMonitorProbesARowWhoseSessionJsonWentAway [
	"A row whose session.json was removed from outside (its folder deleted by hand, its volume gone) is no longer being created: the monitor probes it, and the crash of its image is seen."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 the monitor probes every row but one whose Create has not written its session.json yet: a row whose session.json went away shows the crash of its image'>
	| aWorkSession |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	(aWorkSession fileNamed: GtLWorkSessionDescriptor fileName) ensureDelete.
	aWorkSession environment host processes crash: aWorkSession imageIdentity.
	aWorkSession workbench monitor probeAll.
	self
		assert: (aWorkSession status printString beginsWith: 'Image down')
		description: [ aWorkSession status printString ].
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchScriptingExamples >> transcriptOf: aWorkSession prompt: aPrompt answer: anAnswer at: aDateAndTime [
	"The user line and the assistant line Claude Code appends to the transcript of the current conversation for one turn; the monitor reads them at its next tick."

	| theExamples |
	theExamples := GtLWorkSessionViewsExamples new.
	aWorkSession currentConversation transcriptFile
		ensureCreateFile;
		writeStreamDo: [ :aStream | 
			aStream setToEnd.
			{theExamples records user: aPrompt at: aDateAndTime}
				, (theExamples records
						assistant: 'm-' , aDateAndTime asUnixTime printString
						content: {theExamples records text: anAnswer}
						context: 1000
						output: 10
						at: aDateAndTime + 2 seconds)
				do: [ :each | 
					aStream
						nextPutAll: each;
						lf ] ]
]

{ #category : 'examples - create' }
GtLWorkbenchScriptingExamples >> validatePreviewAndCreate [
	<gtExample>
	<return: #GtLWorkSessionOperation>
	<gtLRequirement: 'agent-workbench/request-10.7 a script validates a request, inspects the exact Create as a plan (problems, steps, spec) and runs that plan; the answer is the Create operation, whose outcome says how it ended'>
	| aRequest theProblems aPlan anOperation |
	aRequest := self workbench newRequest
			title: 'Parser fix';
			prompt: 'Reply with the word READY and nothing else.'.
	theProblems := aRequest validate.
	aPlan := aRequest createPlan.
	anOperation := aPlan run.
	self assert: theProblems isEmpty.
	self assert: aPlan problems isEmpty.
	self
		assert: (aPlan operation steps collect: [ :each | each label ]) asArray
		equals: (aRequest preview steps collect: [ :each | each label ]) asArray.
	self assert: anOperation outcome isDone description: [ anOperation summary ].
	self assert: (anOperation workSession status isInState: #running).
	^ anOperation
]

{ #category : 'examples - operations' }
GtLWorkbenchScriptingExamples >> waitForAnOperation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 a script that waits does so in a process of its own: waitWithin: answers the outcome once the operation ended and the probe after its end ran, with the real background scheduler, so the next operation''s gate reads the new state'>
	| aWorkSession theOutcomes |
	aWorkSession := self inTheBackground: self runningWorkSession.
	theOutcomes := self
			inAProcessOfItsOwn: [ | aShutdown |
				aShutdown := aWorkSession shutdown waitWithin: 1 minute.
				{aShutdown.
					aWorkSession delete waitWithin: 1 minute} ].
	self assert: theOutcomes first isDone.
	self
		assert: theOutcomes second isDone
		description: [ theOutcomes second reason ].
	self assert: aWorkSession workbench workSessions isEmpty.
	^ theOutcomes
]

{ #category : 'examples - agent' }
GtLWorkbenchScriptingExamples >> waitForTheAgent [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 a script waits until the agent waits for the user (waitUntilAgentState:within:), which answers the status then, and reads its last answer; a target that can no longer come signals GtLWaitFailed at once with the reason'>
	| aWorkSession aStatus aFailure |
	aWorkSession := self runningWorkSession.
	GtLWorkbenchExamples new
		writeHookRecord: 'stop'
		of: aWorkSession
		data: {'last_assistant_message' -> 'READY'} asDictionary.
	aWorkSession workbench monitor consumeRegistry.
	aStatus := self
			inAProcessOfItsOwn: [ aWorkSession waitUntilAgentState: #waitingForYou within: 1 minute ].
	aWorkSession shutdown.
	aFailure := self
			inAProcessOfItsOwn: [ self failureOf: [ aWorkSession waitUntilState: #running within: 1 minute ] ].
	self assert: (aStatus isInAgentState: #waitingForYou).
	self assert: aWorkSession lastAnswer text equals: 'READY'.
	self
		assert: aFailure messageText
		equals: 'the work session cannot reach running: the work session is Stopped · '
				, aWorkSession status reason , '; last outcome: Shut down done'.
	self assert: aFailure lastSeen state key equals: #stopped.
	^ aWorkSession
]

{ #category : 'examples - agent' }
GtLWorkbenchScriptingExamples >> waitForTheAnswerOfAPrompt [
	<gtExample>
	<return: #GtLWorkSession>
	<gtLRequirement: 'agent-workbench/request-10.7 after sendPrompt: waitUntilAgentState: first waits for the operation it follows to end and be probed, and the last answer it reads then is the new answer, the Stop hook''s while the transcript lags it, the transcript''s turn once the transcript holds it; with the real background scheduler'>
	| aWorkSession anAgent theSeen |
	aWorkSession := self
			inTheBackground: (self acpWorkSessionThatAnswered: 'OLD ANSWER').
	self
		transcriptOf: aWorkSession
		prompt: 'Run the parser examples.'
		answer: 'OLD ANSWER'
		at: aWorkSession currentRun startedAt + 1 second.
	aWorkSession workbench monitor readTranscripts.
	aWorkSession environment clock advance: 1 minute.
	theSeen := self
			inAProcessOfItsOwn: [ | aSend aStatus |
				aSend := aWorkSession sendPrompt: 'Also run the parser examples.'.
				anAgent := self
						agentOf: aWorkSession
						answers: 'NEW ANSWER'
						after: 200 milliSeconds.
				aStatus := aWorkSession waitUntilAgentState: #waitingForYou within: 1 minute.
				{aSend isDone.
					aStatus isInAgentState: #waitingForYou.
					aWorkSession lastAnswer text.
					aWorkSession lastAnswer turn} ].
	(anAgent waitTimeoutMilliseconds: 10000)
		ifTrue: [ self error: 'the fake agent did not answer' ].
	self
		assert: theSeen
		equals: {true.
				true.
				'NEW ANSWER'.
				nil}.
	self
		transcriptOf: aWorkSession
		prompt: 'Also run the parser examples.'
		answer: 'NEW **ANSWER**'
		at: aWorkSession now.
	aWorkSession workbench monitor readTranscripts.
	self assert: aWorkSession lastAnswer text equals: 'NEW **ANSWER**'.
	self assert: aWorkSession lastAnswer turnNumber equals: 2.
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchScriptingExamples >> waitUntil: aBlock [
	"The example's own wait, at most ten seconds, for what runs in the background."

	| aDeadline |
	aDeadline := DateAndTime now + 10 seconds.
	[ aBlock value or: [ DateAndTime now > aDeadline ] ]
		whileFalse: [ (Delay forMilliseconds: 10) wait ].
	^ aBlock value
]

{ #category : 'examples' }
GtLWorkbenchScriptingExamples >> waitsRefuseWhatCanNeverCome [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 a wait for what can never come is refused at once with the reason (GtLWaitFailed): an operation never submitted or run by another workbench image, an unknown state or agent state key, an agent state of a work session without an agent, and any wait in the UI process, whose reason names whenEnded:'>
	| aWorkbench aWorkSession anImageOnly anElsewhere theReasons anUIRefusal |
	aWorkbench := self workbench.
	aWorkSession := self runningWorkSession.
	anImageOnly := (aWorkbench
			create: (aWorkbench newRequest profile: (aWorkbench profileNamed: 'Image only')))
			workSession.
	anElsewhere := self operationOf: aWorkSession runByTheLeaseHolder: 'vm-elsewhere'.
	theReasons := self
			inAProcessOfItsOwn: [ {[ aWorkbench newRequest createPlan operation waitWithin: 1 second ].
					[ anElsewhere waitWithin: 1 second ].
					[ aWorkSession waitUntilState: #runing within: 1 minute ].
					[ aWorkSession waitUntilAgentState: #waitingForUser within: 1 minute ].
					[ anImageOnly waitUntilAgentState: #waitingForYou within: 1 minute ]}
					collect: [ :aWait | (self failureOf: aWait) messageText ] ].
	anUIRefusal := self
			inAProcessOfItsOwn: [ BlHostPulseLoopMarker value: true.
				(self failureOf: [ aWorkSession waitUntilState: #running within: 1 minute ])
					messageText ].
	self
		assert: theReasons
		equals: {'Create was never submitted: run its plan, or submit it, first'.
				anElsewhere label , ' runs in the workbench image that holds the lease: it never ends in this image'.
				'no work session state is #runing: one of '
					, (', ' join: GtLWorkSessionState keys).
				'no agent state is #waitingForUser: one of none, working, waitingForYou, needsPermission, unknown, ended, launchFailed'.
				'this work session has no agent: it has no agent state to wait for'}.
	self
		assert: anUIRefusal
		equals: 'a wait blocks the UI process, which a step may need: react with whenEnded: instead, or wait in a process of your own that handles Error'.
	^ theReasons
]

{ #category : 'examples - operations' }
GtLWorkbenchScriptingExamples >> waitsSignalWhenTheTimeRunsOut [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 a wait whose time runs out signals GtLWaitTimedOut (a GtLWaitFailed) with the reason and what it saw last, never an answer that reads like an outcome'>
	| aWorkSession aStop aTimeout |
	aWorkSession := self runningWorkSession.
	aWorkSession environment scheduler: GtLSteppedScheduler new.
	aStop := aWorkSession stopAgent.
	aTimeout := self
			inAProcessOfItsOwn: [ [ aStop waitWithin: 50 milliSeconds ]
					on: GtLWaitTimedOut
					do: [ :aFailure | aFailure ] ].
	self
		assert: aTimeout messageText
		equals: 'Stop agent did not end within 50 ms; it is Stop agent pending'.
	self assert: aTimeout lastSeen == aStop.
	^ aTimeout
]

{ #category : 'examples - operations' }
GtLWorkbenchScriptingExamples >> whenEndedRunsForEveryEnd [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 whenEnded: runs once however the operation ends: at once, in the caller, when it was refused at admission or had ended already'>
	| aWorkSession aRefused theEnded aDone |
	aWorkSession := self runningWorkSession.
	theEnded := OrderedCollection new.
	aRefused := aWorkSession startImage
			whenEnded: [ :anOperation | theEnded add: anOperation outcome kind ].
	aDone := aWorkSession stopAgent.
	aDone whenEnded: [ :anOperation | theEnded add: anOperation outcome kind ].
	self assert: aRefused isRefused.
	self assert: theEnded asArray equals: #(#refused #done).
	^ aDone
]

{ #category : 'fixtures' }
GtLWorkbenchScriptingExamples >> workbench [
	"Stands for GtLWorkbenchActivation workbench in the scripts: a workbench in memory, with the fakes of its environment."

	^ GtLWorkbenchExamples new memoryWorkbench
]

{ #category : 'examples - workbench' }
GtLWorkbenchScriptingExamples >> workbenchOfThisImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 a script gets the image''s workbench from one gated entry point, GtLWorkbenchActivation workbench: while the workbench is not enabled it signals GtLWorkbenchNotActivated with the reason, which says how to enable it; once enabled it answers the activated workbench (lease, scan, monitor)'>
	| aWorkbench aRefusal anActivated |
	aWorkbench := self workbench.
	self
		asTheImagesWorkbench: aWorkbench
		during: [ aRefusal := [ GtLWorkbenchActivation workbench ]
					on: GtLWorkbenchNotActivated
					do: [ :aSignal | aSignal messageText ].
			GtLWorkbenchActivation enable.
			anActivated := GtLWorkbenchActivation workbench.
			self assert: anActivated lease state equals: #held ].
	self
		assert: aRefusal
		equals: 'the workbench is disabled in this image: GtLWorkbenchActivation enable enables it'.
	self assert: anActivated == aWorkbench.
	self assert: aWorkbench isActive not.
	^ anActivated
]

{ #category : 'examples - workbench' }
GtLWorkbenchScriptingExamples >> workbenchOnAnotherRoot [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 a script makes a workbench on another root with GtLWorkbench root:environment: activates it with GtLWorkbenchActivation activate: which gives it the lease, a scan and the monitor that probes its work sessions, and ends with deactivate: which releases them and leaves its work sessions running'>
	| aWorkbench aCreate aWorkSession theLeft |
	aWorkbench := self workbenchOnAnotherRoot: 'other-workbench'.
	[ GtLWorkbenchActivation activate: aWorkbench.
	aCreate := aWorkbench
			create: (aWorkbench newRequest
					profile: (aWorkbench profileNamed: 'Fake installation + Claude in Terminal');
					useClaudeSetupChoice: #none;
					yourself).
	self assert: aCreate isDone description: [ aCreate summary ].
	aWorkSession := aCreate workSession.
	self assert: aWorkbench monitor isRunning.
	self assert: aWorkbench lease state equals: #held.
	self assert: (aWorkSession fileNamed: 'session.json') exists ]
		ensure: [ theLeft := GtLWorkbenchActivation deactivate: aWorkbench ].
	self assert: aWorkbench monitor isRunning not.
	self assert: aWorkbench layout leaseFile exists not.
	self assert: theLeft isEmpty.
	self
		assert: (aWorkbench environment host processes processesOfKind: #image) size
		equals: 1.
	self assert: aWorkbench readOnlyReason notNil.
	^ aWorkbench
]

{ #category : 'fixtures' }
GtLWorkbenchScriptingExamples >> workbenchOnAnotherRoot: aName [
	| aRoot aWorkbench |
	aRoot := FileSystem memory / aName.
	aWorkbench := GtLWorkbench
			root: aRoot
			environment: (GtLWorkbenchExamples new
					fakeEnvironmentWithHome: (aRoot fileSystem / 'home') ensureCreateDirectory).
	aWorkbench addProfile: GtLWorkbenchExamples new fakeProfile.
	^ aWorkbench
]
