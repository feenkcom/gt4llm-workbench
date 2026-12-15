"
I am the live checks of the ACP launch mode. I am not run by default (<noTest>) and never on CI: I download a GT release, start a session image with a GT window, install the adapter with npm and launch a real Claude Code through ACP. Run createAcpSessionIn: on a workbench of your own root, then check by hand the ACP tab in the session image, the Chat view, stopAgent, stopImage and deleteWithAgentFolder.
"
Class {
	#name : 'GtLWorkbenchAcpLiveExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'live' }
GtLWorkbenchAcpLiveExamples >> createAcpSessionIn: aWorkbench [
	"One real launch: a GT release image with a window, the shared adapter install of its pinned version, Claude Code through ACP with the READY prompt."

	| aProfile aRequest |
	aProfile := self liveAcpProfile.
	aWorkbench addProfile: aProfile.
	aRequest := aWorkbench newRequest.
	aRequest
		profile: aProfile;
		title: 'ACP live';
		prompt: 'Reply with the word READY and nothing else.'.
	^ aWorkbench create: aRequest
]

{ #category : 'examples' }
GtLWorkbenchAcpLiveExamples >> liveAcpProfile [
	<gtExample>
	<noTest>
	| aSpec |
	aSpec := GtLWorkbenchProfile releaseWithClaudeThroughAcp template snapshot.
	aSpec agentEnvironment: GtLWorkbenchLiveExamples new bedrockAgentEnvironment.
	aSpec agentKind setup: GtLBedrockClaudeSetup new.
	^ GtLWorkbenchProfile
		name: 'Live: GT release + Claude (Bedrock) through ACP'
		description: 'The ACP profile with the Bedrock environment of the exercise as literals (the manager''s own HOME may be isolated)'
		template: aSpec
]
