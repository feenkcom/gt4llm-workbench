"
I test that the agent kind and the run mode are two separate choices of a work session request.

They cover:
- the request edits ({{gtMethod:GtLWorkSessionRequest>>#useAgentKind:}}, useRunMode: and their choice variants): another agent keeps the run mode and what no agent owns, and switching back keeps each agent's edits
- the defaults and refusals: No agent and then an agent gives that agent's defaults, and a run mode the agent cannot run in is refused with its reason
- the built-in profiles store no setup type, so the request takes the agent's default, and an older Claude Code record reads unchanged
- the configuration parts write where the agent kind reads them ({{gtMethod:GtLAgentKind>>#rulesFolder}} and its siblings)
- the agent's operations are plans of typed actions: Launch agent and Continue in every run mode, Stop agent, and Answer the agent to the run that asked

They run on the memory workbench of {{gtClass:GtLWorkbenchExamples}} with its fake processes.

{{gtExample:GtLWorkSessionAgentKindExamples>>#agentKindAndRunModeAreTwoChoices|codeExpanded=false|previewExpanded=true|previewHeight=250}}

{{gtExample:GtLWorkSessionAgentKindExamples>>#agentLaunchesArePlansOfTypedActionsThatHoldTheirPrompt|codeExpanded=false|previewExpanded=true|previewShow=#gtPlanFor:|previewHeight=250}}
"
Class {
	#name : 'GtLWorkSessionAgentKindExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Agent',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Agent'
}

{ #category : 'examples' }
GtLWorkSessionAgentKindExamples >> agentKindAndRunModeAreTwoChoices [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.4 the agent and its run mode are two choices of the request: changing the run mode keeps the agent and its settings, choosing the agent it has changes nothing'>
	| aRequest aKind |
	aRequest := GtLWorkbenchExamples new request.
	self
		assert: (aRequest offeredChoicesOf: #agentKind) asArray
		equals: {#claudeCode -> 'Claude Code'.
				#codex -> 'Codex'.
				#noAgent -> 'No agent'}.
	self
		assert: (aRequest offeredChoicesOf: #runMode) asArray
		equals: {#terminal -> 'Terminal'.
				#acp -> 'ACP'.
				#noAgent -> 'No agent'}.
	aRequest claudeModel: 'opus'.
	aKind := aRequest agentKind.
	aRequest useRunModeChoice: #acp.
	self assert: aRequest runModeChoice equals: #acp.
	self assert: aRequest agentKind == aKind.
	self assert: aRequest agentKind settings model equals: 'opus'.
	aRequest useAgentKindChoice: #claudeCode.
	self assert: aRequest agentKind == aKind.
	self assert: aRequest runModeChoice equals: #acp.
	aRequest useRunMode: GtLTerminalRunMode new.
	self assert: aRequest runModeChoice equals: #terminal.
	self assert: aRequest agentKind == aKind.
	self assert: aRequest lastRefusal isNil.
	^ aRequest
]

{ #category : 'examples - typed plans' }
GtLWorkSessionAgentKindExamples >> agentLaunchesArePlansOfTypedActionsThatHoldTheirPrompt [
	<gtExample>
	<return: #GtLWorkSessionOperation>
	<gtLRequirement: 'agent-workbench/rule-6 agent-workbench/request-1.7 Launch agent and Continue are plans of typed actions in every run mode: Prepare launch holds the prompt (a terminal and a new ACP run), the start is the commit point, through ACP the image check is a guard, and a prompt into a live ACP session that waits is one action that holds it'>
	| aWorkSession anOperation aPrepare |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession stopAgent isDone.
	anOperation := aWorkSession
			launch: (GtLAgentLaunch newConversationWith: 'Next task').
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: (self typesAndRolesOf: anOperation)
		equals: {'agent.prepareLaunch' -> #change.
				'agent.trustFolder' -> #change.
				'agent.startProcess' -> #commitPoint.
				'agent.waitForProcess' -> #change}.
	aPrepare := anOperation plan steps first action.
	self assert: (aPrepare at: 'prompt') equals: 'Next task'.
	aWorkSession := GtLWorkbenchAcpExamples new acpWorkSessionStartedWithoutAPrompt.
	self assert: aWorkSession stopAgent isDone.
	anOperation := aWorkSession
			launch: (GtLAgentLaunch newConversationWith: 'Explain BlElement').
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: (self typesAndRolesOf: anOperation)
		equals: {'agent.prepareLaunch' -> #change.
				'agent.acp.provisionAdapter' -> #change.
				'agent.acp.checkImage' -> #guard.
				'agent.acp.startSession' -> #commitPoint.
				'agent.acp.waitForSession' -> #change}.
	self
		assert: (anOperation plan steps first action at: 'prompt')
		equals: 'Explain BlElement'.
	aWorkSession := GtLWorkbenchAcpExamples new acpWorkSessionStartedWithoutAPrompt.
	anOperation := aWorkSession
			launch: (GtLAgentLaunch continueConversationWith: 'Explain BlElement').
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: (anOperation plan steps collect: [ :each | each action jsonType ]) asArray
		equals: #('agent.acp.sendPrompt').
	self
		assert: (anOperation plan steps first action at: 'prompt')
		equals: 'Explain BlElement'.
	self
		assert: (anOperation plan steps first action at: 'launchId')
		equals: aWorkSession agent currentRun launchId.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkSessionAgentKindExamples >> anotherAgentKeepsTheRunModeAndThePartsNoAgentOwns [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.4 another agent kind keeps the run mode, the instructions, the MCP servers, the environment and the folder policy; a run mode the agent cannot run in is refused with the reason'>
	| aRequest theParts theServers anEnvironment aPolicy |
	aRequest := GtLWorkbenchExamples new request.
	aRequest
		useInstructionsText: 'Answer briefly.';
		agentEnvironmentVariable: 'GTL_EXAMPLE' value: 'yes'.
	theParts := aRequest draftSpec configurationParts copy.
	theServers := aRequest draftSpec mcpServers copy.
	anEnvironment := aRequest draftSpec agentEnvironment asSpecDictionary.
	aPolicy := aRequest draftSpec agentFolderPolicy.
	aRequest useAgentKind: GtLScriptAgentKind new.
	self assert: aRequest lastRefusal isNil.
	self assert: aRequest agentKind label equals: 'Script agent (example)'.
	self assert: aRequest runModeChoice equals: #terminal.
	self
		assert: aRequest draftSpec configurationParts asArray
		equals: theParts asArray.
	self assert: aRequest draftSpec mcpServers asArray equals: theServers asArray.
	self
		assert: aRequest draftSpec agentEnvironment asSpecDictionary
		equals: anEnvironment.
	self assert: aRequest draftSpec agentFolderPolicy == aPolicy.
	self assert: aRequest claudeAgentKind isNil.
	self assert: (aRequest offeredChoicesOf: #claudeSetup) isEmpty.
	aRequest useRunMode: GtLAcpRunMode new.
	self
		assert: aRequest lastRefusal text
		equals: 'Script agent (example) cannot run through ACP: it has no ACP adapter'.
	self assert: aRequest runModeChoice equals: #terminal.
	^ aRequest
]

{ #category : 'examples - typed plans' }
GtLWorkSessionAgentKindExamples >> answerAgentIsATypedActionOfTheRunThatAsked [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 agent-workbench/request-9.8 Answer the agent is one typed action that names the run that asked and the answer, so its plan and trace say which request of which run it answered'>
	| anAcp aWorkSession anAcpImage aPage anOperation anAction |
	anAcp := GtLWorkbenchAcpExamples new.
	aWorkSession := anAcp acpLaunchCapturesTheIdentity.
	anAcpImage := anAcp acpImageOf: aWorkSession workbench.
	anAcpImage
		ask: (anAcpImage permissionRequestOf: nil)
		in: aWorkSession agent currentRun launchId.
	aWorkSession workbench monitor probeAll.
	aPage := GtLPendingAgentRequests workSession: aWorkSession.
	aPage refresh.
	anOperation := aPage answer: aPage requests first with: 'allow'.
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: (anOperation plan steps collect: [ :each | each action jsonType ]) asArray
		equals: #('agent.answer').
	anAction := anOperation plan steps first action.
	self
		assert: (anAction at: 'launchId')
		equals: aWorkSession agent currentRun launchId.
	self assert: (anAction at: 'answer') notNil.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkSessionAgentKindExamples >> builtInProfilesLeaveTheSetupTypeToTheRequest [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 the built-in agent profiles are made by addAgent:runMode:to: for any agent and run mode, local build and release have Claude Code in a Terminal and through ACP, and a built-in template stores no setup type: the request takes the agent''s default'>
	| aWorkbench aProfile aRequest |
	aProfile := GtLWorkbenchProfile localBuildWithClaudeThroughAcp.
	self
		assert: aProfile template imageSource class
		equals: GtLLocalBuildImageSource.
	self assert: aProfile template runMode class equals: GtLAcpRunMode.
	self
		assert: (aProfile template agentKind asSpecDictionary includesKey: 'setup') not.
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	self
		assert: ((aWorkbench profiles collect: [ :each | each name ])
				includesAll: #('GT local build + Claude in Terminal' 'GT local build + Claude through ACP' 'GT release + Claude in Terminal' 'GT release + Claude through ACP')).
	aRequest := aWorkbench newRequest
			profile: (aWorkbench profileNamed: aProfile name);
			yourself.
	self assert: aRequest agentKind setup class equals: GtLBedrockClaudeSetup.
	self assert: aRequest agentKind setup awsRegion equals: 'eu-central-1'.
	self assert: (aRequest spec agentKind asSpecDictionary includesKey: 'setup').
	self
		assert: ((aWorkbench profileNamed: aProfile name) template agentKind asSpecDictionary
				includesKey: 'setup') not.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkSessionAgentKindExamples >> claudeEditsGiveTheSpecOfTheClaudeProfiles [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.4 useClaudeInTerminal and useClaudeThroughAcp give Claude Code in that run mode, as the Claude profiles make it; another agent becomes Claude Code with its defaults'>
	| aWorkbench aRequest anAcpRequest |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	anAcpRequest := aWorkbench newRequest
			profile: (aWorkbench profileNamed: 'GT release + Claude through ACP');
			yourself.
	aRequest := aWorkbench newRequest
			profile: (aWorkbench profileNamed: 'Image only');
			yourself.
	aRequest useClaudeThroughAcp.
	self
		assert: aRequest spec agentKind asSpecDictionary
		equals: anAcpRequest spec agentKind asSpecDictionary.
	self assert: aRequest draftSpec runMode class equals: GtLAcpRunMode.
	self assert: aRequest draftSpec terminalApplication isNil.
	aRequest
		useAgentKind: GtLScriptAgentKind new;
		useClaudeInTerminal.
	self assert: aRequest agentKindChoice equals: #claudeCode.
	self assert: aRequest runModeChoice equals: #terminal.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkSessionAgentKindExamples >> noAgentThenAnAgentGivesThatAgentsDefaults [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.4 choosing No agent and then an agent again gives that agent''s defaults from the workbench; a run mode chosen without an agent takes the first agent kind offered'>
	| aRequest |
	aRequest := GtLWorkbenchExamples new request.
	aRequest
		claudeModel: 'opus';
		useAgentKindChoice: #noAgent.
	self assert: aRequest agentKindChoice equals: #noAgent.
	self assert: aRequest runModeChoice equals: #noAgent.
	aRequest useAgentKindChoice: #claudeCode.
	self assert: aRequest agentKindChoice equals: #claudeCode.
	self assert: aRequest runModeChoice equals: #terminal.
	self assert: aRequest agentKind settings model isNil.
	self assert: aRequest agentKind setup class equals: GtLBedrockClaudeSetup.
	self
		assert: (aRequest draftSpec configurationParts collect: [ :each | each isInstructions ])
				asArray
		equals: #(true).
	aRequest
		useNoAgent;
		useClaudeThroughAcp.
	self assert: aRequest agentKindChoice equals: #claudeCode.
	self assert: aRequest runModeChoice equals: #acp.
	aRequest useAgentKindChoice: #gemini.
	self
		assert: aRequest lastRefusal text
		equals: 'no agent is offered as gemini: choose one of claudeCode, codex, noAgent'.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkSessionAgentKindExamples >> olderClaudeRecordReadsUnchanged [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 the Claude settings are agent settings (GtLAgentSettings: model, summary, flags, ACP entries, autonomy) and a Claude agent record of an earlier spec reads and writes as it was'>
	| aRecord aKind |
	aRecord := '{"type":"claudeCode","executable":"claude","settings":{"model":"opus","contextSize":"modelDefault","effort":null,"ultracode":false,"permissionMode":"bypassPermissions","language":"English"},"setup":{"type":"bedrock","configDirectory":null,"awsProfile":null,"awsRegion":null,"modelIds":{},"awsAuthRefresh":null,"settingsFile":".claude/settings.local.json"}}'.
	aKind := GtLAgentKind fromSpecDictionary: (STONJSON fromString: aRecord).
	self assert: (STONJSON toString: aKind asSpecDictionary) equals: aRecord.
	self assert: (aKind settings isKindOf: GtLAgentSettings).
	self assert: aKind settings model equals: 'opus'.
	self assert: aKind actsWithoutAsking.
	self assert: GtLClaudeCodeAgentKind new actsWithoutAsking not.
	self assert: GtLScriptAgentKind new actsWithoutAsking not.
	^ aKind
]

{ #category : 'examples' }
GtLWorkSessionAgentKindExamples >> partsWriteIntoTheFoldersTheAgentKindNames [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 agent-workbench/request-1.16 the rules, skills and subagents parts ask the agent kind where they write: Claude Code reads .claude/rules, .claude/skills and .claude/agents; a kind that reads none gets nothing, and the part''s note says so'>
	| aFileSystem aSource theParts aClaudeFolder aScriptFolder aRequest |
	aFileSystem := FileSystem memory.
	aSource := aFileSystem / 'sources'.
	(aSource / 'rule.md') ensureCreateFile
		writeStreamDo: [ :aStream | aStream nextPutAll: 'Be brief.' ].
	(aSource / 'skill') ensureCreateDirectory / 'SKILL.md'
		writeStreamDo: [ :aStream | aStream nextPutAll: 'A skill.' ].
	aSource / 'helper.md'
		writeStreamDo: [ :aStream | aStream nextPutAll: 'A subagent.' ].
	theParts := {GtLRulesPart sources: {(aSource / 'rule.md') fullName}.
			GtLSkillsPart sources: {(aSource / 'skill') fullName}.
			GtLSubAgentsPart sources: {(aSource / 'helper.md') fullName}}.
	aClaudeFolder := GtLAgentFolder
			directory: (aFileSystem / 'claude') ensureCreateDirectory.
	self
		assert: (theParts
				collect: [ :each | (each writeTo: aClaudeFolder for: GtLClaudeCodeAgentKind new) basename ])
		equals: #('rules' 'skills' 'agents').
	self
		assert: aClaudeFolder ownedFiles keys asSet
		equals: #('.claude/rules/rule.md' '.claude/skills/skill/SKILL.md' '.claude/agents/helper.md')
				asSet.
	aScriptFolder := GtLAgentFolder
			directory: (aFileSystem / 'script') ensureCreateDirectory.
	self
		assert: (theParts
				collect: [ :each | each writeTo: aScriptFolder for: GtLScriptAgentKind new ])
		equals: {nil.
				nil.
				nil}.
	self assert: aScriptFolder ownedFiles isEmpty.
	aRequest := GtLWorkbenchExamples new request.
	aRequest useAgentKind: GtLScriptAgentKind new.
	self
		assert: (theParts first notesFor: aRequest) asArray
		equals: {'Script agent (example) reads no rules: Rules (rule.md) is not written into its agent folder'}.
	aRequest useClaudeInTerminal.
	self assert: (theParts first notesFor: aRequest) isEmpty.
	^ aClaudeFolder
]

{ #category : 'examples' }
GtLWorkSessionAgentKindExamples >> runModeEditsAreNamedAfterTheRunMode [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.4 the run mode is chosen with useRunModeChoice: from offeredChoicesOf: #runMode (runModeChoice reads it) and keeps the agent; a key that is no run mode, such as #claude, is refused, and #agent is no choice role'>
	| aRequest |
	aRequest := GtLWorkbenchExamples new
			requestIn: GtLWorkbenchExamples new memoryWorkbench.
	aRequest useCodexInTerminal.
	self
		assert: ((aRequest offeredChoicesOf: #runMode) collect: [ :each | each key ]) asArray
		equals: #(#terminal #acp #noAgent).
	aRequest useRunModeChoice: #acp.
	self assert: aRequest lastRefusal isNil.
	self assert: aRequest runModeChoice equals: #acp.
	self assert: aRequest agentKind label equals: 'Codex'.
	aRequest useRunModeChoice: #terminal.
	self assert: aRequest runModeChoice equals: #terminal.
	self assert: aRequest agentKind label equals: 'Codex'.
	aRequest useRunModeChoice: #claude.
	self assert: aRequest lastRefusal notNil.
	self assert: aRequest agentKind label equals: 'Codex'.
	self
		assert: (([ aRequest offeredChoicesOf: #agent.
			nil ] on: Error do: [ :anError | anError messageText ])
				beginsWith: 'no choice role #agent: one of ').
	^ aRequest
]

{ #category : 'examples - typed plans' }
GtLWorkSessionAgentKindExamples >> stopAgentIsATypedActionThatCheckNowAsksAgain [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 Stop agent is one typed action, the commit point of its plan; its check asks again whether a run is alive, so Check now after the stop says that no run is alive to stop'>
	| aWorkSession aStop aStep aCheck |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aStop := aWorkSession stopAgent.
	self assert: aStop isDone.
	self assert: (self typesAndRolesOf: aStop) equals: {'agent.stop' -> #commitPoint}.
	aStep := aStop steps detect: [ :each | each planStep action isKindOf: GtLStopAgentAction ].
	self assert: aStep planStep action hasCheck.
	aCheck := aStop checkNowOf: aStep.
	self assert: aCheck isSatisfied not.
	self assert: aCheck reason equals: 'no agent run is alive'.
	^ aStop
]

{ #category : 'examples' }
GtLWorkSessionAgentKindExamples >> switchingBackToAnAgentKeepsItsEdits [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.4 switching the agent of a request and back keeps each agent''s own edits (its settings and setup type), while the parts no agent owns stay; No agent or another profile starts the agents from their defaults again'>
	| aRequest |
	aRequest := GtLWorkbenchExamples new
			requestIn: GtLWorkbenchExamples new memoryWorkbench.
	aRequest claudeModel: 'opus'.
	aRequest useCodexInTerminal.
	aRequest codexModel: 'gpt-5.5'.
	self assert: aRequest agentKind settings model equals: 'gpt-5.5'.
	aRequest useAgentKindChoice: #claudeCode.
	self assert: aRequest agentKind settings model equals: 'opus'.
	aRequest useCodexThroughAcp.
	self assert: aRequest lastRefusal isNil.
	self assert: aRequest agentKind settings model equals: 'gpt-5.5'.
	aRequest useClaudeInTerminal.
	self assert: aRequest agentKind settings model equals: 'opus'.
	aRequest useAgentKindChoice: #noAgent.
	aRequest useAgentKindChoice: #claudeCode.
	self assert: aRequest agentKind settings model isNil.
	aRequest useAgentKindChoice: #codex.
	self assert: aRequest agentKind settings model isNil.
	aRequest codexModel: 'gpt-5.5'.
	aRequest useAgentKindChoice: #claudeCode.
	aRequest profile: aRequest profile.
	aRequest useAgentKindChoice: #codex.
	self assert: aRequest agentKind settings model isNil.
	^ aRequest
]

{ #category : 'support' }
GtLWorkSessionAgentKindExamples >> typesAndRolesOf: anOperation [
	^ (anOperation plan steps collect: [ :each | each action jsonType -> each role ]) asArray
]
