"
I am the first start step of a Terminal or detached launch: I trust the agent folder, so that the agent starts there without asking.

The agent kind writes only its own entry ({{gtMethod:GtLAgentKind>>#trust:in:}}): Claude Code the folder's key in its trust file, Codex a table of the folder in the Codex home's config.toml, unless the user has one. Trust is best effort ({{gtMethod:GtLAgentFolder>>#trustWith:}}): a failure is my message, not a failed step, and the folder's manifest notes a trust that was added, so that it can be taken back.
"
Class {
	#name : 'GtLTrustAgentFolderAction',
	#superclass : 'GtLAgentAction',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'declaring' }
GtLTrustAgentFolderAction class >> hostIntent [
	^ #terminalLaunch
]

{ #category : 'declaring' }
GtLTrustAgentFolderAction class >> jsonType [
	^ 'agent.trustFolder'
]

{ #category : 'accessing' }
GtLTrustAgentFolderAction >> intent [
	^ 'marks the agent folder as trusted for the agent (only its own key)'
]

{ #category : 'accessing' }
GtLTrustAgentFolderAction >> label [
	^ 'Trust agent folder'
]

{ #category : 'running' }
GtLTrustAgentFolderAction >> performIn: aContext [
	| aWorkSession |
	aWorkSession := self workSessionIn: aContext.
	aContext message: (aWorkSession agentFolder trustWith: aWorkSession)
]
