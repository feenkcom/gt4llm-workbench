"
I am the step of a Codex launch that reads the MCP servers Codex itself would load in the agent folder.

I run just before Prepare launch, so that the launch can turn those servers off for the run.

{{gtMethod:GtLCodexAgentKind>>#ownMcpServersFor:in:}} runs codex mcp list --json with the run's CODEX_HOME and HOME for at most 15 seconds, and reads the configuration files instead, with a note, when the listing fails or takes longer. Through ACP the workbench's own .codex/config.toml, left by a Terminal run, is removed first ({{gtMethod:GtLCodexAgentKind>>#prepareListingFor:in:}}).

My output ownMcpServers keeps only each server's name, transport, place and source; nothing else of the listing is kept. A server named like one of the work session's own fails me, with the remedies ({{gtMethod:GtLCodexAgentKind>>#collisionProblemOf:in:}}). The listing itself writes mcp-oauth-locks/ and tmp/ into the Codex home.
"
Class {
	#name : 'GtLReadOwnMcpServersAction',
	#superclass : 'GtLAgentAction',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'declaring' }
GtLReadOwnMcpServersAction class >> jsonType [
	^ 'agent.readOwnMcpServers'
]

{ #category : 'declaring' }
GtLReadOwnMcpServersAction class >> outputs [
	^ #('ownMcpServers')
]

{ #category : 'accessing' }
GtLReadOwnMcpServersAction >> intent [
	^ 'lists the MCP servers the agent itself would load in the agent folder (codex mcp list --json with the run''s CODEX_HOME and HOME), keeping only their names, transports, places and sources, so the launch turns them off for the run; a server named like one of this work session''s is refused with remedies; the listing writes mcp-oauth-locks/ and tmp/ into the Codex home'
]

{ #category : 'accessing' }
GtLReadOwnMcpServersAction >> label [
	^ 'Read the agent''s own MCP servers'
]

{ #category : 'running' }
GtLReadOwnMcpServersAction >> performIn: aContext [
	| aWorkSession aKind theServers |
	aWorkSession := self workSessionIn: aContext.
	aKind := aWorkSession spec agentKind.
	aKind prepareListingFor: aContext in: aWorkSession.
	theServers := aKind ownMcpServersFor: aContext in: aWorkSession.
	aContext output: 'ownMcpServers' put: theServers asDictionary.
	aContext message: theServers printString.
	(aKind collisionProblemOf: theServers in: aWorkSession)
		ifNotNil: [ :aProblem | self error: aProblem ]
]
