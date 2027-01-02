"
I am the live check of the ACP run mode: a real Claude Code through ACP, which only a user starts, by hand.

{{gtMethod:GtLWorkbenchAcpLiveExamples>>#createAcpSessionIn:}} creates, on the workbench it is given, a work session of a GT release image with a GT window, installs the pinned claude-agent-acp with npm, and launches Claude Code through ACP with a READY prompt. Its profile ({{gtMethod:GtLWorkbenchAcpLiveExamples>>#liveAcpProfile}}, not run as a test) runs Claude Code on Bedrock with the literal environment of {{gtMethod:GtLWorkbenchLiveExamples>>#bedrockAgentEnvironment}}.

Use a workbench of a root of your own: the check downloads a GT release and needs npm, the network and Bedrock access; it never runs on CI. Then check by hand the ACP tab in the agent image, the Chat view, and stopAgent, stopImage and deleteWithAgentFolder of the work session.
"
Class {
	#name : 'GtLWorkbenchAcpLiveExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Agent',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Agent'
}

{ #category : 'live' }
GtLWorkbenchAcpLiveExamples >> createAcpSessionIn: aWorkbench [
	"One real launch: a GT release image with a window, the shared adapter install of its pinned version, Claude Code through ACP with the READY prompt."

	| aProfile aRequest |
	GtLWorkbenchLiveExamples lookUpTheLatestReleaseIn: aWorkbench.
	aProfile := self liveAcpProfile.
	aWorkbench addProfile: aProfile.
	aRequest := aWorkbench newRequest.
	aRequest
		profile: aProfile;
		useRunModeChoice: #acp;
		title: 'ACP live';
		prompt: 'Reply with the word READY and nothing else.'.
	^ aWorkbench create: aRequest
]

{ #category : 'examples' }
GtLWorkbenchAcpLiveExamples >> liveAcpProfile [
	<gtExample>
	<noTest>
	| aSpec |
	aSpec := GtLWorkbenchProfile releaseWithClaude template snapshot.
	aSpec image source: GtLWorkbenchLiveExamples releaseSource.
	aSpec agent environment: GtLWorkbenchLiveExamples new bedrockAgentEnvironment.
	aSpec agentKind setup: GtLBedrockClaudeSetup new.
	^ GtLWorkbenchProfile
		name: 'Live: GT release + Claude (Bedrock) for ACP'
		description: 'The Claude profile, for a launch through ACP, with the Bedrock environment of the exercise as literals (the workbench image''s own HOME may be isolated)'
		template: aSpec
]
