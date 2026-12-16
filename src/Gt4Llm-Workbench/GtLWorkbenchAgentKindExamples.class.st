"
I show that the agent of a work session request and how it runs are two choices (useAgentKind:, useAgentKindChoice:, useLaunchMode:, and the old forwards useClaudeInTerminal, useClaudeThroughAcp), that the configuration parts write where the agent kind reads them, and that built-in profiles leave the sign-in type to the request.
"
Class {
	#name : 'GtLWorkbenchAgentKindExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'examples' }
GtLWorkbenchAgentKindExamples >> agentKindAndRunModeAreTwoChoices [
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
		assert: (aRequest offeredChoicesOf: #agent) asArray
		equals: {#terminal -> 'Terminal'.
				#acp -> 'ACP'.
				#noAgent -> 'No agent'}.
	aRequest claudeModel: 'opus'.
	aKind := aRequest agentKind.
	aRequest useAgentChoice: #claudeThroughAcp.
	self assert: aRequest agentChoice equals: #acp.
	self assert: aRequest agentKind == aKind.
	self assert: aRequest agentKind settings model equals: 'opus'.
	aRequest useAgentKindChoice: #claudeCode.
	self assert: aRequest agentKind == aKind.
	self assert: aRequest agentChoice equals: #acp.
	aRequest useLaunchMode: GtLTerminalLaunchMode new.
	self assert: aRequest agentChoice equals: #terminal.
	self assert: aRequest agentKind == aKind.
	self assert: aRequest lastRefusal isNil.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchAgentKindExamples >> anotherAgentKeepsTheRunModeAndThePartsNoAgentOwns [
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
	self assert: aRequest agentChoice equals: #terminal.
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
	aRequest useLaunchMode: GtLAcpLaunchMode new.
	self
		assert: aRequest lastRefusal text
		equals: 'Script agent (example) cannot run through ACP: it has no ACP adapter'.
	self assert: aRequest agentChoice equals: #terminal.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchAgentKindExamples >> builtInProfilesLeaveTheSetupTypeToTheRequest [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 the built-in agent profiles are made by addAgent:launchMode:to: for any agent and run mode, local build and release have Claude Code in a Terminal and through ACP, and a built-in template stores no setup type: the request takes the agent''s default'>
	| aWorkbench aProfile aRequest |
	aProfile := GtLWorkbenchProfile localBuildWithClaudeThroughAcp.
	self
		assert: aProfile template imageSource class
		equals: GtLLocalBuildImageSource.
	self assert: aProfile template launchMode class equals: GtLAcpLaunchMode.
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
GtLWorkbenchAgentKindExamples >> claudeForwardsGiveTheSpecOfTheClaudeProfiles [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.4 useClaudeInTerminal and useClaudeThroughAcp stay: Claude Code in that run mode, as the Claude profiles make it; another agent becomes Claude Code with its defaults'>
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
	self assert: aRequest draftSpec launchMode class equals: GtLAcpLaunchMode.
	self assert: aRequest draftSpec terminalApplication isNil.
	aRequest
		useAgentKind: GtLScriptAgentKind new;
		useClaudeInTerminal.
	self assert: aRequest agentKindChoice equals: #claudeCode.
	self assert: aRequest agentChoice equals: #terminal.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchAgentKindExamples >> noAgentThenAnAgentGivesThatAgentsDefaults [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.4 choosing No agent and then an agent again gives that agent''s defaults from the workbench; a run mode chosen without an agent takes the first agent kind offered'>
	| aRequest |
	aRequest := GtLWorkbenchExamples new request.
	aRequest
		claudeModel: 'opus';
		useAgentKindChoice: #noAgent.
	self assert: aRequest agentKindChoice equals: #noAgent.
	self assert: aRequest agentChoice equals: #noAgent.
	aRequest useAgentKindChoice: #claudeCode.
	self assert: aRequest agentKindChoice equals: #claudeCode.
	self assert: aRequest agentChoice equals: #terminal.
	self assert: aRequest agentKind settings model isNil.
	self assert: aRequest agentKind setup class equals: GtLBedrockClaudeSetup.
	self
		assert: (aRequest draftSpec configurationParts collect: [ :each | each isInstructions ])
				asArray
		equals: #(true).
	aRequest
		useNoAgent;
		useAgentChoice: #claudeThroughAcp.
	self assert: aRequest agentKindChoice equals: #claudeCode.
	self assert: aRequest agentChoice equals: #acp.
	aRequest useAgentKindChoice: #gemini.
	self
		assert: aRequest lastRefusal text
		equals: 'no agent is offered as gemini: choose one of claudeCode, codex, noAgent'.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchAgentKindExamples >> olderClaudeRecordReadsUnchanged [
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
GtLWorkbenchAgentKindExamples >> partsWriteIntoTheFoldersTheAgentKindNames [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.1 agent-workbench/request-1.16 the rules, skills and sub-agents parts ask the agent kind where they write: Claude Code reads .claude/rules, .claude/skills and .claude/agents; a kind that reads none gets nothing, and the part''s note says so'>
	| aFileSystem aSource theParts aClaudeFolder aScriptFolder aRequest |
	aFileSystem := FileSystem memory.
	aSource := aFileSystem / 'sources'.
	(aSource / 'rule.md') ensureCreateFile
		writeStreamDo: [ :aStream | aStream nextPutAll: 'Be brief.' ].
	(aSource / 'skill') ensureCreateDirectory / 'SKILL.md'
		writeStreamDo: [ :aStream | aStream nextPutAll: 'A skill.' ].
	aSource / 'helper.md'
		writeStreamDo: [ :aStream | aStream nextPutAll: 'A sub-agent.' ].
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
GtLWorkbenchAgentKindExamples >> runModeEditsAreNamedAfterTheRunMode [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.4 the run mode is chosen with useRunModeChoice: from offeredChoicesOf: #runMode (runModeChoice reads it) and keeps the agent; the older names useAgentChoice: agentChoice and the role #agent forward, and the older keys #claude and #claudeThroughAcp still give Claude Code in a Terminal and through ACP, also on a Codex request'>
	| aRequest |
	aRequest := GtLWorkbenchExamples new
			requestIn: GtLWorkbenchExamples new memoryWorkbench.
	aRequest useCodexInTerminal.
	self
		assert: ((aRequest offeredChoicesOf: #runMode) collect: [ :each | each key ]) asArray
		equals: ((aRequest offeredChoicesOf: #agent) collect: [ :each | each key ]) asArray.
	aRequest useRunModeChoice: #acp.
	self assert: aRequest lastRefusal isNil.
	self assert: aRequest runModeChoice equals: #acp.
	self assert: aRequest agentChoice equals: #acp.
	self assert: aRequest agentKind label equals: 'Codex'.
	aRequest useAgentChoice: #terminal.
	self assert: aRequest runModeChoice equals: #terminal.
	self assert: aRequest agentKind label equals: 'Codex'.
	aRequest useAgentChoice: #claudeThroughAcp.
	self assert: aRequest agentKind label equals: 'Claude Code'.
	self assert: aRequest runModeChoice equals: #acp.
	aRequest useCodexInTerminal.
	aRequest useAgentChoice: #claude.
	self assert: aRequest agentKind label equals: 'Claude Code'.
	self assert: aRequest runModeChoice equals: #terminal.
	aRequest useRunModeChoice: #claude.
	self assert: aRequest lastRefusal notNil.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchAgentKindExamples >> switchingBackToAnAgentKeepsItsEdits [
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
